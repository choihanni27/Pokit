from datetime import date
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, HTTPException, Query, Response
from pydantic import BaseModel, ConfigDict, StringConstraints

from app.core.database import Database, execute, one, page

router = APIRouter()
Limit = Annotated[int, Query(ge=1, le=100)]
Offset = Annotated[int, Query(ge=0)]
Title = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1)]
CONTEST_CARD = "id,title,organizer,category,application_deadline,source_url,poster_url"
EVENT_FIELDS = "id,contest_id,title,start_date,end_date,memo,device_event_id,created_at"
NOTIFICATION_FIELDS = "id,contest_id,title,message,notification_type,is_read,created_at"


class Input(BaseModel):
    model_config = ConfigDict(extra="forbid")


class EventCreate(Input):
    title: Title
    start_date: date
    end_date: date
    contest_id: UUID | None = None
    memo: str | None = None
    device_event_id: str | None = None


class EventPatch(Input):
    title: Title | None = None
    start_date: date | None = None
    end_date: date | None = None
    contest_id: UUID | None = None
    memo: str | None = None
    device_event_id: str | None = None


class NotificationPatch(Input):
    is_read: bool


def public_contest(db: Database, contest_id: UUID):
    return one(db.client.table("contest").select("id").eq("id", str(contest_id))
               .eq("review_status", "approved").limit(1))


@router.get("/bookmarks", tags=["북마크"], summary="북마크 목록",
            description="로그인 후 limit과 offset으로 승인 공고 북마크를 조회합니다.")
def bookmarks(db: Database, limit: Limit = 20, offset: Offset = 0):
    query = db.owned(db.client.table("bookmarks").select(
        f"contest_id,created_at,contest!inner({CONTEST_CARD})", count="exact",
    )).eq("contest.review_status", "approved").order("created_at", desc=True).order("contest_id")
    rows, total = page(query, offset, limit)
    return {"count": len(rows), "total": total, "bookmarks": rows}


@router.put("/bookmarks/{contest_id}", tags=["북마크"], summary="공고 북마크",
            description="승인 공고의 UUID를 입력합니다. 반복 호출해도 북마크 한 건을 유지합니다.")
def add_bookmark(contest_id: UUID, db: Database):
    public_contest(db, contest_id)
    execute(db.client.table("bookmarks").upsert(
        {"user_id": db.user_id, "contest_id": str(contest_id)},
        on_conflict="user_id,contest_id", ignore_duplicates=True,
    ))
    return {"contest_id": str(contest_id), "bookmarked": True}


@router.delete("/bookmarks/{contest_id}", tags=["북마크"], status_code=204,
               summary="북마크 해제", description="공고 UUID를 입력해 내 북마크를 해제합니다.")
def remove_bookmark(contest_id: UUID, db: Database):
    execute(db.owned(db.client.table("bookmarks").delete()).eq("contest_id", str(contest_id)))
    return Response(status_code=204)


@router.get("/calendar/events", tags=["캘린더"], summary="기간별 내 일정",
            description="from과 to에 날짜를 입력합니다. 기간과 겹치는 일정을 모두 반환합니다.")
def events(db: Database, start: Annotated[date, Query(alias="from")], end: Annotated[date, Query(alias="to")]):
    if start > end:
        raise HTTPException(422, "조회 시작일은 종료일 이하여야 합니다.")
    rows = execute(db.owned(db.client.table("calendar_events").select(EVENT_FIELDS))
                   .lte("start_date", end.isoformat()).gte("end_date", start.isoformat())
                   .order("start_date").order("id")).data
    return {"count": len(rows), "events": rows}


@router.post("/calendar/events", tags=["캘린더"], status_code=201, summary="내 일정 생성",
             description="제목과 시작일·종료일을 입력합니다. 승인 공고 UUID를 선택적으로 연결할 수 있습니다.")
def add_event(body: EventCreate, db: Database):
    if body.end_date < body.start_date:
        raise HTTPException(422, "일정 종료일은 시작일 이상이어야 합니다.")
    if body.contest_id:
        public_contest(db, body.contest_id)
    row = one(db.client.table("calendar_events").insert(
        {**body.model_dump(mode="json"), "user_id": db.user_id}
    ).select(EVENT_FIELDS))
    return {"event": row}


@router.patch("/calendar/events/{event_id}", tags=["캘린더"], summary="내 일정 수정",
              description="일정 UUID와 변경할 필드만 입력합니다. contest_id를 null로 보내면 연결을 해제합니다.")
def change_event(event_id: UUID, body: EventPatch, db: Database):
    changes = body.model_dump(mode="json", exclude_unset=True)
    table = db.client.table("calendar_events")
    if not changes:
        return {"event": one(db.owned(table.select(EVENT_FIELDS)).eq("id", str(event_id)))}
    if any(key in changes and changes[key] is None for key in ("title", "start_date", "end_date")):
        raise HTTPException(422, "제목과 시작일·종료일에는 null을 사용할 수 없습니다.")
    if body.contest_id:
        public_contest(db, body.contest_id)
    return {"event": one(db.owned(table.update(changes)).eq("id", str(event_id)).select(EVENT_FIELDS))}


@router.delete("/calendar/events/{event_id}", tags=["캘린더"], status_code=204, summary="내 일정 삭제",
               description="내 일정 UUID를 입력합니다. 없는 일정은 404를 반환합니다.")
def remove_event(event_id: UUID, db: Database):
    one(db.owned(db.client.table("calendar_events").delete()).eq("id", str(event_id)).select("id"))
    return Response(status_code=204)


@router.get("/notifications", tags=["알림"], summary="내 알림 목록",
            description="unread_only를 켜면 미확인 알림만 조회하며 unread_count는 전체 미확인 건수입니다.")
def notifications(db: Database, unread_only: bool = False, limit: Limit = 20, offset: Offset = 0):
    table = db.client.table("notifications")
    unread = execute(db.owned(table.select("id", count="exact", head=True)).eq("is_read", "false")).count or 0
    query = db.owned(table.select(NOTIFICATION_FIELDS, count="exact")).order("created_at", desc=True).order("id")
    if unread_only:
        query.eq("is_read", "false")
    rows, total = page(query, offset, limit)
    return {"count": len(rows), "total": total, "unread_count": unread, "notifications": rows}


@router.patch("/notifications/{notification_id}", tags=["알림"], summary="내 알림 읽음 상태 변경",
              description='알림 UUID와 `{"is_read":true}`를 입력합니다.')
def change_notification(notification_id: UUID, body: NotificationPatch, db: Database):
    query = db.client.table("notifications").update({"is_read": body.is_read})
    return {"notification": one(db.owned(query).eq("id", str(notification_id)).select(NOTIFICATION_FIELDS))}

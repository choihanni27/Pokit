from collections import Counter
from datetime import date, datetime, timezone
from typing import Annotated, Literal
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import APIRouter, HTTPException, Query, Response
from pydantic import BaseModel, ConfigDict, Field

from app.core.database import Database, all_rows, one

router = APIRouter(prefix="/activities", tags=["활동"])
Category = Literal["프로젝트", "공모전", "대외활동", "해커톤", "자격증", "기타"]


class ActivityPatch(BaseModel):
    model_config = ConfigDict(extra="forbid")
    category: Category | None = None
    title: str | None = Field(default=None, min_length=1, max_length=100)
    description: str | None = Field(default=None, max_length=3000)
    start_date: date | None = None
    end_date: date | None = None
    role: str | None = None
    tech_stack: str | None = None
    link: str | None = None
    organizer: str | None = None
    result: str | None = None
    issuer: str | None = None
    acquired_date: date | None = None
    is_awarded: bool | None = None
    award_name: str | None = None


@router.get("/stats", summary="내 활동 월별 통계",
            description="month에 YYYY-MM을 입력합니다. 한국 시간 등록일 기준으로 선택 월과 직전 5개월을 집계합니다.")
def stats(db: Database, month: Annotated[str, Query(pattern=r"^\d{4}-(0[1-9]|1[0-2])$")]):
    try:
        year, month_number = map(int, month.split("-"))
        month_index = year * 12 + month_number - 1
        months = [date(index // 12, index % 12 + 1, 1) for index in range(month_index - 5, month_index + 2)]
    except ValueError as error:
        raise HTTPException(422, "집계할 월을 확인하세요.") from error
    seoul = ZoneInfo("Asia/Seoul")
    start, end = (
        datetime(value.year, value.month, 1, tzinfo=seoul).isoformat()
        for value in (months[0], months[-1])
    )
    rows = all_rows(db.owned(db.client.table("activities").select("created_at,category"))
                    .gte("created_at", start).lt("created_at", end).order("created_at").order("id"))
    monthly = Counter()
    by_category = Counter()
    for row in rows:
        key = datetime.fromisoformat(row["created_at"]).astimezone(seoul).strftime("%Y-%m")
        monthly[key] += 1
        if key == month:
            by_category[row["category"]] += 1
    return {"month": month, "total": monthly[month],
            "by_category": [{"category": key, "count": count} for key, count in sorted(by_category.items())],
            "monthly": [{"month": item.strftime("%Y-%m"), "count": monthly[item.strftime("%Y-%m")]}
                        for item in months[:-1]]}


@router.get("/{activity_id}", summary="내 활동 상세", description="내 활동의 UUID를 입력합니다.")
def detail(activity_id: UUID, db: Database):
    return {"activity": one(db.owned(db.client.table("activities").select("*")).eq("id", str(activity_id)))}


@router.patch("/{activity_id}", summary="내 활동 수정",
              description="내 활동 UUID와 변경할 필드만 입력합니다. 선택 필드는 null로 지울 수 있습니다.")
def patch(activity_id: UUID, body: ActivityPatch, db: Database):
    changes = body.model_dump(mode="json", exclude_unset=True)
    if not changes:
        return detail(activity_id, db)
    if any(key in changes and changes[key] is None for key in ("category", "title", "description", "is_awarded")):
        raise HTTPException(422, "필수 활동 필드에는 null을 사용할 수 없습니다.")
    changes["updated_at"] = datetime.now(timezone.utc).isoformat()
    query = db.owned(db.client.table("activities").update(changes)).eq("id", str(activity_id))
    return {"activity": one(query.select("*"))}


@router.delete("/{activity_id}", status_code=204, summary="내 활동 삭제", description="삭제할 내 활동의 UUID를 입력합니다.")
def remove(activity_id: UUID, db: Database):
    one(db.owned(db.client.table("activities").delete()).eq("id", str(activity_id)).select("id"))
    return Response(status_code=204)

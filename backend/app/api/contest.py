
from datetime import date
from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, HTTPException, Query
from postgrest.exceptions import APIError

from app.core.config import supabase

router = APIRouter(
    prefix="/contest",
    tags=["공고"]
)


@router.get("")
def get_contests(
    q: Annotated[str | None, Query(max_length=100, pattern=r"^[^*]*$")] = None,
    category: Annotated[str | None, Query(min_length=1, max_length=100)] = None,
    high_school_eligible: bool | None = None,
    deadline_from: date | None = None,
    deadline_to: date | None = None,
    sort: Literal["deadline", "newest"] = "deadline",
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    offset: Annotated[int, Query(ge=0)] = 0,
):
    if deadline_from and deadline_to and deadline_from > deadline_to:
        raise HTTPException(
            status_code=422, detail="마감일 조회 시작일은 종료일 이하여야 합니다."
        )

    def build_query():
        query = (
            supabase.table("contest")
            .select(
                "id, title, organizer, category, "
                "application_deadline, source_url",
                count="exact",
            )
            .eq("review_status", "approved")
        )
        if q and (keyword := q.strip()):
            keyword = keyword.replace("\\", "\\\\").replace("%", r"\%").replace("_", r"\_")
            query.ilike("title", f"%{keyword}%")
        if category is not None:
            query.eq("category", category)
        if high_school_eligible is not None:
            query.eq("high_school_eligible", str(high_school_eligible).lower())
        if deadline_from is not None:
            query.gte("application_deadline", deadline_from.isoformat())
        if deadline_to is not None:
            query.lte("application_deadline", deadline_to.isoformat())

        if sort == "newest":
            query.order("created_at", desc=True)
        else:
            query.order("application_deadline")
        query.order("id")

        return query

    try:
        query = build_query()
        try:
            response = query.range(offset, offset + limit - 1).execute()
            contests = response.data
        except APIError as error:
            if error.code != "PGRST103" or offset == 0:
                raise
            response = build_query().limit(1).execute()
            contests = []

        return {
            "count": len(contests),
            "contests": contests,
            "total": response.count,
        }

    except Exception:
        raise HTTPException(
            status_code=503,
            detail="공고 정보를 불러오지 못했습니다."
        )


@router.get("/{contest_id}")
def get_contest(contest_id: UUID):
    try:
        response = (
            supabase.table("contest")
            .select(
                "id, title, organizer, category, description, target_audience, "
                "high_school_eligible, application_start, application_deadline, "
                "activity_start, activity_end, source_url"
            )
            .eq("id", str(contest_id))
            .eq("review_status", "approved")
            .limit(1)
            .execute()
        )
    except Exception:
        raise HTTPException(
            status_code=503,
            detail="공고 정보를 불러오지 못했습니다."
        )

    if not response.data:
        raise HTTPException(status_code=404, detail="공고를 찾을 수 없습니다.")

    return {"contest": response.data[0]}

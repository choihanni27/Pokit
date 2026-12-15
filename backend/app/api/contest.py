
from datetime import date
from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, BackgroundTasks, HTTPException, Path, Query
from postgrest.exceptions import APIError

from app.core.config import supabase
from app.services.search_trends import record_search

router = APIRouter(
    prefix="/contest",
    tags=["공고"]
)

RecruitmentStatus = Literal["open", "closing_soon", "closes_today", "upcoming", "closed", "unknown"]


@router.get(
    "",
    summary="승인 공모전 목록 조회",
    description=(
        "승인된 공모전을 검색하고 필터링합니다. count는 이번 페이지의 공고 수이며 "
        "total은 페이지를 적용하기 전의 검색 결과 수입니다. "
        "poster_url은 포스터 이미지 링크이며, 등록된 포스터가 없으면 null입니다. "
        "recruitment_status는 한국 시간의 날짜를 기준으로 계산합니다. "
        "예를 들어 `GET /contest?q=AI&limit=5`로 제목에 AI가 포함된 공고를 최대 5건 조회할 수 있습니다."
    ),
)
def get_contests(
    background_tasks: BackgroundTasks,
    q: Annotated[str | None, Query(
        max_length=100, pattern=r"^[^*]*$", description="제목에 포함된 검색어"
    )] = None,
    category: Annotated[str | None, Query(
        min_length=1, max_length=100, description="공고 분류"
    )] = None,
    high_school_eligible: Annotated[bool | None, Query(
        include_in_schema=False
    )] = None,
    recruitment_status: Annotated[RecruitmentStatus | None, Query(
        description="open 모집 중, closing_soon 내일부터 3일 이내 마감, closes_today 오늘 마감, "
        "upcoming 접수 예정, closed 마감, unknown 마감일 미확인"
    )] = None,
    deadline_from: Annotated[date | None, Query(description="마감일 조회 시작일, 포함")] = None,
    deadline_to: Annotated[date | None, Query(description="마감일 조회 종료일, 포함")] = None,
    sort: Annotated[Literal["deadline", "newest"], Query(
        description="deadline은 마감일순, newest는 등록 최신순"
    )] = "deadline",
    limit: Annotated[int, Query(ge=1, le=100, description="페이지당 최대 공고 수")] = 50,
    offset: Annotated[int, Query(ge=0, description="건너뛸 공고 수")] = 0,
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
                "application_deadline, source_url, poster_url, recruitment_status",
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
        if recruitment_status is not None:
            query.eq("recruitment_status", recruitment_status)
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

        if q and offset == 0 and contests:
            background_tasks.add_task(record_search, q)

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


@router.get(
    "/search-trends",
    summary="인기 공모전 검색어 조회",
    description="한국 시간 기준 최근 7일간의 공모전 검색어 순위를 반환합니다. 집계가 없으면 빈 배열입니다.",
)
def get_search_trends(limit: Annotated[int, Query(ge=1, le=20)] = 10):
    try:
        response = supabase.rpc("contest_search_trends", {"result_limit": limit}).execute()
    except Exception as error:
        raise HTTPException(503, "인기 검색어를 불러오지 못했습니다.") from error
    return {"keywords": response.data}


@router.get(
    "/{contest_id}",
    summary="승인 공모전 상세 조회",
    description=(
        "`GET /contest` 응답에서 공고 하나의 id를 복사해 contest_id에 입력합니다. "
        "승인 공고의 설명, 참가 대상, 일정과 공식 공고 링크를 반환합니다. "
        "poster_url은 포스터 이미지 링크입니다. awards(시상 내역), contact(문의처), "
        "application_method(접수 방법), competition_schedule(대회 일정)은 줄바꿈을 포함할 수 있는 "
        "문자열입니다. 확인된 정보가 없는 필드는 null입니다. "
        "recruitment_status는 한국 시간의 날짜를 기준으로 계산합니다."
    ),
    responses={
        404: {"description": "공고가 미승인 상태이거나 존재하지 않음"},
        503: {"description": "공고 상세 조회 실패"},
    },
)
def get_contest(contest_id: Annotated[UUID, Path(description="공고의 UUID")]):
    try:
        response = (
            supabase.table("contest")
            .select(
                "id, title, organizer, category, description, target_audience, "
                "high_school_eligible, application_start, application_deadline, "
                "activity_start, activity_end, source_url, poster_url, "
                "awards, contact, application_method, competition_schedule, recruitment_status"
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

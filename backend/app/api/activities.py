
import httpx

from fastapi import APIRouter, Depends, HTTPException, Query
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from pydantic import BaseModel, ConfigDict, Field
from typing import Annotated, Literal
from datetime import date

from app.core.config import SUPABASE_URL, SUPABASE_KEY
from app.core.database import Database, all_rows, page
from app.core.security import get_current_user

router = APIRouter(
    prefix="/activities",
    tags=["활동"]
)

bearer_scheme = HTTPBearer()


# 활동 등록 요청 데이터
class ActivityCreate(BaseModel):
    model_config = ConfigDict(json_schema_extra={
        "examples": [{"category": "프로젝트", "title": "학교 일정 앱 만들기"}]
    })

    category: Literal[
        "프로젝트",
        "공모전",
        "대외활동",
        "해커톤",
        "자격증",
        "기타"
    ]
    title: str = Field(min_length=1, max_length=100)
    description: str = Field(default="", max_length=3000)
    start_date: date | None = None
    end_date: date | None = None
    role: str | None = None
    tech_stack: str | None = None
    link: str | None = None
    organizer: str | None = None
    result: str | None = None
    issuer: str | None = None
    acquired_date: date | None = None
    is_awarded: bool = False
    award_name: str | None = None


# 내 활동 목록 조회
@router.get(
    "/me",
    summary="내 활동 목록 조회",
    description=(
        "**Authorize**에서 Access Token을 입력하고 호출합니다. "
        "검색어, 분류, 정렬과 페이지를 선택할 수 있으며 `{count, total, activities}`를 반환합니다."
    ),
)
def get_my_activities(
    db: Database,
    q: Annotated[str | None, Query(max_length=100, pattern=r"^[^*]*$")] = None,
    category: Literal["프로젝트", "공모전", "대외활동", "해커톤", "자격증", "기타"] | None = None,
    sort: Literal["newest", "oldest"] | None = None,
    limit: Annotated[int | None, Query(ge=1, le=100)] = None,
    offset: Annotated[int | None, Query(ge=0)] = None,
):
    query = db.owned(db.client.table("activities").select("*", count="exact"))
    if q and (keyword := q.strip()):
        keyword = keyword.replace(chr(92), chr(92) * 2).replace("%", r"\%").replace("_", r"\_")
        query.ilike("title", f"%{keyword}%")
    if category:
        query.eq("category", category)
    query.order("created_at", desc=sort != "oldest").order("id")
    if all(value is None for value in (q, category, sort, limit, offset)):
        rows = all_rows(query)
        total = len(rows)
    else:
        rows, total = page(query, offset or 0, limit or 20)
    return {"count": len(rows), "activities": rows, "total": total}


# 새로운 활동 등록
@router.post(
    "",
    status_code=201,
    summary="내 활동 등록",
    description=(
        "**Authorize**에서 Access Token을 입력하고, 요청 본문에 category와 title을 넣어 호출합니다. "
        "예시 JSON을 수정해 사용할 수 있으며 등록에 성공하면 HTTP 201과 저장된 활동을 반환합니다."
    ),
)
async def create_activity(
    activity: ActivityCreate,
    user=Depends(get_current_user),
    credentials: HTTPAuthorizationCredentials = Depends(
        bearer_scheme
    )
):
    headers = {
        "apikey": SUPABASE_KEY,
        "Authorization": f"Bearer {credentials.credentials}",
        "Content-Type": "application/json",
        "Prefer": "return=representation"
    }

    # 사용자 ID는 클라이언트가 아닌 인증 결과에서 가져옴
    activity_data = activity.model_dump(
        mode="json",
        exclude_none=True
    )
    activity_data["user_id"] = str(user.id)

    async with httpx.AsyncClient(timeout=10) as client:
        try:
            response = await client.post(
                f"{SUPABASE_URL}/rest/v1/activities",
                headers=headers,
                json=activity_data
            )
            response.raise_for_status()

        except httpx.HTTPStatusError as e:
            if e.response.status_code in (400, 409, 422):
                raise HTTPException(
                    status_code=400,
                    detail="활동 입력값이나 DB 제약 조건을 확인해 주세요."
                )
            raise HTTPException(
                status_code=502,
                detail="활동 저장에 실패했습니다."
            )

        except httpx.RequestError:
            raise HTTPException(
                status_code=502,
                detail="Supabase 서버에 연결하지 못했습니다."
            )

    saved = response.json()

    return {
        "message": "활동이 등록되었습니다.",
        "activity": saved[0] if saved else None
    }

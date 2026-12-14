import httpx
from fastapi import APIRouter, HTTPException
from postgrest.exceptions import APIError
from pydantic import BaseModel, Field

from app.core.config import supabase

router = APIRouter(prefix="/onboarding", tags=["온보딩"])

EXPERIENCE_LEVELS = ("입문", "초급", "중급", "상급")


class OnboardingOption(BaseModel):
    id: int = Field(description="저장 요청에 사용하는 선택지 ID")
    name: str = Field(description="화면에 표시할 선택지 이름")


class OnboardingOptions(BaseModel):
    jobs: list[OnboardingOption] = Field(description="희망 직무, ID 오름차순")
    experience_levels: list[str] = Field(
        description="개발 경험 수준",
        examples=[list(EXPERIENCE_LEVELS)],
    )
    challenge_activity_types: list[OnboardingOption] = Field(
        description="도전 활동 유형, ID 오름차순"
    )


@router.get(
    "/options",
    summary="온보딩 선택지 조회",
    description=(
        "로그인이나 입력값 없이 호출합니다. 회원가입 화면을 구성할 희망 직무, "
        "개발 경험 수준, 도전 활동 유형을 반환합니다."
    ),
    response_model=OnboardingOptions,
    responses={
        503: {
            "description": "온보딩 선택지 조회 실패",
            "content": {
                "application/json": {
                    "example": {"detail": "온보딩 선택지를 불러오지 못했습니다."}
                }
            },
        }
    },
)
def get_onboarding_options():
    try:
        jobs = supabase.table("jobs").select("id,name").order("id").execute().data
        challenge_types = (
            supabase.table("challenge_activity_types")
            .select("id,name")
            .order("id")
            .execute()
            .data
        )
    except (APIError, httpx.HTTPError) as error:
        raise HTTPException(
            status_code=503, detail="온보딩 선택지를 불러오지 못했습니다."
        ) from error

    return {
        "jobs": jobs,
        "experience_levels": list(EXPERIENCE_LEVELS),
        "challenge_activity_types": challenge_types,
    }

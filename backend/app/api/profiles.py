from typing import Literal

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, ConfigDict, Field

from app.core.database import Database, execute

router = APIRouter(prefix="/profiles", tags=["프로필"])
PROFILE_FIELDS = "id,name,school_name,school_code,education_office_code,grade,class_number,student_number,job_id,experience_level,created_at"


class ProfileInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    name: str = Field(min_length=1, max_length=100)
    school_name: str | None = None
    school_code: str | None = None
    education_office_code: str | None = None
    grade: int | None = Field(default=None, ge=1, le=3)
    class_number: int | None = Field(default=None, ge=1, le=32767)
    student_number: int | None = Field(default=None, ge=1, le=32767)
    job_id: int | None = Field(default=None, ge=1, le=32767)
    experience_level: Literal["입문", "초급", "중급", "상급"] | None = None
    challenge_activity_type_ids: list[int] = Field(max_length=100)


@router.get("/me", summary="내 프로필 조회", description="로그인 후 호출합니다. 프로필을 작성하기 전에는 profile이 null입니다.")
def get_profile(db: Database):
    profile = execute(db.owned(db.client.table("profiles").select(PROFILE_FIELDS), "id").limit(1)).data
    preferences = execute(db.owned(db.client.table("user_challenge_preferences")
                                   .select("activity_type_id")).order("activity_type_id")).data if profile else []
    return {"profile": profile[0] if profile else None,
            "challenge_activity_type_ids": [row["activity_type_id"] for row in preferences]}


@router.put("/me", summary="내 프로필과 도전 활동 유형 저장",
            description="프로필 전체와 선택지 API에서 받은 활동 유형 ID 배열을 보냅니다. 중복 ID는 한 번 저장됩니다.")
def put_profile(body: ProfileInput, db: Database):
    payload = body.model_dump(mode="json")
    ids = sorted(set(payload.pop("challenge_activity_type_ids")))
    if any(not 1 <= key <= 32767 for key in ids):
        raise HTTPException(422, "도전 활동 유형 ID를 확인하세요.")
    return execute(db.client.rpc("save_my_profile", {"profile_input": payload, "activity_type_ids": ids})).data

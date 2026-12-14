from fastapi import APIRouter, Depends

from app.core.security import get_current_user

router = APIRouter(
    prefix = "/auth",
    tags = ["인증"]
)

@router.get(
    "/me",
    summary="로그인 계정 조회",
    description=(
        "Swagger의 **Authorize**에 Supabase 로그인 세션의 Access Token을 입력하고 호출합니다. "
        "토큰으로 확인한 계정 ID와 이메일을 반환합니다."
    ),
)
def get_my_info(user=Depends(get_current_user)):
    return {
        "id": str(user.id),
        "email": user.email
    }

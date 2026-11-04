from fastapi import APIRouter, Depends

from app.core.security import get_current_user

router = APIRouter(
    prefix = "/auth",
    tags = ["인증"]
)

@router.get("/me")
def get_my_info(user=Depends(get_current_user)):
    return {
        "id": str(user.id),
        "email": user.email
    }


import os

import httpx
from dotenv import load_dotenv
# load_dotenv()  # 환경변수 로드    
from fastapi import ( 
    APIRouter, # api 앤드포인트를 그룹화
    Depends, # 함수 실행 시 의존성 주입
    HTTPException, # HTTP 예외 처리
    Request # HTTP 요청 객체
)

# 서비스에서 사용자 인증 정보를 가져오는 함수
from app.core.security import get_current_user

load_dotenv()

# FastAPI 라우터 생성
router = APIRouter(
    prefix="/activities",
    tags=["활동"]
)


@router.get("/me")
async def get_my_activities(
    request: Request,
    user=Depends(get_current_user)
):
    token = request.headers["authorization"].split(" ", 1)[1]

    url = (
        f"{os.getenv('SUPABASE_URL')}"
        "/rest/v1/activities"
    )

    headers = {
        "apikey": os.getenv("SUPABASE_PUBLISHABLE_KEY"),
        "Authorization": f"Bearer {token}"
    }

    params = {
        "select": "*",
        "user_id": f"eq.{user.id}",
        "order": "created_at.desc"
    }

    try:
        async with httpx.AsyncClient(timeout=10) as client:
            response = await client.get(
                url,
                headers=headers,
                params=params
            )
            response.raise_for_status()

        activities = response.json()

        return {
            "count": len(activities),
            "activities": activities
        }

    except httpx.HTTPError:
        raise HTTPException(
            status_code=502,
            detail="활동 기록을 불러오지 못했습니다."
        )

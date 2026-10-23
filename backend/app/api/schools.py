
import httpx

from fastapi import APIRouter, HTTPException, Query

from app.services.neis_service import search_schools

router = APIRouter(
    prefix="/schools",
    tags=["학교"]
)


@router.get("")
async def get_schools(
    keyword: str = Query(
        ...,
        min_length=2,
        max_length=50,
        description="검색할 학교 이름"
    )
):
    keyword = keyword.strip()

    if len(keyword) < 2:
        raise HTTPException(
            status_code=422,
            detail="학교 이름을 2글자 이상 입력해 주세요."
        )

    try:
        schools = await search_schools(keyword)

        return {
            "count": len(schools),
            "schools": schools
        }

    except RuntimeError:
        raise HTTPException(
            status_code=503,
            detail="나이스 API 설정을 확인해 주세요."
        )

    except (httpx.HTTPError, ValueError):
        raise HTTPException(
            status_code=502,
            detail="학교 정보를 가져오지 못했습니다."
        )

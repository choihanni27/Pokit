
import httpx

from fastapi import APIRouter, HTTPException, Query

from app.services.neis_service import search_schools

router = APIRouter(
    prefix="/schools",
    tags=["학교"]
)


@router.get(
    "",
    summary="학교 검색",
    description=(
        "NEIS에서 학교를 검색합니다. **Try it out**에서 keyword에 두 글자 이상 입력하세요. "
        "예를 들어 `GET /schools?keyword=미림`을 호출하면 학교명, 학교 코드, 교육청 코드가 포함된 목록을 받습니다."
    ),
)
async def get_schools(
    keyword: str = Query(
        ...,
        min_length=2,
        max_length=50,
        description="검색할 학교 이름",
        examples=["미림"],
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

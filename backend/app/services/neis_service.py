
import os

import httpx
from dotenv import load_dotenv

load_dotenv()

NEIS_API_URL = "https://open.neis.go.kr/hub/schoolInfo"


async def search_schools(keyword: str):
    api_key = os.getenv("NEIS_API_KEY")

    if not api_key:
        raise RuntimeError("NEIS_API_KEY가 설정되지 않았습니다.")

    params = {
        "KEY": api_key,
        "Type": "json",
        "pIndex": 1,
        "pSize": 100,
        "SCHUL_NM": keyword
    }

    async with httpx.AsyncClient(timeout=10.0) as client:
        response = await client.get(
            NEIS_API_URL,
            params=params
        )
        response.raise_for_status()
        data = response.json()

    # 조회 결과가 없는 경우 나이스가 RESULT를 반환함
    if "schoolInfo" not in data:
        result = data.get("RESULT", {})
        code = result.get("CODE")

        if code == "INFO-200":
            return []

        raise ValueError(
            result.get("MESSAGE", "나이스 API 응답 오류")
        )

    rows = data["schoolInfo"][1].get("row", [])

    schools = []

    for school in rows:
        # 혹시 API가 검색어와 무관한 결과를 반환하는 경우 방지
        name = school.get("SCHUL_NM", "")

        if keyword not in name:
            continue

        schools.append({
            "school_name": name,
            "school_code": school.get("SD_SCHUL_CODE"),
            "education_office_code": school.get(
                "ATPT_OFCDC_SC_CODE"
            ),
            "education_office_name": school.get(
                "ATPT_OFCDC_SC_NM"
            ),
            "address": school.get("ORG_RDNMA"),
            "school_type": school.get("SCHUL_KND_SC_NM")
        })

    return schools

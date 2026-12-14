
from fastapi import FastAPI
from app.api.contest import router as contest_router
from app.api.schools import router as schools_router
from app.api.auth import router as auth_router
from app.api.activities import router as activities_router
from app.api.onboarding import router as onboarding_router
from app.api.activity_records import router as activity_records_router
from app.api.insights import router as insights_router
from app.api.personal import router as personal_router
from app.api.profiles import router as profiles_router


app = FastAPI(
    title="Pokit Backend API",
    description=(
        "학교 검색, 공모전 조회와 개인 활동 기록에 사용하는 Pokit API입니다.\n\n"
        "1. 호출할 API를 펼치고 **Try it out**을 누릅니다.\n"
        "2. 자물쇠가 표시된 API는 상단 **Authorize**에서 Supabase Access Token을 입력합니다.\n"
        "3. 필요한 입력값을 채우고 **Execute**를 누른 뒤 상태 코드와 응답 본문을 확인합니다."
    ),
    version="0.1.0"
)

app.include_router(insights_router)
app.include_router(contest_router)
app.include_router(schools_router)
app.include_router(auth_router)
app.include_router(activities_router)
app.include_router(onboarding_router)
app.include_router(activity_records_router)
app.include_router(personal_router)
app.include_router(profiles_router)


@app.get(
    "/", tags=["서비스"], summary="서비스 이름 확인",
    description='입력 없이 Execute를 누르면 `{"message":"Pokit Backend API"}`를 반환합니다.',
)
def root():
    return {
        "message": "Pokit Backend API"
    }


@app.get(
    "/health", tags=["서비스"], summary="서버 상태 확인",
    description='입력 없이 Execute를 누르면 HTTP 200과 `{"status":"ok"}`를 반환합니다.',
)
def health_check():
    return {
        "status": "ok"
    }

@app.get("/schools?keyword=schoolName", include_in_schema=False)
def get_schools(schoolName: str):
    return {
        "count": 0,
        "schools": []
    }

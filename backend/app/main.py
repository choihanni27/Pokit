
from fastapi import FastAPI
from app.api.contest import router as contest_router
from app.api.schools import router as schools_router
from app.api.auth import router as auth_router
from app.api.activities import router as activities_router


app = FastAPI(
    title="Pokit Backend API",
    description="포킷 활동 분석 및 맞춤 추천 백엔드",
    version="0.1.0"
)

app.include_router(contest_router)
app.include_router(schools_router)
app.include_router(auth_router)
app.include_router(activities_router)


@app.get("/")
def root():
    return {
        "message": "Pokit Backend API"
    }


@app.get("/health")
def health_check():
    return {
        "status": "ok"
    }

@app.get("/contest")
def get_contests():
    return {
    "count": 0,
    "contests": []
    }

@app.get("/schools?keyword=schoolName")
def get_schools(schoolName: str):
    return {
        "count": 0,
        "schools": []
    }


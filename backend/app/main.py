
from fastapi import FastAPI

app = FastAPI(
    title="Pokit Backend API",
    description="포킷 활동 분석 및 맞춤 추천 백엔드",
    version="0.1.0"
)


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
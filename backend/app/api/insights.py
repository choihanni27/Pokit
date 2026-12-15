from datetime import datetime
from hashlib import sha256
import json
import logging
import os
from random import uniform
from time import sleep
from zoneinfo import ZoneInfo

import httpx
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, ConfigDict

from app.api.personal import CONTEST_CARD, Limit, Offset
from app.core.database import Database, all_rows, execute, one

logger = logging.getLogger(__name__)
router = APIRouter()
ANALYSIS_FIELDS = "id,job_id,activity_count,analyzed_at,strengths,weaknesses,feedback,activity_snapshot_hash"
ACTIVITY_FIELDS = "id,category,updated_at,is_awarded"
CONTEST_CATEGORY = {
    "해커톤": ("해커톤",),
    "교내 공모전": ("교내",),
    "교외 공모전": ("공모전", "경진대회"),
    "대외활동 및 프로젝트": ("대외활동", "프로젝트"),
}


class Feedback(BaseModel):
    model_config = ConfigDict(extra="forbid")
    strengths: list[str]
    weaknesses: list[str]
    feedback: str


def analysis_input(db: Database):
    profiles = execute(db.owned(db.client.table("profiles").select("job_id,experience_level"), "id")).data
    profile = profiles[0] if profiles else {}
    activities = all_rows(db.owned(db.client.table("activities").select(ACTIVITY_FIELDS)).order("id"))
    serialized = json.dumps([profile, activities], ensure_ascii=False, sort_keys=True)
    return profile, activities, sha256(serialized.encode()).hexdigest()


PROVIDER_LIMIT_CODES = {
    "rate_limit_exceeded", "slow_down", "insufficient_quota",
    "credit_balance_exhausted", "organization_spend_limit_exceeded",
    "project_spend_limit_exceeded", "api_key_spend_limit_exceeded",
    "organization_usage_limit_exceeded",
}
TEMPORARY_LIMIT_CODES = {"rate_limit_exceeded", "slow_down"}


def provider_limit_code(response: httpx.Response) -> str:
    try:
        code = response.json()["error"]["code"]
    except (ValueError, KeyError, TypeError):
        return "unknown"
    return code if isinstance(code, str) and code in PROVIDER_LIMIT_CODES else "unknown"


def retry_delay(response: httpx.Response) -> float | None:
    header = response.headers.get("Retry-After")
    if header is None:
        return uniform(0.5, 1.0)
    try:
        delay = float(header)
    except ValueError:
        return None
    return delay if 0 <= delay <= 2 else None


def feedback(job: str, level: str | None, activities: list[dict]) -> Feedback:
    key = os.getenv("OPENAI_API_KEY", "").strip()
    model = os.getenv("OPENAI_MODEL", "").strip()
    if not key or not model:
        raise HTTPException(503, "AI 분석 설정이 준비되지 않았습니다.")
    # Send only aggregate activity categories and award counts to the provider.
    summary: dict[str, dict[str, int]] = {}
    for item in activities:
        category = summary.setdefault(item["category"], {"count": 0, "awards": 0})
        category["count"] += 1
        category["awards"] += int(item["is_awarded"])
    payload = {
        "model": model,
        "store": False,
        "messages": [
            {"role": "system", "content": "한국어로 학생에게 활동 피드백을 주세요. 제공된 집계만 근거로 삼고, 성과나 기술을 추정하지 마세요."},
            {"role": "user", "content": json.dumps(
                {"job": job, "experience_level": level, "activities": summary}, ensure_ascii=False
            )},
        ],
        "response_format": {"type": "json_schema", "json_schema": {
            "name": "pokit_feedback", "strict": True, "schema": Feedback.model_json_schema(),
        }},
    }
    url = "https://api.openai.com/v1/chat/completions"
    headers = {"Authorization": f"Bearer {key}"}
    try:
        result = httpx.post(url, headers=headers, json=payload, timeout=25)
        if result.status_code == 429 and provider_limit_code(result) in TEMPORARY_LIMIT_CODES:
            delay = retry_delay(result)
            if delay is not None:
                sleep(delay)
                result = httpx.post(url, headers=headers, json=payload, timeout=25)
        result.raise_for_status()
        return Feedback.model_validate_json(result.json()["choices"][0]["message"]["content"])
    except httpx.HTTPStatusError as error:
        logger.warning(
            "AI provider rejected analysis request (status=%d, code=%s)",
            error.response.status_code,
            provider_limit_code(error.response) if error.response.status_code == 429 else "unknown",
        )
    except httpx.RequestError as error:
        logger.warning("AI provider connection failed (%s)", type(error).__name__)
    except (ValueError, KeyError, TypeError, IndexError) as error:
        logger.warning("AI provider returned invalid analysis (%s)", type(error).__name__)
    raise HTTPException(502, "AI 분석 응답을 가져오지 못했습니다.")


@router.get("/analysis/me", tags=["AI 분석"], summary="최근 활동 분석 조회",
            description="로그인 후 호출합니다. 결과가 없으면 null, 활동이나 프로필이 바뀌었으면 is_stale이 true입니다.")
def current_analysis(db: Database):
    rows = execute(db.owned(db.client.table("analysis_results").select(ANALYSIS_FIELDS))
                   .order("analyzed_at", desc=True).order("id").limit(1)).data
    if not rows:
        return {"analysis": None}
    row = rows[0]
    row["is_stale"] = row.pop("activity_snapshot_hash") != analysis_input(db)[2]
    return {"analysis": row}


@router.post("/analysis", tags=["AI 분석"], summary="내 활동 AI 분석 생성",
             description="본문 없이 호출합니다. 희망 직무, 경험 수준과 활동 유형별 집계를 바탕으로 분석합니다.")
def create_analysis(db: Database):
    profile, activities, snapshot = analysis_input(db)
    job_id = profile.get("job_id")
    if not activities or not job_id:
        raise HTTPException(409, "희망 직무를 선택하고 활동을 한 건 이상 등록하세요.")
    job = one(db.client.table("jobs").select("name").eq("id", job_id))["name"]
    result = feedback(job, profile.get("experience_level"), activities)
    row = one(db.client.table("analysis_results").insert({
        **result.model_dump(),
        "user_id": db.user_id,
        "job_id": job_id,
        "activity_count": len(activities),
        "activity_snapshot_hash": snapshot,
    }).select(ANALYSIS_FIELDS))
    row["is_stale"] = row.pop("activity_snapshot_hash") != analysis_input(db)[2]
    return {"analysis": row}


@router.get("/contest/recommendations", tags=["공고"], summary="내 공모전 추천",
            description="희망 직무 태그와 도전 활동 유형을 기준으로 마감 전 승인 공고의 우선순위를 정합니다.")
def recommendations(db: Database, limit: Limit = 20, offset: Offset = 0):
    rows = execute(db.owned(db.client.table("profiles").select("job_id,jobs(name)"), "id")).data
    job = (rows[0].get("jobs") or {}).get("name") if rows else None
    preferences = execute(db.owned(db.client.table("user_challenge_preferences")
                                  .select("challenge_activity_types(name)"))).data
    types = {row["challenge_activity_types"]["name"] for row in preferences if row["challenge_activity_types"]}
    keywords = {word for name in types for word in CONTEST_CATEGORY.get(name, ())}
    today = datetime.now(ZoneInfo("Asia/Seoul")).date().isoformat()
    contests = all_rows(db.client.table("contest").select(f"{CONTEST_CARD},job_tags")
                        .eq("review_status", "approved")
                        .or_(f"application_deadline.is.null,application_deadline.gte.{today}")
                        .order("application_deadline").order("id"))
    scores = []
    for contest in contests:
        tags = contest.pop("job_tags") or []
        text = f"{contest['category']} {contest['title']}"
        score = 2 * int(job in tags) + int(any(word in text for word in keywords))
        scores.append((score, contest))
    scores.sort(key=lambda item: item[0], reverse=True)
    cards = [card for _, card in scores[offset:offset + limit]]
    return {"count": len(cards), "total": len(scores), "contests": cards}

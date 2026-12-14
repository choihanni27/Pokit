import logging
import os
from functools import lru_cache

import httpx
from postgrest.exceptions import APIError
from supabase import SupabaseException, create_client

from app.core.config import SUPABASE_URL

TREND_KEYWORDS = {
    "ai": "AI",
    "개발": "개발",
    "게임": "게임",
    "기획": "기획",
    "디자인": "디자인",
    "소프트웨어": "소프트웨어",
    "아이디어": "아이디어",
    "앱": "앱",
    "웹": "웹",
    "코딩": "코딩",
    "해커톤": "해커톤",
}
logger = logging.getLogger(__name__)


@lru_cache(maxsize=1)
def get_trends_writer():
    key = os.getenv("SUPABASE_SECRET_KEY") or os.getenv("SUPABASE_SERVICE_ROLE_KEY")
    return create_client(SUPABASE_URL, key) if key else None


def record_search(query: str) -> None:
    keyword = TREND_KEYWORDS.get(query.strip().casefold())
    if keyword is None:
        return
    try:
        writer = get_trends_writer()
        if writer is not None:
            writer.rpc("record_contest_search", {"search_keyword": keyword}).execute()
    except (APIError, httpx.HTTPError, SupabaseException):
        logger.warning("공모전 검색 횟수를 저장할 수 없습니다.")

"""Infer Pokit job tags from explicit skills and roles in contest text."""

import re
import unicodedata

JOB_KEYWORDS = {
    "프론트엔드": (
        r"프론트\s*엔드|웹\s*(?:화면|UI)\s*(?:개발|구현)",
        r"\b(?:front[- ]?end|react(?:\.js)?|vue(?:\.js)?|angular|next\.js)\b",
    ),
    "백엔드": (
        r"백\s*엔드|(?<!게임 )(?<!게임)서버\s*(?:개발|구현|설계)|데이터베이스\s*(?:개발|설계)",
        r"\b(?:back[- ]?end|rest(?:ful)?\s+api|fastapi|django|spring\s+boot|node\.js)\b",
    ),
    "모바일 앱": (
        r"모바일\s*앱|(?:안드로이드|아이폰)\s*(?:앱|개발)",
        r"\b(?:flutter|react\s+native|swiftui|android\s+app|ios\s+app)\b",
    ),
    "AI & 데이터": (
        r"인공지능|머신\s*러닝|딥\s*러닝|데이터\s*(?:분석|사이언스)|컴퓨터\s*비전",
        r"\b(?:llm|machine\s+learning|deep\s+learning|data\s+(?:analysis|science))\b|\bai\s*(?:모델|개발|알고리즘|엔지니어|부트캠프)",
    ),
    "게임 클라이언트": (
        r"게임\s*(?:클라이언트|개발|제작)",
        r"\b(?:game\s+client|unity|unreal\s+engine|godot)\b",
    ),
    "게임 서버": (
        r"게임\s*서버|멀티플레이어\s*서버",
        r"\b(?:game|multiplayer)\s+server\b",
    ),
    "시스템 & 임베디드": (
        r"임베디드|펌웨어|아두이노|라즈베리\s*파이|운영체제\s*(?:개발|구현)|사물\s*인터넷",
        r"\b(?:embedded|firmware|arduino|raspberry\s+pi|iot|rtos)\b",
    ),
    "풀스택": (r"풀\s*스택|\bfull[- ]?stack\b",),
}
JOB_PATTERNS = {
    job: re.compile("|".join(keywords), re.IGNORECASE)
    for job, keywords in JOB_KEYWORDS.items()
}

STORED_TEXT_FIELDS = ("title", "description", "category", "application_method")


def infer_job_tags(*texts: str | None) -> list[str]:
    text = unicodedata.normalize("NFKC", "\n".join(value for value in texts if value))
    return [job for job, pattern in JOB_PATTERNS.items() if pattern.search(text)]

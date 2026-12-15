"""Rank eligible public contests using signals from the signed-in user."""

import re

CONTEST_CATEGORY = {
    "해커톤": ("해커톤",),
    "교내 공모전": ("교내",),
    "교외 공모전": ("공모전", "경진대회"),
    "대외활동 및 프로젝트": ("대외활동", "프로젝트"),
}
ACTIVITY_CATEGORY_KEYWORDS = {
    "프로젝트": ("프로젝트",),
    "공모전": ("공모전", "경진대회"),
    "대외활동": ("대외활동",),
    "해커톤": ("해커톤",),
}
INTRODUCTORY = re.compile(r"입문자|초보자|초급자|초급 과정|기초 과정|경험 없어도|사전 경험 불필요")
ADVANCED = re.compile(r"중급자|상급자|중급 이상|고급 과정|심화 과정|개발 경험 필수")
SKILLS = tuple(re.compile(pattern, re.IGNORECASE) for pattern in (
    r"(?<![a-z])(?:rest\s+)?api(?![a-z])",
    r"데이터베이스|(?<![a-z])sql(?![a-z])|데이터 모델링",
    r"자동화 테스트|테스트 코드|단위 테스트|통합 테스트",
    r"배포|ci/cd|도커|docker",
    r"협업|팀 프로젝트|코드 리뷰",
    r"데이터 분석|데이터 시각화|통계 분석",
    r"머신\s*러닝|딥\s*러닝|모델 학습",
    r"접근성|반응형|ui\s*구현|ux\s*설계",
))


def terms_for_skills(text):
    return {pattern for pattern in SKILLS if pattern.search(text)}


def contest_score(contest, job, level, preferences, activity_keywords, weak_skills,
                  bookmark_jobs, bookmark_categories):
    tags = set(contest.get("job_tags") or [])
    title_and_category = f"{contest['title']} {contest['category'] or ''}"
    detail = " ".join(filter(None, (
        title_and_category, contest.get("description"), contest.get("application_method"),
        " ".join(contest.get("skill_tags") or []),
    )))
    score = 3 * (job in tags)
    score += 2 * any(word in title_and_category for word in preferences)
    score += 2 * bool(weak_skills & terms_for_skills(detail))
    score += any(word in title_and_category for word in activity_keywords)
    category = contest["category"]
    score += bool(tags & bookmark_jobs) or (
        category not in (None, "", "기타") and category in bookmark_categories
    )

    if level in {"입문", "초급"}:
        score += bool(INTRODUCTORY.search(detail))
        score -= bool(ADVANCED.search(detail))
    if level in {"중급", "상급"}:
        score += bool(ADVANCED.search(detail))
    return score


import argparse
import json # 파이썬 데이터 -> JSON
import os
import re # 정규표현식으로 날짜 검색
from copy import copy
import time # 크롤링 요청 사이에 대기 시간 설정
from datetime import datetime # 날짜 값 올바른지 확인
from urllib.parse import parse_qs, urljoin, urlparse
from zoneinfo import ZoneInfo

import httpx
from bs4 import BeautifulSoup # 원하는 태그 검색
from dotenv import load_dotenv
from postgrest.exceptions import APIError
from supabase import create_client

if __package__:
    from .contest_job_tags import infer_job_tags
    from .contest_storage import insert_contests
else:
    from contest_job_tags import infer_job_tags
    from contest_storage import insert_contests


BASE_URL = "https://www.wevity.com"

# 웹·모바일·IT 공모전 목록 페이지 주소
LIST_URL = (
    "https://www.wevity.com/"
    "?c=find&cidx=20&gub=1&s=1"
)

DETAIL_SECTIONS = {
    "awards": ("시상", "시상내역", "시상계획", "시상내용", "시상규모", "공모전시상내역", "상금"),
    "contact": ("문의", "문의처", "문의사항", "문의방법", "문의및안내"),
    "application_method": ("접수방법", "신청방법", "지원방법", "참가방법", "제출방법", "응모방법"),
    "competition_schedule": ("대회일정", "공모일정", "공모전일정", "행사일정", "진행일정", "추진일정", "심사일정"),
}
SECTION_FIELDS = {label: field for field, labels in DETAIL_SECTIONS.items() for label in labels}


def extract_detail_sections(soup):
    fields = dict.fromkeys(DETAIL_SECTIONS)
    body = soup.select_one(".comm-desc")
    if body is None:
        return fields

    body = copy(body)
    parts = {field: [] for field in DETAIL_SECTIONS}
    for element in body.select("br, p, div, li, tr, h1, h2, h3, h4, h5, h6"):
        element.insert_after("\n")
    active = None
    for raw in body.get_text().splitlines():
        line = re.sub(r"\s+", " ", raw).strip()
        if not line:
            continue
        marked = line.startswith(("■", "□", "◆", "▶", "※"))
        heading, _, inline = line.lstrip("■□●○◆▶※ ").partition(":")
        field = SECTION_FIELDS.get(heading.replace(" ", ""))
        if field or marked:
            active = field
            if active and inline.strip():
                parts[active].append(inline.strip())
        elif active:
            parts[active].append(line)

    for field, lines in parts.items():
        fields[field] = "\n".join(lines) or None
    if fields["awards"] is None:
        fields["awards"] = find_field(soup, ["총 상금", "시상 내역"])
    return fields


# 날짜 변환 함수 (YYYY-MM-DD 형식으로 변환)
def parse_date(value):
    """YYYY.MM.DD, YYYY-MM-DD 등을 YYYY-MM-DD로 변환"""
    match = re.search(
        r"(20\d{2})[.\-/]\s*(\d{1,2})[.\-/]\s*(\d{1,2})",
        value or ""
    )
    r'''
    20\d{2} - 20으로 시작하는 4자리 연도
    [.\-/] - ., -, / 중 하나
    \s*: 공백이 0개 이상
    \d{1,2}: 1~2자리 숫자
    (...): 찾은 값을 그룹으로 저장
    '''

    if not match:
        return None

    # 날짜 값 존재하는지 검증
    try:
        return datetime(
            int(match.group(1)), # 년
            int(match.group(2)), # 월
            int(match.group(3)) # 일
        ).date().isoformat()

    except ValueError:
        return None

# 날짜 범위 추출 함수 (시작일, 종료일)
def parse_date_range(value):
    """문자열에서 날짜 2개를 찾아 시작일과 종료일 추출"""
    pattern = r"20\d{2}[.\-/]\s*\d{1,2}[.\-/]\s*\d{1,2}"

    matches = re.findall(pattern, value or "")

    start = parse_date(matches[0]) if matches else None
    end = parse_date(matches[1]) if len(matches) > 1 else None

    return start, end

# HTML 태그에서 특정 항목 찾기
def find_field(soup, labels):
    """표나 목록에서 '주최/주관' 등의 항목 찾기"""
    for tag in soup.find_all(["th", "dt", "strong", "span", "li"]):
        label = tag.get_text(" ", strip=True)

        if label in labels:
            # 위비티는 라벨 span 뒤에 값을 같은 li의 텍스트로 넣기도 한다.
            if tag.name == "span" and tag.parent.name == "li":
                value = tag.parent.get_text(" ", strip=True)[len(label):].strip(" :")
                if value:
                    return value

            sibling = tag.find_next_sibling()

            if sibling:
                return sibling.get_text(" ", strip=True)

        for prefix in labels:
            if label.startswith(prefix + ":"):
                return label[len(prefix) + 1:].strip()

    return None

# 포스터 후보 이미지 추출
def extract_poster(soup, detail_url):
    """포스터 후보 이미지의 URL 추출"""
    for image in soup.select(".img .thumb img"):
        src = image.get("data-src") or image.get("src") or ""
        poster_url = urljoin(detail_url, src)
        parsed = urlparse(poster_url)
        if parsed.scheme in {"http", "https"} and parsed.path.startswith("/upload/contest/"):
            return poster_url

    images = soup.select(
        "img[src], img[data-src]"
    )

    for img in images:
        src = img.get("data-src") or img.get("src")

        if not src:
            continue

        alt = img.get("alt", "")
        src_lower = src.lower()

        # 로고, 아이콘, 버튼 이미지는 제외
        if any(word in src_lower for word in [
            "logo", "icon", "btn", "banner", "loading"
        ]):
            continue

        # 명확하게 포스터로 표시된 이미지만 선택
        if "포스터" in alt or "poster" in src_lower:
            return urljoin(detail_url, src)

    return None

#
def get_contest_links(client, limit=5):
    """목록 페이지에서 공고 상세 URL 수집"""
    response = client.get(LIST_URL)
    response.raise_for_status()

    soup = BeautifulSoup(
        response.text,
        "html.parser"
    )

    links = []
    seen = set()

    for a in soup.select('a[href*="ix="]'):
        href = a.get("href", "")
        full_url = urljoin(BASE_URL, href)

        parsed = urlparse(full_url)
        params = parse_qs(parsed.query)

        if parsed.netloc != "www.wevity.com":
            continue

        if params.get("c") != ["find"]:
            continue

        contest_id = params.get("ix", [None])[0]

        if not contest_id or contest_id in seen:
            continue

        seen.add(contest_id)
        links.append(full_url)

        if len(links) >= limit:
            break

    return links

# 공모전 원본 링크 추출
def extract_original_url(soup, detail_url):
    """위비티 상세 페이지에서 공식 홈페이지 링크 추출"""

    for li in soup.find_all("li"):
        text = li.get_text(" ", strip=True)

        if text.startswith("홈페이지"):
            link = li.find("a", href=True)

            if link:
                original_url = urljoin(
                    detail_url,
                    link["href"]
                )

                return original_url

    return None


def get_contest_detail(client, url):
    """공고 상세 페이지에서 필요한 정보 추출"""
    response = client.get(url)
    response.raise_for_status()

    soup = BeautifulSoup(
        response.text,
        "html.parser"
    )

    heading = soup.find("h1") or soup.find("h2")

    title = (
        heading.get_text(" ", strip=True)
        if heading else None
    )

    if not title:
        meta = soup.find(
            "meta", attrs={"property": "og:title"}
        )
        title = meta.get("content") if meta else None

    organizer = find_field(
        soup,
        ["주최/주관", "주최사", "주최", "주관"]
    )
    if organizer:
        names = [name.strip() for name in organizer.split(" / ")]
        organizer = " / ".join(dict.fromkeys(names))

    application_period = find_field(
        soup,
        ["접수기간", "접수 기간", "모집기간"]
    )

    # 표기 방식이 다양한 활동 날짜는 후보만 탐색
    activity_period = find_field(
        soup,
        ["활동기간", "활동 기간", "행사기간", "행사 기간"]
    )

    application_start, application_deadline = parse_date_range(
        application_period
    )
    if application_deadline is None:
        application_deadline = parse_date(find_field(
            soup, ["접수마감", "접수 마감", "마감일", "접수 마감일"]
        ))
        if application_deadline is None and re.search(r"^\s*[~～]|까지", application_period or ""):
            application_deadline = application_start
        application_start = None
    if application_deadline is None or (application_start and application_start > application_deadline):
        application_start = None

    activity_start, activity_end = parse_date_range(
        activity_period
    )

    # 위비티 상세 페이지에서 공모전 공식 링크 추출
    original_url = extract_original_url(soup, url)

    body = soup.select_one(".comm-desc")
    return {
        "title": title,
        "job_tags": infer_job_tags(title, body.get_text(" ", strip=True) if body else None),
        "application_start": application_start,
        "application_deadline": application_deadline,
        "activity_start": activity_start,
        "activity_end": activity_end,
        "poster_url": extract_poster(soup, url),
        "organizer": organizer,
        "source_name": "wevity",
        "source_url": original_url,
        "wevity_url": url,
        **extract_detail_sections(soup),
    }



def crawl_wevity(limit=5):
    contests = []
    today = datetime.now(ZoneInfo("Asia/Seoul")).date().isoformat()

    headers = {
        "User-Agent": "PokitResearchCrawler/0.1"
    }

    with httpx.Client(
        headers=headers,
        timeout=15.0,
        follow_redirects=True
    ) as client:

        links = get_contest_links(client, limit * 3)

        print("상세 페이지 링크:", len(links))

        for index, url in enumerate(links, start=1):
            # 상세 페이지에 연속으로 과도한 요청을 보내지 않음
            time.sleep(2) # 요청 사이 2초 대기 (연속으로 요청하지 않도록 함)

            try:
                contest = get_contest_detail(client, url)
                deadline = contest["application_deadline"]
                if deadline and deadline < today:
                    print(f"[{index}] 마감 공고 건너뜀: {contest['title']}")
                    continue
                contests.append(contest)

                print(f"[{index}] 수집: {contest['title']}")
                if len(contests) >= limit:
                    break

            except httpx.HTTPError as e:
                print(f"[{index}] 요청 실패: {type(e).__name__}")

    return contests


def save_contests(supabase, contests):
    rows_by_url = {}
    for contest in contests:
        title = (contest["title"] or "").strip()
        if not title:
            continue

        official_url = contest["source_url"]
        parsed_url = urlparse(official_url or "")
        if parsed_url.scheme not in {"http", "https"} or not parsed_url.hostname:
            source_url = contest["wevity_url"]
        else:
            source_url = official_url

        poster_url = contest.get("poster_url")
        parsed_poster = urlparse(poster_url or "")
        if parsed_poster.scheme not in {"http", "https"} or not parsed_poster.hostname:
            poster_url = None

        rows_by_url.setdefault(source_url, {
            "title": title,
            "organizer": contest["organizer"],
            "application_start": contest.get("application_start"),
            "application_deadline": contest["application_deadline"],
            "activity_start": contest["activity_start"],
            "activity_end": contest["activity_end"],
            "source_url": source_url,
            "poster_url": poster_url,
            "review_status": "pending",
            "job_tags": contest.get("job_tags") or infer_job_tags(title, contest.get("application_method")),
            **{field: contest.get(field) for field in DETAIL_SECTIONS},
        })

    inserted = insert_contests(supabase, list(rows_by_url.values()))
    inserted_urls = {row["source_url"] for row in inserted}
    for source_url, row in rows_by_url.items():
        if source_url in inserted_urls:
            continue
        if row["job_tags"]:
            (supabase.table("contest").update({"job_tags": row["job_tags"]})
             .eq("source_url", source_url).eq("job_tags", "{}").execute())
        for field in ("organizer", "poster_url", "application_start", *DETAIL_SECTIONS):
            if not row[field]:
                continue
            update = (
                supabase.table("contest")
                .update({field: row[field]})
                .eq("source_url", source_url)
                .is_(field, "null")
            )
            if field == "application_start":
                update.or_(f"application_deadline.is.null,application_deadline.gte.{row[field]}")
            update.execute()
    return len(inserted)


def main():
    parser = argparse.ArgumentParser(description="위비티 공모전 수집")
    parser.add_argument("--limit", type=int, default=5, help="최대 수집 건수")
    parser.add_argument("--save", action="store_true", help="Supabase에 검토 대기로 저장")
    args = parser.parse_args()
    if args.limit < 1:
        parser.error("--limit은 1 이상이어야 합니다.")

    supabase = None
    if args.save:
        load_dotenv()
        url = os.getenv("SUPABASE_URL")
        key = os.getenv("SUPABASE_SECRET_KEY") or os.getenv("SUPABASE_SERVICE_ROLE_KEY")
        if not url or not key:
            parser.error("SUPABASE_URL과 SUPABASE_SECRET_KEY 또는 SUPABASE_SERVICE_ROLE_KEY가 필요합니다.")
        supabase = create_client(url, key)

    try:
        contests = crawl_wevity(limit=args.limit)
    except httpx.HTTPError as error:
        parser.exit(1, f"위비티 목록 조회 실패 ({type(error).__name__})\n")
    if supabase is None:
        print(json.dumps(contests, ensure_ascii=False, indent=2))
        return

    try:
        saved = save_contests(supabase, contests)
    except APIError as error:
        parser.exit(1, f"Supabase 저장 실패 ({error.code})\n")
    print(f"수집 {len(contests)}건, 신규 저장 {saved}건")


if __name__ == "__main__":
    main()

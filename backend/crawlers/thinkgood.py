"""Collect open high-school contest leads from the public Thinkgood list."""

import argparse
from datetime import date, datetime
import json
import os
import time
from urllib.parse import urljoin, urlsplit
from zoneinfo import ZoneInfo

from bs4 import BeautifulSoup
from dotenv import load_dotenv
import httpx
from postgrest.exceptions import APIError
from supabase import create_client

from crawlers.contest_job_tags import infer_job_tags
from crawlers.contest_storage import insert_contests

BASE_URL = "https://www.thinkcontest.com"
LIST_PATH = "/thinkgood/user/contest/subList.do"
DETAIL_PATH = "/thinkgood/user/contest/view.do"
FIELDS = {"기획/아이디어", "게임/소프트웨어"}
PAGE_SIZE = 5


def label_set(value):
    return {label.strip() for label in (value or "").split(",")}


def parse_list_date(value):
    try:
        return date.fromisoformat(value[:10]) if value else None
    except ValueError:
        return None


def matches(row, today):
    deadline = parse_list_date(row.get("finish_dt"))
    return (
        row.get("reg_type") == "contest"
        and row.get("process") in {"ING", "INGEND"}
        and bool(label_set(row.get("contest_field_nm")) & FIELDS)
        and "고등학생" in label_set(row.get("enter_qualified_nm"))
        and deadline is not None
        and deadline >= today
    )


def original_url(html):
    soup = BeautifulSoup(html, "html.parser") if isinstance(html, str) else html
    hosts = set()
    for label in soup.select(".tit"):
        if label.get_text(strip=True) not in {"홈페이지", "공식 홈페이지", "공식홈페이지"}:
            continue
        value = label.find_next_sibling(class_="txt")
        if value is None:
            continue
        for link in value.select("a[href]"):
            url = urljoin(BASE_URL, link["href"].strip())
            parsed = urlsplit(url)
            host = parsed.hostname
            if (
                parsed.scheme in {"http", "https"} and host
                and host != "thinkcontest.com" and not host.endswith(".thinkcontest.com")
                and "¬" not in url
            ):
                if parsed.query or parsed.path.strip("/").lower() not in {"", "ko", "en", "index.html"}:
                    return url
                hosts.add(host)
    # A generic host homepage only helps verify a specific URL shown in the notice.
    candidates = set()
    for link in soup.select("a[href]"):
        url = link["href"].strip()
        parsed = urlsplit(url)
        if (
            parsed.scheme in {"http", "https"} and parsed.hostname in hosts
            and "¬" not in url and link.get_text(strip=True) == url
            and (parsed.query or parsed.path.strip("/").lower() not in {"", "ko", "en", "index.html"})
        ):
            candidates.add(url)
    if len(candidates) == 1:
        return candidates.pop()
    return None


def collect(client, limit, pages, today):
    rows_by_url = {}
    seen_ids = set()
    for page in range(1, pages + 1):
        if page > 1:
            time.sleep(1)
        response = client.post(LIST_PATH, json={
            "contest_field": "CCFD005|CCFD002",
            "enter_qualified": "PCQF004",
            "recordsPerPage": PAGE_SIZE,
            "currentPageNo": page,
            "searchStatus": "Y",
            "sidx": "putup_sdt",
            "sord": "DESC",
            "host_organ": "",
            "award_size": "",
        })
        response.raise_for_status()
        result = response.json()
        if result.get("status") not in (1, "1"):
            raise ValueError("씽굿 목록 조회에 실패했습니다.")
        rows = result.get("listJsonData") or []
        if not rows:
            break
        for row in rows:
            contest_id = row.get("contest_pk")
            title = (row.get("program_nm") or "").strip()
            if not title or not contest_id or contest_id in seen_ids or not matches(row, today):
                continue
            seen_ids.add(contest_id)
            time.sleep(1)
            try:
                detail = client.get(DETAIL_PATH, params={"contest_pk": contest_id})
                detail.raise_for_status()
            except httpx.HTTPError as error:
                print(f"상세 조회 실패 ({contest_id}, {type(error).__name__})")
                continue
            soup = BeautifulSoup(detail.text, "html.parser")
            source_url = original_url(soup)
            if not source_url or source_url in rows_by_url:
                continue
            start = parse_list_date(row.get("accept_dt"))
            deadline = parse_list_date(row["finish_dt"])
            body = soup.select_one("article, .view_content, .view-content, .view_cont, .contest-content")
            summary = soup.find("meta", property="og:description")
            rows_by_url[source_url] = {
                "title": title,
                "job_tags": infer_job_tags(
                    title, summary.get("content") if summary else None,
                    body.get_text(" ", strip=True) if body else None,
                ),
                "organizer": (row.get("comapny_nm") or "").strip() or None,
                "application_start": start.isoformat() if start and start <= deadline else None,
                "application_deadline": deadline.isoformat(),
                "source_url": source_url,
                "review_status": "pending",
            }
            if len(rows_by_url) >= limit:
                return list(rows_by_url.values())
    return list(rows_by_url.values())


def main():
    parser = argparse.ArgumentParser(description="씽굿의 고등학생 대상 접수 중 공모전 후보 수집")
    parser.add_argument("--limit", type=int, choices=range(1, 26), default=5, metavar="1-25")
    parser.add_argument("--pages", type=int, choices=range(1, 11), default=3, metavar="1-10")
    parser.add_argument("--save", action="store_true", help="공식 원문 링크가 있는 후보를 검토 대기로 저장")
    args = parser.parse_args()
    try:
        with httpx.Client(
            base_url=BASE_URL, timeout=12, follow_redirects=True,
            headers={"User-Agent": "PokitResearchCrawler/0.1"},
        ) as client:
            rows = collect(client, args.limit, args.pages, datetime.now(ZoneInfo("Asia/Seoul")).date())
        if not args.save:
            print(json.dumps(rows, ensure_ascii=False, indent=2))
            return
        load_dotenv()
        url = os.getenv("SUPABASE_URL")
        key = os.getenv("SUPABASE_SECRET_KEY") or os.getenv("SUPABASE_SERVICE_ROLE_KEY")
        if not url or not key:
            parser.error("SUPABASE_URL과 서버용 Supabase 키가 필요합니다.")
        saved = insert_contests(create_client(url, key), rows)
        print(f"수집 {len(rows)}건, 신규 저장 {len(saved)}건")
    except (httpx.HTTPError, ValueError, APIError) as error:
        parser.exit(1, f"씽굿 수집 또는 저장 실패 ({type(error).__name__})\n")


if __name__ == "__main__":
    main()

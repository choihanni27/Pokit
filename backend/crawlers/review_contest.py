"""Review a collected contest with the operator's Supabase credentials."""

import argparse
import json
import os
from datetime import datetime
from uuid import UUID
from zoneinfo import ZoneInfo

from dotenv import load_dotenv
from postgrest.exceptions import APIError
from supabase import create_client


def main():
    parser = argparse.ArgumentParser(description="검토 대기 공모전 조회 및 승인·반려")
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("list", help="검토 대기 공고 조회")
    approve = commands.add_parser("approve", help="검토 대기 공고 공개")
    approve.add_argument("contest_id", type=UUID)
    approve.add_argument(
        "--verified", action="store_true", required=True,
        help="공식 공고, 접수 일정, 고등학생 참가 자격 및 중복 여부 확인",
    )
    reject = commands.add_parser("reject", help="검토 대기 공고 반려")
    reject.add_argument("contest_id", type=UUID)
    args = parser.parse_args()

    load_dotenv()
    url = os.getenv("SUPABASE_URL")
    key = os.getenv("SUPABASE_SECRET_KEY") or os.getenv("SUPABASE_SERVICE_ROLE_KEY")
    if not url or not key:
        parser.error("SUPABASE_URL과 서버용 Supabase 키가 필요합니다.")

    contests = create_client(url, key).table("contest")
    try:
        if args.action == "list":
            rows = (
                contests.select("id,title,organizer,application_deadline,source_url,high_school_eligible")
                .eq("review_status", "pending")
                .order("created_at")
                .execute().data
            )
            print(json.dumps(rows, ensure_ascii=False, indent=2))
            return

        values = {"review_status": "rejected"}
        if args.action == "approve":
            values = {"review_status": "approved", "high_school_eligible": True}
        query = contests.update(values).eq("id", str(args.contest_id)).eq("review_status", "pending")
        if args.action == "approve":
            today = datetime.now(ZoneInfo("Asia/Seoul")).date()
            query = query.gte("application_deadline", today.isoformat()).not_.is_("organizer", "null")
        rows = query.select("id,title,review_status").execute().data
    except APIError as error:
        parser.exit(1, f"공고 검토 요청 실패 ({error.code})\n")

    if not rows:
        parser.exit(1, "변경된 공고가 없습니다. 공고 ID, 검토 상태, 주최사와 마감일을 확인하세요.\n")
    print(json.dumps(rows[0], ensure_ascii=False))


if __name__ == "__main__":
    main()

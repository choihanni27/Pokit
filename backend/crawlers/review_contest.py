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

from crawlers.contest_job_tags import JOB_KEYWORDS, STORED_TEXT_FIELDS, infer_job_tags



def backfill_job_tags(client, apply):
    after = None
    while True:
        query = (client.table("contest").select("id," + ",".join(STORED_TEXT_FIELDS))
                 .in_("review_status", ["pending", "approved"]).eq("job_tags", "{}")
                 .order("id").limit(100))
        if after is not None:
            query = query.gt("id", after)
        rows = query.execute().data
        if not rows:
            return
        for row in rows:
            tags = infer_job_tags(*(row.get(field) for field in STORED_TEXT_FIELDS))
            if not tags:
                continue
            if apply:
                updated = (client.table("contest").update({"job_tags": tags})
                           .eq("id", row["id"]).eq("job_tags", "{}")
                           .in_("review_status", ["pending", "approved"]).execute().data)
                if not updated:
                    continue
            print(json.dumps({"id": row["id"], "title": row["title"], "job_tags": tags},
                             ensure_ascii=False))
        after = rows[-1]["id"]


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
    approve.add_argument("--job-tag", action="append", choices=JOB_KEYWORDS,
                         help="검토한 직무 태그로 후보를 교체합니다. 여러 번 지정할 수 있습니다.")
    approve.add_argument("--clear-job-tags", action="store_true", help="직무 태그 후보를 모두 제거합니다.")
    backfill = commands.add_parser("backfill-job-tags", help="기존 공고의 빈 직무 태그 후보 조회")
    backfill.add_argument("--apply", action="store_true", help="후보를 빈 직무 태그에 저장")
    reject = commands.add_parser("reject", help="검토 대기 공고 반려")
    reject.add_argument("contest_id", type=UUID)
    args = parser.parse_args()

    load_dotenv()
    url = os.getenv("SUPABASE_URL")
    key = os.getenv("SUPABASE_SECRET_KEY") or os.getenv("SUPABASE_SERVICE_ROLE_KEY")
    if not url or not key:
        parser.error("SUPABASE_URL과 서버용 Supabase 키가 필요합니다.")

    client = create_client(url, key)
    contests = client.table("contest")
    try:
        if args.action == "backfill-job-tags":
            backfill_job_tags(client, args.apply)
            return
        if args.action == "list":
            rows = (
                contests.select("id,title,organizer,application_deadline,source_url,high_school_eligible,job_tags")
                .eq("review_status", "pending")
                .order("created_at")
                .execute().data
            )
            print(json.dumps(rows, ensure_ascii=False, indent=2))
            return

        values = {"review_status": "rejected"}
        if args.action == "approve":
            values = {"review_status": "approved", "high_school_eligible": True}
            if args.clear_job_tags and args.job_tag:
                parser.error("--clear-job-tags와 --job-tag 중 하나를 지정하세요.")
            if args.clear_job_tags or args.job_tag:
                values["job_tags"] = list(dict.fromkeys(args.job_tag or []))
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

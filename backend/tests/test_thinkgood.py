from datetime import date
import json
from unittest import TestCase
from unittest.mock import patch

import httpx

from crawlers.thinkgood import collect


class ThinkgoodTest(TestCase):
    @patch("crawlers.thinkgood.time.sleep")
    def test_filters_candidates_and_collapses_shared_original_links(self, _sleep):
        candidate = {
            "program_nm": "청소년 게임 공모전",
            "comapny_nm": "예시 기관",
            "reg_type": "contest",
            "process": "ING",
            "contest_field_nm": "게임/소프트웨어, 대회",
            "enter_qualified_nm": "중학생, 고등학생",
            "finish_dt": "2027-01-05 00:00:00.0",
        }
        listing = [
            {**candidate, "contest_pk": 1, "enter_qualified_nm": "대학생"},
            {**candidate, "contest_pk": 2, "contest_field_nm": "디자인"},
            {**candidate, "contest_pk": 3},
            {**candidate, "contest_pk": 4, "contest_field_nm": "기획/아이디어"},
            {**candidate, "contest_pk": 5, "process": "END"},
        ]
        requests = []

        def handle(request):
            requests.append(request)
            if request.method == "POST":
                sent = json.loads(request.content)
                self.assertEqual(sent["contest_field"], "CCFD005|CCFD002")
                self.assertEqual(sent["enter_qualified"], "PCQF004")
                return httpx.Response(200, json={"status": 1, "listJsonData": listing})
            return httpx.Response(200, text=(
                '<div class="tit">홈페이지</div><div class="txt">'
                '<a href="https://host.example/contests/7">공식 공고</a></div>'
                '<article>Flutter로 모바일 앱 개발</article>'
            ))

        with httpx.Client(base_url="https://example.test", transport=httpx.MockTransport(handle)) as client:
            rows = collect(client, limit=5, pages=1, today=date(2026, 12, 14))
        self.assertEqual([r.url.params.get("contest_pk") for r in requests[1:]], ["3", "4"])
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["source_url"], "https://host.example/contests/7")
        self.assertEqual(rows[0]["review_status"], "pending")
        self.assertEqual(rows[0]["job_tags"], ["모바일 앱"])

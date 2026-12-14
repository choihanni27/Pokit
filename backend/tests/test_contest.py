from types import SimpleNamespace
from unittest import TestCase
from unittest.mock import patch
from uuid import uuid4

import httpx
from fastapi.testclient import TestClient
from postgrest import SyncPostgrestClient

from app.main import app


class ContestListTests(TestCase):
    def setUp(self):
        self.client = self.enterContext(TestClient(app))
        self.enterContext(patch("app.api.contest.record_search"))
        self.requests = []
        self.responses = iter(())

        def handle(request):
            self.requests.append(request)
            return next(self.responses)

        http = self.enterContext(httpx.Client(transport=httpx.MockTransport(handle)))
        postgrest = SyncPostgrestClient("https://example.test", http_client=http)
        self.enterContext(patch(
            "app.api.contest.supabase", SimpleNamespace(table=postgrest.from_)
        ))

    def test_default_list_preserves_limit_and_filters_to_approved(self):
        self.responses = iter([httpx.Response(200, json=[], headers={"Content-Range": "*/0"})])

        response = self.client.get("/contest")

        self.assertEqual(response.json(), {"count": 0, "contests": [], "total": 0})
        params = self.requests[0].url.params
        self.assertEqual(params["review_status"], "eq.approved")
        self.assertIn("poster_url", params["select"])
        self.assertIn("recruitment_status", params["select"])
        self.assertEqual(params["limit"], "50")
        self.assertEqual(params["order"], "application_deadline.asc,id.asc")

    def test_search_filters_and_pagination_make_one_filtered_query(self):
        self.responses = iter([
            httpx.Response(206, json=[{"title": "AI 공모전"}], headers={"Content-Range": "2-2/5"})
        ])

        response = self.client.get("/contest", params={
            "q": " AI ", "category": "AI", "high_school_eligible": "false",
            "recruitment_status": "closing_soon",
            "deadline_from": "2026-12-01", "deadline_to": "2027-01-01",
            "sort": "newest", "limit": 1, "offset": 2,
        })

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["total"], 5)
        self.assertEqual(response.json()["count"], 1)
        request, = self.requests
        self.assertIn("count=exact", request.headers["Prefer"])
        params = request.url.params
        self.assertEqual(params["review_status"], "eq.approved")
        self.assertEqual(params["title"], "ilike.%AI%")
        self.assertEqual(params["category"], "eq.AI")
        self.assertEqual(params["high_school_eligible"], "eq.false")
        self.assertEqual(params["recruitment_status"], "eq.closing_soon")
        self.assertEqual(params.get_list("application_deadline"), [
            "gte.2026-12-01", "lte.2027-01-01"
        ])
        self.assertEqual(params["order"], "created_at.desc,id.asc")
        self.assertEqual((params["limit"], params["offset"]), ("1", "2"))

    def test_out_of_range_page_returns_empty_page_with_total(self):
        self.responses = iter([
            httpx.Response(416, json={
                "code": "PGRST103", "message": "Range error",
                "details": "An offset of 2 was requested, but there are only 1 rows.",
                "hint": None,
            }),
            httpx.Response(206, json=[{"title": "공모전"}], headers={"Content-Range": "0-0/1"}),
        ])

        response = self.client.get("/contest", params={"offset": 2})

        self.assertEqual(response.json(), {"count": 0, "contests": [], "total": 1})
        self.assertNotIn("offset", self.requests[1].url.params)

    def test_invalid_date_range_does_not_query_database(self):
        response = self.client.get(
            "/contest", params={"deadline_from": "2027-01-01", "deadline_to": "2026-12-01"}
        )
        self.assertEqual(response.status_code, 422)
        self.assertEqual(self.requests, [])


class ContestDetailTests(TestCase):
    def setUp(self):
        self.client = self.enterContext(TestClient(app))
        self.supabase = self.enterContext(patch("app.api.contest.supabase"))
        self.contest_id = str(uuid4())
        self.url = f"/contest/{self.contest_id}"
        self.query = self.supabase.table.return_value.select.return_value
        self.filtered_query = self.query.eq.return_value.eq.return_value
        self.execute = self.filtered_query.limit.return_value.execute

    def test_approved_contest_returns_public_details(self):
        contest = {
            "id": self.contest_id,
            "title": "청소년 소프트웨어 공모전",
            "description": "공모전 상세 안내",
            "target_audience": "고등학생",
            "high_school_eligible": True,
            "application_start": "2026-12-01",
            "application_deadline": "2026-12-31",
            "poster_url": "https://example.test/poster.jpg",
            "awards": "대상 100만원",
            "contact": "hello@example.test",
            "application_method": "공식 홈페이지",
            "competition_schedule": "예선 심사 1월 10일",
        }
        self.execute.return_value = SimpleNamespace(data=[contest])

        response = self.client.get(self.url)

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"contest": contest})
        self.supabase.table.assert_called_once_with("contest")
        fields = self.supabase.table.return_value.select.call_args.args[0]
        for field in ("poster_url", "awards", "contact", "application_method", "competition_schedule"):
            self.assertIn(field, fields)
        self.query.eq.assert_called_once_with("id", self.contest_id)
        self.query.eq.return_value.eq.assert_called_once_with(
            "review_status", "approved"
        )
        self.filtered_query.limit.assert_called_once_with(1)

    def test_contest_hidden_by_approval_filter_or_missing_returns_404(self):
        self.execute.return_value = SimpleNamespace(data=[])

        response = self.client.get(self.url)

        self.assertEqual(response.status_code, 404)
        self.assertEqual(response.json(), {"detail": "공고를 찾을 수 없습니다."})

    def test_invalid_uuid_returns_422_without_query(self):
        response = self.client.get("/contest/invalid-id")

        self.assertEqual(response.status_code, 422)
        self.supabase.table.assert_not_called()

    def test_database_error_returns_503(self):
        self.execute.side_effect = RuntimeError("upstream failure")

        response = self.client.get(self.url)

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json(), {"detail": "공고 정보를 불러오지 못했습니다."}
        )

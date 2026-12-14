from types import SimpleNamespace
from unittest import TestCase
from unittest.mock import patch

from fastapi.testclient import TestClient

from app.main import app
from app.services.search_trends import record_search


class SearchTrendsTest(TestCase):
    @patch("app.api.contest.supabase")
    def test_public_route_matches_before_contest_uuid(self, db):
        db.rpc.return_value.execute.return_value = SimpleNamespace(data=[{"keyword": "AI"}])
        with TestClient(app) as client:
            response = client.get("/contest/search-trends?limit=1")
            self.assertEqual(client.get("/contest/search-trends?limit=21").status_code, 422)
        self.assertEqual(response.json(), {"keywords": [{"keyword": "AI"}]})
        db.rpc.assert_called_once_with("contest_search_trends", {"result_limit": 1})

    @patch("app.services.search_trends.get_trends_writer")
    def test_records_only_allowed_keyword(self, writer):
        record_search("개인적인 검색")
        writer.assert_not_called()
        record_search(" ai ")
        writer.return_value.rpc.assert_called_once_with(
            "record_contest_search", {"search_keyword": "AI"}
        )

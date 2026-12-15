from types import SimpleNamespace
from unittest import TestCase
from unittest.mock import call, patch

import httpx
from fastapi.testclient import TestClient
from postgrest.exceptions import APIError

from app.main import app


class OnboardingOptionsTests(TestCase):
    def setUp(self):
        self.client = self.enterContext(TestClient(app))
        self.supabase = self.enterContext(patch("app.api.onboarding.supabase"))
        self.query = self.supabase.table.return_value.select.return_value.order.return_value

    def test_public_options_match_contract(self):
        jobs = [{"id": 1, "name": "프론트엔드"}]
        challenge_types = [{"id": 2, "name": "교내 공모전"}]
        self.query.execute.side_effect = [
            SimpleNamespace(data=jobs),
            SimpleNamespace(data=challenge_types),
        ]

        response = self.client.get("/onboarding/options")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {
            "jobs": jobs,
            "experience_levels": ["입문", "초급", "중급", "상급"],
            "challenge_activity_types": challenge_types,
        })
        self.assertEqual(self.supabase.table.call_args_list, [
            call("jobs"), call("challenge_activity_types")
        ])
        self.assertEqual(self.supabase.table.return_value.select.call_args_list, [
            call("id,name"), call("id,name")
        ])

    def test_permission_or_connection_failure_returns_503(self):
        for error in (
            APIError({"code": "42501", "message": "permission denied"}),
            httpx.ConnectError("connection failed"),
            httpx.ReadTimeout("slow query"),
        ):
            with self.subTest(error=type(error).__name__):
                self.query.execute.side_effect = error

                response = self.client.get("/onboarding/options")

                self.assertEqual(response.status_code, 503)
                self.assertEqual(
                    response.json(), {"detail": "온보딩 선택지를 불러오지 못했습니다."}
                )

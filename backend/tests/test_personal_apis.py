import json
from unittest import TestCase
from uuid import UUID

import httpx
from fastapi.testclient import TestClient
from postgrest import SyncPostgrestClient

from app.api.insights import activity_snapshot
from app.core.database import UserDatabase, get_user_database
from app.main import app


class PersonalApiTests(TestCase):
    def setUp(self):
        self.requests = []
        self.responses = iter(())
        self.user_id = "00000000-0000-0000-0000-000000000001"

        def handle(request):
            self.requests.append(request)
            return next(self.responses)

        http = self.enterContext(httpx.Client(transport=httpx.MockTransport(handle)))
        db = self.enterContext(SyncPostgrestClient("https://example.test/rest/v1", http_client=http))
        app.dependency_overrides[get_user_database] = lambda: UserDatabase(db, self.user_id)
        self.addCleanup(app.dependency_overrides.pop, get_user_database)
        self.client = self.enterContext(TestClient(app))

    def test_every_confirmed_route_is_in_swagger(self):
        paths = self.client.get("/openapi.json").json()["paths"]
        self.assertEqual(sum(len(methods) for methods in paths.values()), 28)
        self.assertTrue(all(
            op.get("summary") and op.get("description")
            for methods in paths.values() for op in methods.values()
        ))

    def test_other_users_notification_is_hidden(self):
        self.responses = iter([httpx.Response(200, json=[])])
        notification = UUID(int=43)
        response = self.client.patch(f"/notifications/{notification}", json={"is_read": True})
        self.assertEqual(response.status_code, 404)
        self.assertEqual(self.requests[0].url.params["user_id"], f"eq.{self.user_id}")

    def test_recommendations_route_matches_before_contest_uuid(self):
        self.responses = iter([httpx.Response(200, json=[])] * 3)
        response = self.client.get("/contest/recommendations")
        self.assertEqual(response.json(), {"count": 0, "total": 0, "contests": []})
        self.assertEqual(self.requests[-1].url.params["review_status"], "eq.approved")

    def test_profile_put_deduplicates_ids_in_single_rpc(self):
        self.responses = iter([httpx.Response(200, json={
            "profile": {"name": "학생"}, "challenge_activity_type_ids": [1, 3],
        })])
        response = self.client.put("/profiles/me", json={
            "name": "학생", "challenge_activity_type_ids": [3, 1, 3],
        })
        self.assertEqual(response.status_code, 200)
        request, = self.requests
        self.assertTrue(request.url.path.endswith("/rpc/save_my_profile"))
        self.assertEqual(json.loads(request.content)["activity_type_ids"], [1, 3])

    def test_hoped_job_tag_boosts_contest_recommendations(self):
        self.responses = iter([
            httpx.Response(200, json=[{"jobs": {"name": "백엔드"}}]),
            httpx.Response(200, json=[{"challenge_activity_types": {"name": "해커톤"}}]),
            httpx.Response(200, json=[
                {"id": "earlier", "title": "청소년 해커톤", "category": "기타",
                 "job_tags": ["프론트엔드"]},
                {"id": "matching", "title": "REST API 개발 공모전", "category": "기타",
                 "job_tags": ["백엔드"]},
            ]),
            *[httpx.Response(200, json=[]) for _ in range(3)],
        ])
        response = self.client.get("/contest/recommendations")
        self.assertEqual(response.status_code, 200)
        self.assertEqual([row["id"] for row in response.json()["contests"]],
                         ["matching", "earlier"])

    def test_recommendation_uses_current_analysis_and_owned_history(self):
        profile = {"job_id": 2, "experience_level": "입문"}
        activity = {"id": "a", "category": "프로젝트", "updated_at": None, "is_awarded": False}
        cards = [
            {"id": "earlier", "title": "공모전", "category": "기타"},
            {"id": "practice", "title": "프로젝트 실습", "category": "교육",
             "description": "입문자를 위한 REST API와 테스트 코드 실습", "job_tags": []},
        ]
        self.responses = iter([
            httpx.Response(200, json=[{**profile, "jobs": {"name": "백엔드"}}]),
            httpx.Response(200, json=[]),
            httpx.Response(200, json=cards),
            httpx.Response(200, json=[activity]),
            httpx.Response(200, json=[{"weaknesses": ["테스트 코드 작성 경험 보완"],
                                      "activity_snapshot_hash": activity_snapshot(profile, [activity])}]),
            httpx.Response(200, json=[{"contest": {"category": "교육", "job_tags": []}}]),
        ])
        response = self.client.get("/contest/recommendations?limit=1")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["total"], 2)
        self.assertEqual(response.json()["contests"], [
            {key: cards[1][key] for key in ("id", "title", "category")},
        ])
        for request in self.requests[3:]:
            self.assertEqual(request.url.params["user_id"], f"eq.{self.user_id}")

    def test_only_current_analysis_breaks_otherwise_equal_contest_order(self):
        profile = {"job_id": 2, "experience_level": "초급"}
        for analysis_hash, expected in ((activity_snapshot(profile, []), "api"), ("old", "earlier")):
            with self.subTest(expected=expected):
                self.responses = iter([
                    httpx.Response(200, json=[{**profile, "jobs": {"name": "백엔드"}}]),
                    httpx.Response(200, json=[]),
                    httpx.Response(200, json=[
                        {"id": "earlier", "title": "경진대회", "category": "기타"},
                        {"id": "api", "title": "REST API 예제 공모전", "category": "기타"},
                    ]),
                    httpx.Response(200, json=[]),
                    httpx.Response(200, json=[{"weaknesses": ["REST API 실습"],
                                              "activity_snapshot_hash": analysis_hash}]),
                    httpx.Response(200, json=[]),
                ])
                response = self.client.get("/contest/recommendations?limit=1")
                self.assertEqual(response.json()["contests"][0]["id"], expected)

    def test_activity_endpoints_share_figma_category_values(self):
        schema = self.client.get("/openapi.json").json()
        expected = ["프로젝트", "수상", "자격증", "대외활동"]
        models = schema["components"]["schemas"]
        self.assertEqual(models["ActivityCreate"]["properties"]["category"]["enum"], expected)
        self.assertEqual(models["ActivityPatch"]["properties"]["category"]["anyOf"][0]["enum"], expected)
        category = next(p for p in schema["paths"]["/activities/me"]["get"]["parameters"]
                        if p["name"] == "category")
        self.assertEqual(category["schema"]["anyOf"][0]["enum"], expected)

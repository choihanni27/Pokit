import json
from unittest import TestCase
from unittest.mock import patch

import httpx
from fastapi import HTTPException

from app.api.insights import feedback


class AnalysisProviderTests(TestCase):
    def setUp(self):
        self.enterContext(patch.dict(
            "os.environ", OPENAI_API_KEY=" test-key ", OPENAI_MODEL=" test-model ",
        ))
        self.post = self.enterContext(patch("app.api.insights.httpx.post"))
        self.request = httpx.Request("POST", "https://api.openai.com/v1/chat/completions")

    def test_analysis_returns_validated_feedback(self):
        model_output = {"strengths": ["강점"], "weaknesses": [], "feedback": "계속 기록하세요."}
        self.post.return_value = httpx.Response(
            200, request=self.request,
            json={"choices": [{"message": {"content": json.dumps(model_output)}}]},
        )

        result = feedback("개발자", "입문", [{"category": "프로젝트", "is_awarded": False}])

        self.assertEqual(result.model_dump(), model_output)
        self.assertEqual(self.post.call_args.kwargs["headers"]["Authorization"], "Bearer test-key")
        self.assertEqual(self.post.call_args.kwargs["json"]["model"], "test-model")

    def test_upstream_http_failure_logs_status_without_response_body(self):
        self.post.return_value = httpx.Response(
            429, request=self.request, json={"error": {"message": "private upstream content"}},
        )

        with self.assertLogs("app.api.insights", level="WARNING") as logs:
            with self.assertRaises(HTTPException) as error:
                feedback("개발자", None, [])

        self.assertEqual(error.exception.status_code, 502)
        self.assertIn("status=429", logs.output[0])
        self.assertNotIn("private upstream content", logs.output[0])

    def test_invalid_success_response_keeps_the_public_error_contract(self):
        self.post.return_value = httpx.Response(
            200, request=self.request, json={"choices": [{"message": {"content": None}}]},
        )

        with self.assertLogs("app.api.insights", level="WARNING") as logs:
            with self.assertRaises(HTTPException) as error:
                feedback("개발자", None, [])

        self.assertEqual(error.exception.status_code, 502)
        self.assertIn("invalid analysis", logs.output[0])

    def test_temporary_limit_retries_once(self):
        self.post.side_effect = [
            httpx.Response(
                429, request=self.request, headers={"Retry-After": "1"},
                json={"error": {"code": "rate_limit_exceeded"}},
            ),
            httpx.Response(200, request=self.request, json={"choices": [{"message": {
                "content": '{"strengths":[],"weaknesses":[],"feedback":"완료"}',
            }}]}),
        ]

        with patch("app.api.insights.sleep") as pause:
            self.assertEqual(feedback("개발자", None, []).feedback, "완료")

        pause.assert_called_once_with(1)
        self.assertEqual(self.post.call_count, 2)

    def test_quota_and_long_retry_after_do_not_retry(self):
        for code, delay in (("insufficient_quota", "1"), ("slow_down", "60")):
            with self.subTest(code=code):
                self.post.reset_mock()
                self.post.return_value = httpx.Response(
                    429, request=self.request, headers={"Retry-After": delay},
                    json={"error": {"code": code, "message": "private upstream content"}},
                )

                with self.assertLogs("app.api.insights", level="WARNING") as logs:
                    with self.assertRaises(HTTPException) as error:
                        feedback("개발자", None, [])

                self.post.assert_called_once()
                self.assertEqual(error.exception.status_code, 502)
                self.assertIn(f"code={code}", logs.output[0])
                self.assertNotIn("private upstream content", logs.output[0])

    def test_award_category_counts_as_award_without_double_counting(self):
        self.post.return_value = httpx.Response(
            200, request=self.request, json={"choices": [{"message": {
                "content": '{"strengths":[],"weaknesses":[],"feedback":"완료"}',
            }}]},
        )
        feedback("백엔드", "입문", [
            {"category": "수상", "is_awarded": False},
            {"category": "수상", "is_awarded": True},
        ])

        sent = json.loads(self.post.call_args.kwargs["json"]["messages"][1]["content"])
        self.assertEqual(sent["activities"]["수상"], {"count": 2, "awards": 2})

from unittest import TestCase
from unittest.mock import patch

from fastapi.testclient import TestClient
from supabase import AuthRetryableError

from app.main import app


class AuthTimeoutTests(TestCase):
    def test_profile_save_returns_503_when_auth_is_unavailable(self):
        with TestClient(app) as client, patch("app.core.security.supabase") as supabase:
            supabase.auth.get_user.side_effect = AuthRetryableError("upstream timeout", 0)
            response = client.put("/profiles/me", json={
                "name": "테스트", "challenge_activity_type_ids": [],
            }, headers={"Authorization": "Bearer test-token"})

        self.assertEqual(response.status_code, 503)
        self.assertNotIn("test-token", response.text)

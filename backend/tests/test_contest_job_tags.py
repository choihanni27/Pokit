from unittest import TestCase

from crawlers.contest_job_tags import infer_job_tags


class ContestJobTagTests(TestCase):
    def test_generic_contest_does_not_invent_job(self):
        self.assertEqual(infer_job_tags("청소년 IT 해커톤", "참가자 누구나 지원 가능"), [])
        self.assertEqual(infer_job_tags("AI 영상 공모전"), [])

    def test_uses_role_names_from_onboarding(self):
        self.assertEqual(
            infer_job_tags("개발 공모전", "React / FastAPI / Flutter / 데이터 분석"),
            ["프론트엔드", "백엔드", "모바일 앱", "AI & 데이터"],
        )

    def test_does_not_confuse_game_server_with_general_server(self):
        self.assertEqual(infer_job_tags("게임 서버 개발과 Unreal Engine"),
                         ["게임 클라이언트", "게임 서버"])

    def test_matches_remaining_roles(self):
        self.assertEqual(infer_job_tags("풀스택 프로젝트", "Arduino 임베디드"),
                         ["시스템 & 임베디드", "풀스택"])

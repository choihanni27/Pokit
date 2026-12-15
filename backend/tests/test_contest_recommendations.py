from unittest import TestCase

from app.services.contest_recommendations import contest_score


class ContestRecommendationScoreTests(TestCase):
    def score(self, title, *, level=None, history=(), bookmark_categories=()):
        contest = {"title": title, "category": "교육"}
        return contest_score(contest, None, level, (), history, set(), set(), bookmark_categories)

    def test_uses_stated_difficulty(self):
        self.assertGreater(self.score("입문자 프로젝트", level="입문"),
                           self.score("심화 과정 프로젝트", level="입문"))
        self.assertGreater(self.score("심화 과정 프로젝트", level="상급"),
                           self.score("입문자 프로젝트", level="상급"))
        self.assertEqual(self.score("개발 공모전", level="입문"), 0)

    def test_history_and_bookmarks_independently_boost_relevant_contests(self):
        self.assertEqual(self.score("프로젝트 실습", history=("프로젝트",)), 1)
        self.assertEqual(self.score("개발 공모전", bookmark_categories={"교육"}), 1)

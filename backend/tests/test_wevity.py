import unittest
from unittest.mock import Mock

from crawlers.wevity import save_contests


class SaveContestsTest(unittest.TestCase):
    def test_saves_pending_and_ignores_conflicts_by_source_url(self):
        supabase = Mock()
        table = supabase.table.return_value
        table.upsert.return_value.execute.return_value.data = [{"id": "new-id"}]
        contest = {
            "title": " Example ",
            "organizer": None,
            "application_deadline": "2027-01-01",
            "activity_start": None,
            "activity_end": None,
            "source_url": None,
            "wevity_url": "https://www.wevity.com/?c=find&cidx=20&ix=123",
        }

        self.assertEqual(save_contests(supabase, [contest, contest]), 1)
        supabase.table.assert_called_once_with("contest")
        table.upsert.assert_called_once_with(
            [{
                "title": "Example",
                "organizer": None,
                "application_deadline": "2027-01-01",
                "activity_start": None,
                "activity_end": None,
                "source_url": contest["wevity_url"],
                "review_status": "pending",
            }],
            on_conflict="source_url",
            ignore_duplicates=True,
        )

    def test_skips_untitled_contests_without_writing(self):
        supabase = Mock()
        self.assertEqual(save_contests(supabase, [{"title": None}]), 0)
        supabase.table.assert_not_called()

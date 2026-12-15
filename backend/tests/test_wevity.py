import unittest
from unittest.mock import Mock, call, patch

from bs4 import BeautifulSoup

from crawlers.wevity import crawl_wevity, extract_detail_sections, extract_poster, find_field, save_contests


class SaveContestsTest(unittest.TestCase):
    def test_crawl_skips_expired_without_counting_it_toward_limit(self):
        expired = {"title": "마감", "application_deadline": "2026-12-13"}
        today = {"title": "오늘 마감", "application_deadline": "2026-12-14"}
        with (
            patch("crawlers.wevity.datetime") as clock,
            patch("crawlers.wevity.get_contest_links", return_value=["old", "today", "extra"]) as links,
            patch("crawlers.wevity.get_contest_detail", side_effect=[expired, today]) as detail,
            patch("crawlers.wevity.time.sleep"),
            patch("builtins.print"),
        ):
            clock.now.return_value.date.return_value.isoformat.return_value = "2026-12-14"
            self.assertEqual(crawl_wevity(limit=1), [today])
        self.assertEqual(links.call_args.args[1], 3)
        self.assertEqual(detail.call_count, 2)

    def test_extracts_details_without_using_application_period_as_schedule(self):
        soup = BeautifulSoup(
            '<div class="comm-desc"><p>■ 시상 내역</p><p>- 대상 100만원</p>'
            '<p>■ 접수 방법: 공식 홈페이지</p><p>■ 접수 기간</p><p>12월 1~20일</p>'
            '<p>■ 문의처</p><p><a href="mailto:hello@example.test">hello@example.test</a></p></div>',
            "html.parser",
        )
        self.assertEqual(extract_detail_sections(soup), {
            "awards": "- 대상 100만원",
            "contact": "hello@example.test",
            "application_method": "공식 홈페이지",
            "competition_schedule": None,
        })

    def test_reads_organizer_text_after_label_in_same_list_item(self):
        soup = BeautifulSoup(
            '<li><span class="tit">주최/주관</span> 한국벤처투자 / 한국벤처투자</li>',
            "html.parser",
        )
        self.assertEqual(find_field(soup, ["주최/주관"]), "한국벤처투자 / 한국벤처투자")

    def test_extracts_wevity_poster_when_alt_only_contains_title(self):
        soup = BeautifulSoup(
            '<div class="img"><div class="thumb">'
            '<img src="/upload/contest/123.jpg" alt="공모전 이름">'
            '</div></div><img src="/upload/contest/description.jpg">',
            "html.parser",
        )
        self.assertEqual(
            extract_poster(soup, "https://www.wevity.com/?ix=123"),
            "https://www.wevity.com/upload/contest/123.jpg",
        )

    def test_saves_pending_and_ignores_conflicts_by_source_url(self):
        supabase = Mock()
        table = supabase.table.return_value
        contest = {
            "title": " Example ",
            "organizer": None,
            "application_deadline": "2027-01-01",
            "activity_start": None,
            "activity_end": None,
            "source_url": None,
            "poster_url": "https://www.wevity.com/poster/example.jpg",
            "wevity_url": "https://www.wevity.com/?c=find&cidx=20&ix=123",
        }
        table.upsert.return_value.execute.return_value.data = [
            {"source_url": contest["wevity_url"]}
        ]

        self.assertEqual(save_contests(supabase, [contest, contest]), 1)
        supabase.table.assert_called_once_with("contest")
        table.upsert.assert_called_once_with(
            [{
                "title": "Example",
                "organizer": None,
                "application_start": None,
                "application_deadline": "2027-01-01",
                "activity_start": None,
                "activity_end": None,
                "source_url": contest["wevity_url"],
                "poster_url": contest["poster_url"],
                "review_status": "pending",
                "job_tags": [],
                "awards": None,
                "contact": None,
                "application_method": None,
                "competition_schedule": None,
            }],
            on_conflict="source_url",
            ignore_duplicates=True,
        )
        table.update.assert_not_called()

        table.upsert.return_value.execute.return_value.data = []
        contest["organizer"] = "예시 기관"
        self.assertEqual(save_contests(supabase, [contest]), 0)
        self.assertEqual(table.update.call_args_list, [
            call({"organizer": contest["organizer"]}),
            call({"poster_url": contest["poster_url"]}),
        ])
        update = table.update.return_value.eq
        self.assertEqual(update.call_args_list, [call("source_url", contest["wevity_url"])] * 2)
        self.assertEqual(update.return_value.is_.call_args_list, [
            call("organizer", "null"), call("poster_url", "null"),
        ])

    def test_skips_untitled_contests_without_writing(self):
        supabase = Mock()
        self.assertEqual(save_contests(supabase, [{"title": None}]), 0)
        supabase.table.assert_not_called()

CREATE TABLE public.contest_search_daily (
    search_date date NOT NULL,
    keyword text NOT NULL CHECK (keyword IN (
        'AI', '개발', '게임', '기획', '디자인', '소프트웨어', '아이디어', '앱', '웹', '코딩', '해커톤'
    )),
    search_count bigint NOT NULL CHECK (search_count > 0),
    PRIMARY KEY (search_date, keyword)
);

ALTER TABLE public.contest_search_daily ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.contest_search_daily FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.contest_search_daily TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.contest_search_daily TO service_role;

CREATE POLICY "Read aggregate contest searches" ON public.contest_search_daily
    FOR SELECT TO anon, authenticated
    USING (search_date BETWEEN (now() AT TIME ZONE 'Asia/Seoul')::date - 6
                           AND (now() AT TIME ZONE 'Asia/Seoul')::date);

CREATE FUNCTION public.record_contest_search(search_keyword text)
RETURNS void
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $$
    INSERT INTO public.contest_search_daily (search_date, keyword, search_count)
    VALUES ((now() AT TIME ZONE 'Asia/Seoul')::date, search_keyword, 1)
    ON CONFLICT (search_date, keyword) DO UPDATE
    SET search_count = public.contest_search_daily.search_count + 1;
$$;

REVOKE EXECUTE ON FUNCTION public.record_contest_search(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.record_contest_search(text) TO service_role;

CREATE FUNCTION public.contest_search_trends(result_limit integer DEFAULT 10)
RETURNS TABLE (keyword text)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
    SELECT daily.keyword
    FROM public.contest_search_daily AS daily
    WHERE daily.search_date BETWEEN (now() AT TIME ZONE 'Asia/Seoul')::date - 6
                               AND (now() AT TIME ZONE 'Asia/Seoul')::date
    GROUP BY daily.keyword
    ORDER BY sum(daily.search_count) DESC, daily.keyword ASC
    LIMIT greatest(1, least(20, coalesce(result_limit, 10)));
$$;

REVOKE EXECUTE ON FUNCTION public.contest_search_trends(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.contest_search_trends(integer) TO anon, authenticated;
NOTIFY pgrst, 'reload schema';

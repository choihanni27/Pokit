CREATE FUNCTION public.recruitment_status(public.contest)
RETURNS text
LANGUAGE sql
STABLE
SECURITY INVOKER
AS $$
    SELECT CASE
        WHEN $1.application_deadline < seoul.today THEN 'closed'
        WHEN $1.application_start > seoul.today THEN 'upcoming'
        WHEN $1.application_deadline IS NULL THEN 'unknown'
        WHEN $1.application_deadline = seoul.today THEN 'closes_today'
        WHEN $1.application_deadline <= seoul.today + 3 THEN 'closing_soon'
        ELSE 'open'
    END
    FROM (SELECT (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Seoul')::date AS today) AS seoul;
$$;

COMMENT ON FUNCTION public.recruitment_status(public.contest) IS
    '공고의 접수 시작일과 마감일을 한국 시간으로 비교하는 조회용 상태';

NOTIFY pgrst, 'reload schema';

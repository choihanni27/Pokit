-- 공고 테이블
CREATE TABLE public.contest (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    title TEXT NOT NULL
        CHECK (length(trim(title)) > 0),

    organizer TEXT,
    description TEXT,

    category TEXT NOT NULL DEFAULT '기타',

    target_audience TEXT,

    -- true: 참가 가능, false: 불가능
    -- null: 추가 검토 필요
    high_school_eligible BOOLEAN,

    application_start DATE,
    application_deadline DATE,
    activity_start DATE,
    activity_end DATE,

    source_url TEXT NOT NULL UNIQUE,

    -- 매칭 및 AI 추천용
    job_tags TEXT[] NOT NULL DEFAULT '{}',
    skill_tags TEXT[] NOT NULL DEFAULT '{}',

    review_status TEXT NOT NULL DEFAULT 'pending'
        CHECK (review_status IN (
            'pending', 'approved', 'rejected'
        )),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_application_dates
    CHECK (
        application_start IS NULL
        OR application_deadline IS NULL
        OR application_deadline >= application_start
    )
);

ALTER TABLE public.contest ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.contest FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.contest TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.contest TO service_role;

CREATE POLICY "Public can read approved contests"
ON public.contest
FOR SELECT
TO anon, authenticated
USING (review_status = 'approved');

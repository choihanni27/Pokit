-- 분석 결과 테이블
CREATE TABLE public.analysis_results (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    user_id UUID NOT NULL
        REFERENCES auth.users(id) ON DELETE CASCADE,

    job_id SMALLINT NOT NULL
        REFERENCES public.jobs(id),

    -- AI 분석 당시 활동 개수
    activity_count INTEGER NOT NULL
        CHECK (activity_count >= 0),

    -- 분석 기준 시각
    analyzed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- 분석 결과
    strengths JSONB NOT NULL DEFAULT '[]'::jsonb,
    weaknesses JSONB NOT NULL DEFAULT '[]'::jsonb,
    feedback TEXT NOT NULL,

    -- 분석한 활동 데이터의 버전/해시
    activity_snapshot_hash TEXT NOT NULL
);

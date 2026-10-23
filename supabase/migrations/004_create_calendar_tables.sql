-- 일정 테이블
CREATE TABLE public.calendar_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    user_id UUID NOT NULL
        REFERENCES auth.users(id) ON DELETE CASCADE,

    -- 공고에서 추가한 일정일 경우 연결
    opportunity_id UUID
        REFERENCES public.opportunities(id)
        ON DELETE SET NULL,

    title TEXT NOT NULL
        CHECK (length(trim(title)) > 0),

    start_date DATE NOT NULL,
    end_date DATE NOT NULL,

    memo TEXT,

    -- 기기 캘린더와 연동했을 때 사용
    device_event_id TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_calendar_dates
    CHECK (end_date >= start_date)
);

-- 한 사용자가 같은 공고를 일정에 중복 추가하지 못하도록 설정
CREATE UNIQUE INDEX unique_user_opportunity_event
ON public.calendar_events(user_id, opportunity_id)
WHERE opportunity_id IS NOT NULL;

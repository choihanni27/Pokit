-- 알림 테이블
CREATE TABLE public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    user_id UUID NOT NULL
        REFERENCES auth.users(id) ON DELETE CASCADE,

    opportunity_id UUID
        REFERENCES public.opportunities(id)
        ON DELETE SET NULL,

    title TEXT NOT NULL,
    message TEXT NOT NULL,

    notification_type TEXT NOT NULL
        CHECK (notification_type IN (
            'deadline',
            'start',
            'recommendation',
            'system'
        )),

    is_read BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- 같은 이벤트에 대한 중복 알림 방지
ALTER TABLE public.notifications
ADD COLUMN IF NOT EXISTS event_key TEXT;

-- 사용자별 이벤트 키는 중복 저장 불가
CREATE UNIQUE INDEX IF NOT EXISTS
unique_notification_event
ON public.notifications (user_id, event_key)
WHERE event_key IS NOT NULL;

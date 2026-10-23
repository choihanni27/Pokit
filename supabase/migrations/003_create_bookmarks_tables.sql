-- 북마크 테이블
CREATE TABLE public.bookmarks (
    user_id UUID NOT NULL
        REFERENCES auth.users(id) ON DELETE CASCADE,

    opportunity_id UUID NOT NULL
        REFERENCES public.opportunities(id)
        ON DELETE CASCADE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    PRIMARY KEY (user_id, opportunity_id)
);

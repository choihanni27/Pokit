-- 활동 테이블
CREATE TABLE public.activities (
    -- 활동 고유 ID
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    -- 활동을 등록한 사용자
    user_id UUID NOT NULL
        REFERENCES auth.users(id) ON DELETE CASCADE,

    -- 활동 기본 정보
    category TEXT NOT NULL
        CHECK (category IN (
            '프로젝트', '공모전', '대외활동',
            '해커톤', '자격증', '기타'
        )),

    title TEXT NOT NULL
        CHECK (length(trim(title)) > 0),

    description TEXT NOT NULL DEFAULT '',

    start_date DATE,
    end_date DATE,

    -- 프로젝트
    role TEXT,
    tech_stack TEXT,
    link TEXT,

    -- 공모전 / 해커톤
    organizer TEXT,
    result TEXT,

    -- 자격증
    issuer TEXT,
    acquired_date DATE,

    -- 수상 정보
    is_awarded BOOLEAN NOT NULL DEFAULT FALSE,
    award_name TEXT,

    -- 생성 및 수정 시각
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- 날짜 검증
    CONSTRAINT valid_activity_dates
    CHECK (
        start_date IS NULL
        OR end_date IS NULL
        OR end_date >= start_date
    ),

    -- 수상 표시를 했으면 수상명 필수
    CONSTRAINT valid_award
    CHECK (
        is_awarded = FALSE
        OR (
            category <> '자격증'
            AND award_name IS NOT NULL
            AND length(trim(award_name)) > 0
        )
    ),

    -- 자격증은 수상 표시 불가능
    CONSTRAINT no_certificate_award
    CHECK (
        category <> '자격증'
        OR is_awarded = FALSE
    )
);

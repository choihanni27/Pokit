
CREATE TABLE public.challenge_activity_types (
    id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name TEXT NOT NULL UNIQUE
);

INSERT INTO public.challenge_activity_types (name)
VALUES
    ('해커톤'),
    ('교내 공모전'),
    ('교외 공모전'),
    ('대외활동 및 프로젝트'),
    ('자격증'),
    ('기타');

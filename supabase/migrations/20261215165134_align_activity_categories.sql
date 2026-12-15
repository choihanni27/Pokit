BEGIN;

ALTER TABLE public.activities DROP CONSTRAINT activities_category_check;

UPDATE public.activities
SET category = CASE WHEN is_awarded THEN '수상' ELSE '대외활동' END
WHERE category IN ('공모전', '해커톤', '기타');

ALTER TABLE public.activities
    ADD CONSTRAINT activities_category_check
    CHECK (category IN ('프로젝트', '수상', '자격증', '대외활동'));

COMMIT;

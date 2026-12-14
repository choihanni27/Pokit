ALTER TABLE public.profiles
    ADD COLUMN IF NOT EXISTS school_code text,
    ADD COLUMN IF NOT EXISTS education_office_code text,
    ADD COLUMN IF NOT EXISTS experience_level text;

DO $$
DECLARE
    name text;
BEGIN
    FOREACH name IN ARRAY ARRAY['bookmarks', 'calendar_events', 'notifications']
    LOOP
        IF EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_schema = 'public' AND table_name = name
            AND column_name = 'opportunity_id'
        ) AND NOT EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_schema = 'public' AND table_name = name
            AND column_name = 'contest_id'
        ) THEN
            EXECUTE format('ALTER TABLE public.%I RENAME COLUMN opportunity_id TO contest_id', name);
        END IF;
    END LOOP;
END $$;

CREATE TABLE IF NOT EXISTS public.user_challenge_preferences (
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    activity_type_id smallint NOT NULL REFERENCES public.challenge_activity_types(id),
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, activity_type_id)
);

ALTER TABLE public.challenge_activity_types ENABLE ROW LEVEL SECURITY;
GRANT SELECT (id, name) ON public.challenge_activity_types TO anon, authenticated;
DROP POLICY IF EXISTS "Onboarding can read challenge activity types" ON public.challenge_activity_types;
CREATE POLICY "Onboarding can read challenge activity types" ON public.challenge_activity_types
    FOR SELECT TO anon, authenticated USING (true);

DO $$
DECLARE
    name text;
BEGIN
    FOREACH name IN ARRAY ARRAY[
        'activities', 'bookmarks', 'calendar_events', 'notifications',
        'analysis_results', 'user_challenge_preferences'
    ] LOOP
        EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', name);
        EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC, anon', name);
        EXECUTE format(
            'CREATE POLICY pokit_owner_guard ON public.%I AS RESTRICTIVE FOR ALL TO PUBLIC USING ((SELECT auth.uid()) = user_id) WITH CHECK ((SELECT auth.uid()) = user_id)', name
        );
        EXECUTE format(
            'CREATE POLICY pokit_owner_access ON public.%I FOR ALL TO authenticated USING ((SELECT auth.uid()) = user_id) WITH CHECK ((SELECT auth.uid()) = user_id)', name
        );
    END LOOP;
END $$;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.activities, public.calendar_events TO authenticated;
GRANT SELECT, INSERT, DELETE ON public.bookmarks, public.user_challenge_preferences TO authenticated;
GRANT SELECT, INSERT ON public.analysis_results TO authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.notifications FROM authenticated;
GRANT SELECT, UPDATE (is_read) ON public.notifications TO authenticated;

CREATE OR REPLACE FUNCTION public.save_my_profile(profile_input jsonb, activity_type_ids smallint[])
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
    actor uuid := auth.uid();
    saved public.profiles%ROWTYPE;
BEGIN
    IF actor IS NULL THEN
        RAISE EXCEPTION USING ERRCODE = '42501', MESSAGE = 'Authentication required';
    END IF;
    IF coalesce(length(btrim(profile_input->>'name')), 0) NOT BETWEEN 1 AND 100
       OR coalesce(jsonb_typeof(profile_input), '') <> 'object'
       OR cardinality(activity_type_ids) > 100
       OR (profile_input->>'experience_level') NOT IN ('입문', '초급', '중급', '상급') THEN
        RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'Invalid profile data';
    END IF;

    -- The upsert locks this profile until its preference replacement commits.
    INSERT INTO public.profiles (
        id, name, school_name, school_code, education_office_code,
        grade, class_number, student_number, job_id, experience_level
    )
    VALUES (
        actor, btrim(profile_input->>'name'), profile_input->>'school_name',
        profile_input->>'school_code', profile_input->>'education_office_code',
        (profile_input->>'grade')::smallint, (profile_input->>'class_number')::smallint,
        (profile_input->>'student_number')::smallint, (profile_input->>'job_id')::smallint,
        profile_input->>'experience_level'
    )
    ON CONFLICT (id) DO UPDATE SET
        name = EXCLUDED.name, school_name = EXCLUDED.school_name,
        school_code = EXCLUDED.school_code, education_office_code = EXCLUDED.education_office_code,
        grade = EXCLUDED.grade, class_number = EXCLUDED.class_number,
        student_number = EXCLUDED.student_number, job_id = EXCLUDED.job_id,
        experience_level = EXCLUDED.experience_level
    RETURNING * INTO saved;

    DELETE FROM public.user_challenge_preferences WHERE user_id = actor;
    INSERT INTO public.user_challenge_preferences (user_id, activity_type_id)
        SELECT DISTINCT actor, type_id FROM unnest(activity_type_ids) AS types(type_id);

    RETURN jsonb_build_object(
        'profile', to_jsonb(saved) - 'gender',
        'challenge_activity_type_ids', coalesce((
            SELECT jsonb_agg(activity_type_id ORDER BY activity_type_id)
            FROM public.user_challenge_preferences WHERE user_id = actor
        ), '[]'::jsonb)
    );
END;
$$;

REVOKE EXECUTE ON FUNCTION public.save_my_profile(jsonb, smallint[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.save_my_profile(jsonb, smallint[]) TO authenticated;

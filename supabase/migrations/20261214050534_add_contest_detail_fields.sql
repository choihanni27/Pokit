ALTER TABLE public.contest
    ADD COLUMN IF NOT EXISTS awards text,
    ADD COLUMN IF NOT EXISTS contact text,
    ADD COLUMN IF NOT EXISTS application_method text,
    ADD COLUMN IF NOT EXISTS competition_schedule text;

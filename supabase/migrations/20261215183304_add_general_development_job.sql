INSERT INTO public.jobs (name)
VALUES ('개발')
ON CONFLICT (name) DO NOTHING;

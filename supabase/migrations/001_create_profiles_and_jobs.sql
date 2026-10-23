
-- 1. 희망 직무 테이블
create table public.jobs (
    id smallint generated always as identity primary key,
    name text not null unique --희망 직무 종류
);

-- 희망 직무 7개 등록
insert into public.jobs (name)
values
    ('프론트엔드'),
    ('백엔드'),
    ('모바일 앱'),
    ('AI & 데이터'),
    ('게임 클라이언트'),
    ('게임 서버'),
    ('시스템 & 임베디드'),
    ('풀스택');


-- 2. 사용자 프로필 테이블
create table public.profiles (
    id uuid primary key
        references auth.users(id) on delete cascade,

    name text not null,
    school_name text,

    grade smallint
        check (grade between 1 and 3),

    class_number smallint
        check (class_number > 0),

    student_number smallint
        check (student_number > 0),

    gender text,

    job_id smallint
        references public.jobs(id),

    created_at timestamptz not null default now()
);


-- 3. RLS 활성화
-- 행마다 접근 권한
alter table public.jobs enable row level security;
alter table public.profiles enable row level security;


-- 4. 테이블 접근 권한
revoke all on public.jobs from anon, authenticated;
grant select on public.jobs to anon, authenticated;

revoke all on public.profiles from anon, authenticated;
grant select, insert, update
on public.profiles to authenticated;


-- 5. 누구나 희망 직무 목록 조회 가능
create policy "Anyone can view jobs"
on public.jobs
for select
to anon, authenticated
using (true);


-- 6. 로그인한 사용자는 자신의 프로필만 조회
create policy "Users can view own profile"
on public.profiles
for select
to authenticated
using ((select auth.uid()) = id);


-- 7. 자신의 프로필만 생성
create policy "Users can create own profile"
on public.profiles
for insert
to authenticated
with check ((select auth.uid()) = id);


-- 8. 자신의 프로필만 수정
create policy "Users can update own profile"
on public.profiles
for update
to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

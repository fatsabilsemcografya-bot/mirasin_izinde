-- Mirasın İzinde — Test Grubu Odaları için Supabase (PostgreSQL) şeması
-- Bu dosyayı Supabase Dashboard → SQL Editor içinde çalıştırın.

create extension if not exists pgcrypto;

-- 1) Öğretmen test odaları
create table if not exists public.test_rooms (
    id uuid primary key default gen_random_uuid(),
    room_code text not null unique check (char_length(room_code) between 4 and 12),
    teacher_name text not null default '',
    scope_type text not null default 'genel' check (scope_type in ('genel', 'kita', 'ulke')),
    scope_value text not null default '',
    grade integer not null default 0 check (grade in (0, 5, 6, 7, 8)),
    question_count integer not null default 10 check (question_count between 1 and 50),
    test_mode text not null default 'uygulama' check (test_mode in ('on_test', 'son_test', 'uygulama')),
    seed_text text not null default '',
    status text not null default 'waiting' check (status in ('waiting', 'active', 'closed')),
    created_at timestamptz not null default now()
);

create index if not exists idx_test_rooms_code on public.test_rooms (room_code);
create index if not exists idx_test_rooms_status on public.test_rooms (status);

-- 2) Odaya bağlanan anonim öğrenciler (isim tutulmaz, sadece katılımcı kodu)
create table if not exists public.room_participants (
    id uuid primary key default gen_random_uuid(),
    room_code text not null references public.test_rooms(room_code) on delete cascade,
    participant_code text not null check (char_length(participant_code) between 1 and 24),
    grade integer not null default 5 check (grade in (5, 6, 7, 8)),
    joined_at timestamptz not null default now(),
    unique (room_code, participant_code)
);

create index if not exists idx_room_participants_room on public.room_participants (room_code);

-- 3) Öğrencilerin verdiği soru bazlı cevaplar
create table if not exists public.room_responses (
    id uuid primary key default gen_random_uuid(),
    room_code text not null references public.test_rooms(room_code) on delete cascade,
    participant_code text not null,
    question_id text not null,
    kazanim_kodu text not null default '',
    chosen_answer text not null default '',
    correct_answer text not null default '',
    is_correct boolean not null default false,
    duration_ms integer not null default 0,
    answered_at timestamptz not null default now()
);

create index if not exists idx_room_responses_room on public.room_responses (room_code);
create index if not exists idx_room_responses_participant on public.room_responses (room_code, participant_code);
create index if not exists idx_room_responses_kazanim on public.room_responses (kazanim_kodu);

-- 4) Özet görünüm: oda + öğrenci başına doğru/toplam sayısı
create or replace view public.room_participant_summary
with (security_invoker = true) as
select
    p.room_code,
    p.participant_code,
    p.grade,
    p.joined_at,
    count(r.id) as total_answers,
    count(r.id) filter (where r.is_correct) as correct_answers
from public.room_participants p
left join public.room_responses r
    on r.room_code = p.room_code and r.participant_code = p.participant_code
group by p.room_code, p.participant_code, p.grade, p.joined_at;

-- 5) Row Level Security (RLS)
-- Not: Uygulama anonim katılımcı kodlarıyla sınıf içi hızlı test için tasarlanmıştır.
-- Üretim ortamında öğretmen yazma/okuma işlemlerini Supabase Auth ile sınırlamanız önerilir.
alter table public.test_rooms enable row level security;
alter table public.room_participants enable row level security;
alter table public.room_responses enable row level security;

drop policy if exists "test_rooms_read" on public.test_rooms;
create policy "test_rooms_read" on public.test_rooms
    for select using (true);

drop policy if exists "test_rooms_insert" on public.test_rooms;
create policy "test_rooms_insert" on public.test_rooms
    for insert with check (true);

drop policy if exists "test_rooms_update" on public.test_rooms;
create policy "test_rooms_update" on public.test_rooms
    for update using (true) with check (true);

drop policy if exists "room_participants_read" on public.room_participants;
create policy "room_participants_read" on public.room_participants
    for select using (true);

drop policy if exists "room_participants_insert" on public.room_participants;
create policy "room_participants_insert" on public.room_participants
    for insert with check (true);

drop policy if exists "room_responses_read" on public.room_responses;
create policy "room_responses_read" on public.room_responses
    for select using (true);

drop policy if exists "room_responses_insert" on public.room_responses;
create policy "room_responses_insert" on public.room_responses
    for insert with check (true);

-- 6) Data API erişim izinleri (anon / authenticated)
grant select, insert, update on public.test_rooms to anon, authenticated;
grant select, insert on public.room_participants to anon, authenticated;
grant select, insert on public.room_responses to anon, authenticated;
grant select on public.room_participant_summary to anon, authenticated;


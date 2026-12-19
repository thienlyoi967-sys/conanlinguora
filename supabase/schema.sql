-- LINGUORA TRANSLATE: chạy toàn bộ file này trong Supabase → SQL Editor → New query → Run.
-- Chạy lại nhiều lần vẫn an toàn.

-- 1) Hồ sơ người dùng (email nằm trong Supabase Auth, không lưu lại ở đây)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null default '' check (char_length(name) <= 40),
  bio text not null default 'Học ngôn ngữ – Khám phá thế giới!' check (char_length(bio) <= 120),
  avatar text not null default '' check (octet_length(avatar) <= 80000),
  settings jsonb not null default '{"ui":"vi","theme":"dark","voice":"female","rate":1,"notif":{"daily":true,"tips":true}}'::jsonb
    check (octet_length(settings::text) <= 1000),
  score int not null default 0 check (score >= 0 and score < 10000000),
  learned jsonb not null default '[]'::jsonb check (jsonb_typeof(learned) = 'array' and octet_length(learned::text) <= 60000),
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
drop policy if exists profiles_select_own on public.profiles;
drop policy if exists profiles_insert_own on public.profiles;
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_select_own on public.profiles for select to authenticated using (id = auth.uid());
create policy profiles_insert_own on public.profiles for insert to authenticated with check (id = auth.uid());
create policy profiles_update_own on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- Tự tạo hồ sơ khi có người đăng ký (email, Google hoặc Apple)
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name)
  values (new.id, left(coalesce(nullif(new.raw_user_meta_data->>'name', ''), nullif(new.raw_user_meta_data->>'full_name', ''), split_part(coalesce(new.email, ''), '@', 1), ''), 40))
  on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

-- Bổ sung hồ sơ cho những tài khoản đã tồn tại trước khi chạy file này
insert into public.profiles (id, name)
select u.id, left(coalesce(nullif(u.raw_user_meta_data->>'name', ''), split_part(coalesce(u.email, ''), '@', 1), ''), 40)
from auth.users u on conflict (id) do nothing;

-- 2) Lịch sử dịch và tra từ
create table if not exists public.history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  type text not null check (type in ('text', 'image', 'doc', 'voice', 'word')),
  ts bigint not null,
  fav boolean not null default false,
  data jsonb not null check (jsonb_typeof(data) = 'object' and octet_length(data::text) <= 20000)
);
create index if not exists history_user_ts on public.history (user_id, ts desc);
alter table public.history enable row level security;
drop policy if exists history_select_own on public.history;
drop policy if exists history_insert_own on public.history;
drop policy if exists history_update_own on public.history;
drop policy if exists history_delete_own on public.history;
create policy history_select_own on public.history for select to authenticated using (user_id = auth.uid());
create policy history_insert_own on public.history for insert to authenticated with check (user_id = auth.uid());
create policy history_update_own on public.history for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy history_delete_own on public.history for delete to authenticated using (user_id = auth.uid());

-- Chỉ giữ 300 mục mới nhất cho mỗi người
create or replace function public.trim_history() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  delete from public.history where user_id = new.user_id and id in (
    select id from public.history where user_id = new.user_id order by ts desc offset 300);
  return null;
end $$;
drop trigger if exists history_trim on public.history;
create trigger history_trim after insert on public.history for each row execute function public.trim_history();

-- 3) Giới hạn số lần gọi AI (Netlify Function gọi hàm này bằng token của người dùng)
create table if not exists public.ai_calls (
  user_id uuid not null,
  ts timestamptz not null default now()
);
create index if not exists ai_calls_user_ts on public.ai_calls (user_id, ts desc);
alter table public.ai_calls enable row level security;  -- không có policy: chỉ truy cập qua hàm bên dưới

create or replace function public.ai_quota(max_per_min int default 20) returns boolean
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  select count(*) into n from public.ai_calls where user_id = auth.uid() and ts > now() - interval '1 minute';
  if n >= least(greatest(max_per_min, 1), 60) then return false; end if;
  insert into public.ai_calls (user_id) values (auth.uid());
  delete from public.ai_calls where user_id = auth.uid() and ts < now() - interval '1 day';
  return true;
end $$;
revoke all on function public.ai_quota(int) from public, anon;
grant execute on function public.ai_quota(int) to authenticated;

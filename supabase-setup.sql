-- FitTrack Pro: run once in Supabase > SQL Editor.
-- Keeps each user's data private with Row Level Security (RLS).

create table if not exists public.fittrack_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.fittrack_photos (
  user_id uuid not null references auth.users(id) on delete cascade,
  photo_id bigint not null,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, photo_id)
);

-- Table-level permission for logged-in users (RLS below still limits each user to their own rows).
grant select, insert, update, delete on public.fittrack_data   to authenticated;
grant select, insert, update, delete on public.fittrack_photos to authenticated;

alter table public.fittrack_data   enable row level security;
alter table public.fittrack_photos enable row level security;

do $$
declare t text;
begin
  foreach t in array array['fittrack_data','fittrack_photos'] loop
    execute format('drop policy if exists "own_select" on public.%I', t);
    execute format('drop policy if exists "own_insert" on public.%I', t);
    execute format('drop policy if exists "own_update" on public.%I', t);
    execute format('drop policy if exists "own_delete" on public.%I', t);
    execute format('create policy "own_select" on public.%I for select to authenticated using ((select auth.uid()) = user_id)', t);
    execute format('create policy "own_insert" on public.%I for insert to authenticated with check ((select auth.uid()) = user_id)', t);
    execute format('create policy "own_update" on public.%I for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id)', t);
    execute format('create policy "own_delete" on public.%I for delete to authenticated using ((select auth.uid()) = user_id)', t);
  end loop;
end $$;

-- Nothing is granted to the anonymous role, so logged-out visitors cannot read or write anything.

-- Lets a logged-in user delete their own account (used by "حذف حساب" in Settings).
create or replace function public.delete_my_account()
returns void language plpgsql security definer set search_path = public, auth as $$
begin
  delete from auth.users where id = auth.uid();
end $$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

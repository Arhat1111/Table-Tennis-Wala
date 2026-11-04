-- ================================================================
-- TABLE TENNIS WALA — FINAL ORDER BACKEND
-- Run this ONCE in:
-- https://supabase.com/dashboard/project/jfyhasxdlrdntzmqoppf
--
-- This is the ONLY order SQL required by the final website.
-- ================================================================

create table if not exists public.ttw_orders (
  site_id text not null,
  order_id text not null,
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (site_id, order_id)
);

-- API table grants.
revoke all on public.ttw_orders from anon, authenticated;
grant insert on public.ttw_orders to anon;
grant insert, select, update, delete on public.ttw_orders to authenticated;

-- Ensure admin mapping table exists.
create table if not exists public.ttw_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text,
  created_at timestamptz not null default now()
);

-- Register the existing Table Tennis Wala admin account.
insert into public.ttw_admins (user_id, email)
select id, email
from auth.users
where lower(email) = lower('arhat.j.h.1111@gmail.com')
on conflict (user_id)
do update set email = excluded.email;

-- Admin authorization helper.
create or replace function public.ttw_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.ttw_admins
    where user_id = auth.uid()
  );
$$;

revoke all on function public.ttw_is_admin() from public;
grant execute on function public.ttw_is_admin() to authenticated;

-- Use RLS. Public visitors can INSERT only; they cannot read customer orders.
alter table public.ttw_orders enable row level security;

drop policy if exists "ttw public create order" on public.ttw_orders;
drop policy if exists "ttw checkout create order" on public.ttw_orders;
drop policy if exists "ttw checkout insert order" on public.ttw_orders;
drop policy if exists "ttw admin manage orders" on public.ttw_orders;
drop policy if exists "ttw admin read orders" on public.ttw_orders;
drop policy if exists "ttw admin update orders" on public.ttw_orders;
drop policy if exists "ttw admin delete orders" on public.ttw_orders;

create policy "ttw checkout insert order"
on public.ttw_orders
for insert
to anon, authenticated
with check (
  site_id = 'tabletenniswala-live'
  and order_id ~ '^TTW-[0-9]+$'
  and jsonb_typeof(data) = 'object'
  and octet_length(data::text) <= 100000
);

create policy "ttw admin read orders"
on public.ttw_orders
for select
to authenticated
using (
  site_id = 'tabletenniswala-live'
  and public.ttw_is_admin()
);

create policy "ttw admin update orders"
on public.ttw_orders
for update
to authenticated
using (
  site_id = 'tabletenniswala-live'
  and public.ttw_is_admin()
)
with check (
  site_id = 'tabletenniswala-live'
  and public.ttw_is_admin()
);

create policy "ttw admin delete orders"
on public.ttw_orders
for delete
to authenticated
using (
  site_id = 'tabletenniswala-live'
  and public.ttw_is_admin()
);

-- Realtime lets the admin page update when a new order is inserted.
do $$
begin
  alter publication supabase_realtime add table public.ttw_orders;
exception
  when duplicate_object then null;
end $$;

-- ---------------------------
-- VERIFICATION
-- ---------------------------

-- 1. Admin must say ADMIN READY.
select
  u.email,
  u.id as auth_user_id,
  a.user_id as admin_user_id,
  case when u.id = a.user_id then 'ADMIN READY' else 'NOT MAPPED' end as status
from auth.users u
left join public.ttw_admins a
  on a.user_id = u.id
where lower(u.email) = lower('arhat.j.h.1111@gmail.com');

-- 2. You should see the policies created above.
select
  policyname,
  roles,
  cmd
from pg_policies
where schemaname = 'public'
  and tablename = 'ttw_orders'
order by policyname;

-- 3. Existing orders, if any.
select
  order_id,
  created_at,
  data->'customer'->>'fullName' as customer_name,
  data->>'amount' as total
from public.ttw_orders
where site_id = 'tabletenniswala-live'
order by created_at desc;

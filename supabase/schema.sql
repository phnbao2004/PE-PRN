-- Personal Expense Tracker - complete Supabase schema
-- Run this file in the Supabase SQL Editor as the project owner.

create extension if not exists pgcrypto;

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (length(btrim(name)) > 0),
  color text,
  icon text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists categories_user_name_unique
  on public.categories (user_id, lower(btrim(name)));
create index if not exists categories_user_id_idx
  on public.categories (user_id);

create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  category_id uuid references public.categories(id) on delete set null,
  title text not null check (length(btrim(title)) > 0),
  amount numeric(14, 2) not null check (amount > 0),
  expense_date date not null,
  note text,
  receipt_image_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists expenses_user_id_idx on public.expenses (user_id);
create index if not exists expenses_expense_date_idx on public.expenses (expense_date desc);
create index if not exists expenses_category_id_idx on public.expenses (category_id);
create index if not exists expenses_user_date_idx
  on public.expenses (user_id, expense_date desc);

create table if not exists public.monthly_budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  month date not null check (month = date_trunc('month', month)::date),
  amount numeric(14, 2) not null check (amount >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint monthly_budgets_user_month_unique unique (user_id, month)
);

create index if not exists monthly_budgets_user_id_idx
  on public.monthly_budgets (user_id);

-- Prevent a client from assigning another user's category to an expense.
create or replace function public.validate_expense_category_owner()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.category_id is not null and not exists (
    select 1
    from public.categories c
    where c.id = new.category_id and c.user_id = new.user_id
  ) then
    raise exception 'Category must belong to the expense owner'
      using errcode = '23503';
  end if;
  return new;
end;
$$;

drop trigger if exists validate_expense_category_owner_trigger on public.expenses;
create trigger validate_expense_category_owner_trigger
before insert or update of category_id, user_id on public.expenses
for each row execute function public.validate_expense_category_owner();

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists categories_set_updated_at on public.categories;
create trigger categories_set_updated_at
before update on public.categories
for each row execute function public.set_updated_at();

drop trigger if exists expenses_set_updated_at on public.expenses;
create trigger expenses_set_updated_at
before update on public.expenses
for each row execute function public.set_updated_at();

drop trigger if exists monthly_budgets_set_updated_at on public.monthly_budgets;
create trigger monthly_budgets_set_updated_at
before update on public.monthly_budgets
for each row execute function public.set_updated_at();

alter table public.categories enable row level security;
alter table public.expenses enable row level security;
alter table public.monthly_budgets enable row level security;

drop policy if exists "Users can select own categories" on public.categories;
create policy "Users can select own categories"
on public.categories for select to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own categories" on public.categories;
create policy "Users can insert own categories"
on public.categories for insert to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own categories" on public.categories;
create policy "Users can update own categories"
on public.categories for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can delete own categories" on public.categories;
create policy "Users can delete own categories"
on public.categories for delete to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can select own expenses" on public.expenses;
create policy "Users can select own expenses"
on public.expenses for select to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own expenses" on public.expenses;
create policy "Users can insert own expenses"
on public.expenses for insert to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own expenses" on public.expenses;
create policy "Users can update own expenses"
on public.expenses for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can delete own expenses" on public.expenses;
create policy "Users can delete own expenses"
on public.expenses for delete to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can select own budgets" on public.monthly_budgets;
create policy "Users can select own budgets"
on public.monthly_budgets for select to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own budgets" on public.monthly_budgets;
create policy "Users can insert own budgets"
on public.monthly_budgets for insert to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own budgets" on public.monthly_budgets;
create policy "Users can update own budgets"
on public.monthly_budgets for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can delete own budgets" on public.monthly_budgets;
create policy "Users can delete own budgets"
on public.monthly_budgets for delete to authenticated
using ((select auth.uid()) = user_id);

-- Private receipt storage. Existing buckets are forced back to private.
insert into storage.buckets (id, name, public)
values ('receipts', 'receipts', false)
on conflict (id) do update set public = false;

drop policy if exists "Users can view own receipts" on storage.objects;
create policy "Users can view own receipts"
on storage.objects for select to authenticated
using (
  bucket_id = 'receipts'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "Users can upload own receipts" on storage.objects;
create policy "Users can upload own receipts"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'receipts'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "Users can update own receipts" on storage.objects;
create policy "Users can update own receipts"
on storage.objects for update to authenticated
using (
  bucket_id = 'receipts'
  and (storage.foldername(name))[1] = (select auth.uid())::text
)
with check (
  bucket_id = 'receipts'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "Users can delete own receipts" on storage.objects;
create policy "Users can delete own receipts"
on storage.objects for delete to authenticated
using (
  bucket_id = 'receipts'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

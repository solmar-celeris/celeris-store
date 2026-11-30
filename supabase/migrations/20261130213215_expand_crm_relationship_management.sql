alter table public.crm_customers
  add column if not exists lifecycle_stage text not null default 'customer'
    check (lifecycle_stage in ('lead','contacted','proposal','customer','inactive')),
  add column if not exists source text,
  add column if not exists assigned_to uuid references auth.users(id) on delete set null,
  add column if not exists tags text[] not null default '{}',
  add column if not exists last_contact_at timestamptz;

create index if not exists crm_customers_stage_idx on public.crm_customers(lifecycle_stage);
create index if not exists crm_customers_assigned_idx on public.crm_customers(assigned_to);
create index if not exists crm_customers_last_contact_idx on public.crm_customers(last_contact_at desc);

create table if not exists public.crm_interactions (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.crm_customers(id) on delete cascade,
  interaction_type text not null default 'note'
    check (interaction_type in ('note','call','email','whatsapp','meeting','support')),
  subject text not null,
  body text,
  occurred_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
create index if not exists crm_interactions_customer_time_idx
  on public.crm_interactions(customer_id, occurred_at desc);

create table if not exists public.crm_tasks (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.crm_customers(id) on delete cascade,
  title text not null,
  description text,
  due_at timestamptz,
  priority text not null default 'normal' check (priority in ('low','normal','high','urgent')),
  status text not null default 'pending' check (status in ('pending','in_progress','completed','cancelled')),
  assigned_to uuid references auth.users(id) on delete set null,
  created_by uuid references auth.users(id) on delete set null,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists crm_tasks_customer_idx on public.crm_tasks(customer_id);
create index if not exists crm_tasks_due_idx on public.crm_tasks(due_at) where status in ('pending','in_progress');
create index if not exists crm_tasks_assigned_idx on public.crm_tasks(assigned_to);

alter table public.crm_interactions enable row level security;
alter table public.crm_tasks enable row level security;

drop policy if exists crm_interactions_read on public.crm_interactions;
create policy crm_interactions_read on public.crm_interactions
  for select to authenticated
  using (public.has_permission('crm.read') or public.has_permission('crm.manage'));
drop policy if exists crm_interactions_manage on public.crm_interactions;
create policy crm_interactions_manage on public.crm_interactions
  for all to authenticated
  using (public.has_permission('crm.manage'))
  with check (public.has_permission('crm.manage'));

drop policy if exists crm_tasks_read on public.crm_tasks;
create policy crm_tasks_read on public.crm_tasks
  for select to authenticated
  using (public.has_permission('crm.read') or public.has_permission('crm.manage'));
drop policy if exists crm_tasks_manage on public.crm_tasks;
create policy crm_tasks_manage on public.crm_tasks
  for all to authenticated
  using (public.has_permission('crm.manage'))
  with check (public.has_permission('crm.manage'));

grant select, insert, update, delete on public.crm_interactions to authenticated;
grant select, insert, update, delete on public.crm_tasks to authenticated;
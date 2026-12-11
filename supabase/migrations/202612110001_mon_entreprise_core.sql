-- Mon Entreprise : socle métier relationnel v1
-- Les données historiques app_records sont volontairement conservées.
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create table if not exists public.company_profiles (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  legal_name text not null,
  trade_name text,
  legal_form text,
  siret text,
  siren text,
  vat_number text,
  naf_code text,
  share_capital numeric(14,2),
  currency char(3) not null default 'EUR',
  email text,
  phone text,
  website text,
  address_line1 text,
  address_line2 text,
  postal_code text,
  city text,
  region text,
  country_code char(2) not null default 'FR',
  logo_url text,
  fiscal_year_start_month smallint not null default 1 check (fiscal_year_start_month between 1 and 12),
  settings jsonb not null default '{}'::jsonb check (jsonb_typeof(settings)='object'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,siret)
);

create table if not exists public.company_memberships (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'employee' check (role in ('admin','hr','manager','payroll','employee','viewer')),
  status text not null default 'active' check (status in ('invited','active','suspended','ended')),
  invited_by uuid references auth.users(id) on delete set null,
  joined_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,user_id)
);

create table if not exists public.company_sites (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  company_id uuid not null,
  name text not null,
  site_code text,
  address_line1 text,
  address_line2 text,
  postal_code text,
  city text,
  country_code char(2) not null default 'FR',
  phone text,
  email text,
  is_headquarters boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  foreign key (organization_id,company_id) references public.company_profiles(organization_id,id) on delete cascade
);

create table if not exists public.company_departments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  company_id uuid not null,
  parent_id uuid,
  name text not null,
  code text,
  description text,
  manager_employee_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  foreign key (organization_id,company_id) references public.company_profiles(organization_id,id) on delete cascade,
  foreign key (organization_id,parent_id) references public.company_departments(organization_id,id)
);

create table if not exists public.employees (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  company_id uuid not null,
  site_id uuid,
  department_id uuid,
  user_id uuid references auth.users(id) on delete set null,
  employee_number text,
  first_name text not null,
  last_name text not null,
  preferred_name text,
  birth_date date,
  personal_email text,
  work_email text,
  personal_phone text,
  work_phone text,
  address_line1 text,
  address_line2 text,
  postal_code text,
  city text,
  country_code char(2) default 'FR',
  job_title text,
  employment_status text not null default 'active' check (employment_status in ('preboarding','active','on_leave','suspended','ended')),
  hire_date date,
  termination_date date,
  emergency_contact jsonb not null default '{}'::jsonb check (jsonb_typeof(emergency_contact)='object'),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,employee_number),
  foreign key (organization_id,company_id) references public.company_profiles(organization_id,id) on delete cascade,
  foreign key (organization_id,site_id) references public.company_sites(organization_id,id),
  foreign key (organization_id,department_id) references public.company_departments(organization_id,id)
);

alter table public.company_departments
  drop constraint if exists company_departments_manager_employee_fk;
alter table public.company_departments
  add constraint company_departments_manager_employee_fk
  foreign key (organization_id,manager_employee_id) references public.employees(organization_id,id);

create table if not exists public.company_teams (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  company_id uuid not null,
  department_id uuid,
  name text not null,
  description text,
  manager_employee_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  foreign key (organization_id,company_id) references public.company_profiles(organization_id,id) on delete cascade,
  foreign key (organization_id,department_id) references public.company_departments(organization_id,id) on delete set null,
  foreign key (organization_id,manager_employee_id) references public.employees(organization_id,id) on delete set null
);

create table if not exists public.company_team_members (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  team_id uuid not null,
  employee_id uuid not null,
  role_label text,
  started_at date not null default current_date,
  ended_at date,
  created_at timestamptz not null default now(),
  unique (team_id,employee_id),
  foreign key (organization_id,team_id) references public.company_teams(organization_id,id) on delete cascade,
  foreign key (organization_id,employee_id) references public.employees(organization_id,id) on delete cascade
);

create table if not exists public.employment_contracts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  company_id uuid not null,
  employee_id uuid not null,
  contract_type text not null check (contract_type in ('CDI','CDD','apprentissage','professionnalisation','stage','interim','freelance','autre')),
  status text not null default 'draft' check (status in ('draft','pending_signature','active','suspended','ended','cancelled')),
  start_date date not null,
  end_date date,
  trial_period_end date,
  weekly_hours numeric(6,2),
  work_time_type text check (work_time_type in ('full_time','part_time','forfait_days','other')),
  job_title text,
  classification text,
  gross_monthly_salary numeric(12,2),
  currency char(3) not null default 'EUR',
  signed_at date,
  document_id uuid references public.central_documents(id) on delete set null,
  metadata jsonb not null default '{}'::jsonb check (jsonb_typeof(metadata)='object'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  foreign key (organization_id,company_id) references public.company_profiles(organization_id,id) on delete cascade,
  foreign key (organization_id,employee_id) references public.employees(organization_id,id) on delete cascade,
  check (end_date is null or end_date >= start_date)
);

create table if not exists public.employee_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  employee_id uuid not null,
  event_type text not null,
  event_date date not null default current_date,
  title text not null,
  description text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  foreign key (organization_id,employee_id) references public.employees(organization_id,id) on delete cascade
);

create table if not exists public.leave_types (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  company_id uuid not null,
  code text not null,
  name text not null,
  paid boolean not null default true,
  requires_document boolean not null default false,
  accrual_rule jsonb not null default '{}'::jsonb check (jsonb_typeof(accrual_rule)='object'),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,company_id,code),
  foreign key (organization_id,company_id) references public.company_profiles(organization_id,id) on delete cascade
);

create table if not exists public.leave_balances (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  employee_id uuid not null,
  leave_type_id uuid not null,
  period_start date not null,
  period_end date not null,
  opening_days numeric(7,2) not null default 0,
  accrued_days numeric(7,2) not null default 0,
  taken_days numeric(7,2) not null default 0,
  adjusted_days numeric(7,2) not null default 0,
  closing_days numeric(7,2) generated always as (opening_days+accrued_days-taken_days+adjusted_days) stored,
  updated_at timestamptz not null default now(),
  unique (organization_id,employee_id,leave_type_id,period_start),
  foreign key (organization_id,employee_id) references public.employees(organization_id,id) on delete cascade,
  foreign key (organization_id,leave_type_id) references public.leave_types(organization_id,id) on delete cascade,
  check (period_end >= period_start)
);

create table if not exists public.leave_requests (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  employee_id uuid not null,
  leave_type_id uuid not null,
  start_date date not null,
  end_date date not null,
  requested_days numeric(7,2) not null check (requested_days > 0),
  status text not null default 'pending' check (status in ('pending','approved','rejected','cancelled')),
  employee_comment text,
  reviewer_comment text,
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  document_id uuid references public.central_documents(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  foreign key (organization_id,employee_id) references public.employees(organization_id,id) on delete cascade,
  foreign key (organization_id,leave_type_id) references public.leave_types(organization_id,id) on delete restrict,
  check (end_date >= start_date)
);

create table if not exists public.work_schedules (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  employee_id uuid not null,
  valid_from date not null,
  valid_until date,
  weekly_hours numeric(6,2),
  schedule jsonb not null default '{}'::jsonb check (jsonb_typeof(schedule)='object'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  foreign key (organization_id,employee_id) references public.employees(organization_id,id) on delete cascade,
  check (valid_until is null or valid_until >= valid_from)
);

create table if not exists public.time_entries (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  employee_id uuid not null,
  work_date date not null,
  started_at timestamptz,
  ended_at timestamptz,
  break_minutes integer not null default 0 check (break_minutes >= 0),
  entry_type text not null default 'work' check (entry_type in ('work','overtime','absence','travel','training')),
  source text not null default 'manual' check (source in ('manual','clock','import')),
  status text not null default 'draft' check (status in ('draft','submitted','approved','rejected')),
  note text,
  approved_by uuid references auth.users(id) on delete set null,
  approved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  foreign key (organization_id,employee_id) references public.employees(organization_id,id) on delete cascade,
  check (ended_at is null or started_at is null or ended_at > started_at)
);

create table if not exists public.payroll_periods (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  company_id uuid not null,
  period_start date not null,
  period_end date not null,
  status text not null default 'open' check (status in ('open','collecting','review','exported','closed')),
  provider text,
  external_reference text,
  closed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,company_id,period_start),
  foreign key (organization_id,company_id) references public.company_profiles(organization_id,id) on delete cascade,
  check (period_end >= period_start)
);

create table if not exists public.payroll_variables (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  payroll_period_id uuid not null,
  employee_id uuid not null,
  variable_type text not null,
  label text not null,
  quantity numeric(12,3),
  unit text,
  amount numeric(12,2),
  taxable boolean,
  source text not null default 'manual' check (source in ('manual','time_entry','leave','expense','import')),
  status text not null default 'pending' check (status in ('pending','validated','exported','rejected')),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (organization_id,payroll_period_id) references public.payroll_periods(organization_id,id) on delete cascade,
  foreign key (organization_id,employee_id) references public.employees(organization_id,id) on delete cascade
);

create table if not exists public.payslips (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  payroll_period_id uuid not null,
  employee_id uuid not null,
  document_id uuid not null references public.central_documents(id) on delete restrict,
  gross_amount numeric(12,2),
  net_amount numeric(12,2),
  payment_date date,
  delivery_status text not null default 'prepared' check (delivery_status in ('prepared','available','notified','acknowledged')),
  created_at timestamptz not null default now(),
  unique (organization_id,payroll_period_id,employee_id),
  foreign key (organization_id,payroll_period_id) references public.payroll_periods(organization_id,id) on delete cascade,
  foreign key (organization_id,employee_id) references public.employees(organization_id,id) on delete cascade
);

create table if not exists public.company_audit_log (
  id bigint generated always as identity primary key,
  organization_id uuid not null references public.organizations(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  entity_table text not null,
  entity_id uuid,
  before_data jsonb,
  after_data jsonb,
  created_at timestamptz not null default now()
);

create index if not exists employees_org_status_idx on public.employees(organization_id,employment_status);
create index if not exists employees_org_name_idx on public.employees(organization_id,last_name,first_name);
create index if not exists contracts_employee_dates_idx on public.employment_contracts(organization_id,employee_id,start_date,end_date);
create index if not exists leave_requests_org_status_dates_idx on public.leave_requests(organization_id,status,start_date,end_date);
create index if not exists time_entries_employee_date_idx on public.time_entries(organization_id,employee_id,work_date);
create index if not exists payroll_variables_period_idx on public.payroll_variables(organization_id,payroll_period_id,employee_id);
create index if not exists audit_log_org_created_idx on public.company_audit_log(organization_id,created_at desc);

create or replace function private.has_company_access(p_organization_id uuid, p_roles text[] default null)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select auth.uid() is not null and (
    exists (select 1 from public.organizations o where o.id=p_organization_id and o.owner_id=auth.uid())
    or exists (
      select 1 from public.company_memberships m
      where m.organization_id=p_organization_id and m.user_id=auth.uid()
        and m.status='active' and (p_roles is null or m.role=any(p_roles))
    )
  );
$$;
revoke all on function private.has_company_access(uuid,text[]) from public;
grant execute on function private.has_company_access(uuid,text[]) to authenticated;

create or replace function private.is_company_employee(p_organization_id uuid,p_employee_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1 from public.employees e
    where e.organization_id=p_organization_id and e.id=p_employee_id and e.user_id=auth.uid()
  );
$$;
revoke all on function private.is_company_employee(uuid,uuid) from public;
grant execute on function private.is_company_employee(uuid,uuid) to authenticated;

do $$
declare t text;
begin
  foreach t in array array[
    'company_profiles','company_sites','company_departments','employees','company_teams',
    'company_team_members','employment_contracts','employee_events','leave_types',
    'leave_balances','leave_requests','work_schedules','time_entries','payroll_periods',
    'payroll_variables','payslips','company_audit_log','company_memberships'
  ] loop
    execute format('alter table public.%I enable row level security',t);
  end loop;
end $$;

-- Membres : seuls le propriétaire de l'organisation et les administrateurs RH peuvent gérer les accès.
drop policy if exists company_memberships_read on public.company_memberships;
create policy company_memberships_read on public.company_memberships for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr','manager']) or user_id=auth.uid());
drop policy if exists company_memberships_manage on public.company_memberships;
create policy company_memberships_manage on public.company_memberships for all to authenticated
using (private.has_company_access(organization_id,array['admin','hr']))
with check (private.has_company_access(organization_id,array['admin','hr']) and role <> 'admin' or private.has_company_access(organization_id,array['admin','hr']));

-- Profil et organisation : membres actifs en lecture, direction/RH en écriture.
do $$
declare t text;
begin
  foreach t in array array['company_profiles','company_sites','company_departments','company_teams','company_team_members','employment_contracts','employee_events','leave_types','leave_balances','work_schedules','time_entries','payroll_periods','payroll_variables','company_audit_log'] loop
    execute format('drop policy if exists %I on public.%I',t||'_read',t);
    execute format('create policy %I on public.%I for select to authenticated using (private.has_company_access(organization_id,null))',t||'_read',t);
    execute format('drop policy if exists %I on public.%I',t||'_manage',t);
    execute format('create policy %I on public.%I for all to authenticated using (private.has_company_access(organization_id,array[''admin'',''hr''])) with check (private.has_company_access(organization_id,array[''admin'',''hr'']))',t||'_manage',t);
  end loop;
end $$;

-- Données salarié : accès RH/direction/manager, et accès individuel à son propre dossier.
drop policy if exists employees_read on public.employees;
create policy employees_read on public.employees for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr','manager']) or user_id=auth.uid());
drop policy if exists employees_manage on public.employees;
create policy employees_manage on public.employees for all to authenticated
using (private.has_company_access(organization_id,array['admin','hr']))
with check (private.has_company_access(organization_id,array['admin','hr']));

-- Les soldes et pointages sont limités au salarié concerné et aux rôles RH/encadrement.
drop policy if exists leave_balances_read on public.leave_balances;
create policy leave_balances_read on public.leave_balances for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr','manager']) or private.is_company_employee(organization_id,employee_id));
drop policy if exists time_entries_read on public.time_entries;
create policy time_entries_read on public.time_entries for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr','manager']) or private.is_company_employee(organization_id,employee_id));
drop policy if exists work_schedules_read on public.work_schedules;
create policy work_schedules_read on public.work_schedules for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr','manager']) or private.is_company_employee(organization_id,employee_id));

-- Journal d'audit consultable par la direction/RH et non modifiable depuis le client.
drop policy if exists company_audit_log_read on public.company_audit_log;
create policy company_audit_log_read on public.company_audit_log for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr']));
drop policy if exists company_audit_log_insert on public.company_audit_log;
create policy company_audit_log_insert on public.company_audit_log for insert to authenticated
with check (private.has_company_access(organization_id,array['admin','hr']));


-- Congés : un salarié peut déposer et consulter ses demandes; RH/manager les traite.
drop policy if exists leave_requests_read on public.leave_requests;
create policy leave_requests_read on public.leave_requests for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr','manager']) or private.is_company_employee(organization_id,employee_id));
drop policy if exists leave_requests_insert on public.leave_requests;
create policy leave_requests_insert on public.leave_requests for insert to authenticated
with check (private.has_company_access(organization_id,array['admin','hr']) or private.is_company_employee(organization_id,employee_id));
drop policy if exists leave_requests_update on public.leave_requests;
create policy leave_requests_update on public.leave_requests for update to authenticated
using (private.has_company_access(organization_id,array['admin','hr','manager']) or (private.is_company_employee(organization_id,employee_id) and status='pending'))
with check (private.has_company_access(organization_id,array['admin','hr','manager']) or (private.is_company_employee(organization_id,employee_id) and status='pending'));

-- Paie : seules les fonctions habilitées et le salarié concerné voient le bulletin qui lui appartient.
drop policy if exists payroll_periods_read on public.payroll_periods;
create policy payroll_periods_read on public.payroll_periods for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr','payroll']));
drop policy if exists payroll_periods_manage on public.payroll_periods;
create policy payroll_periods_manage on public.payroll_periods for all to authenticated
using (private.has_company_access(organization_id,array['admin','payroll']))
with check (private.has_company_access(organization_id,array['admin','payroll']));

drop policy if exists payroll_variables_read on public.payroll_variables;
create policy payroll_variables_read on public.payroll_variables for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr','payroll']));
drop policy if exists payroll_variables_manage on public.payroll_variables;
create policy payroll_variables_manage on public.payroll_variables for all to authenticated
using (private.has_company_access(organization_id,array['admin','hr','payroll']))
with check (private.has_company_access(organization_id,array['admin','hr','payroll']));

drop policy if exists payslips_read on public.payslips;
create policy payslips_read on public.payslips for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr','payroll']) or private.is_company_employee(organization_id,employee_id));
drop policy if exists payslips_manage on public.payslips;
create policy payslips_manage on public.payslips for all to authenticated
using (private.has_company_access(organization_id,array['admin','payroll']))
with check (private.has_company_access(organization_id,array['admin','payroll']));

-- Accès Data API : les tables exposées restent protégées par RLS.
grant select,insert,update,delete on
 public.company_profiles,public.company_memberships,public.company_sites,public.company_departments,
 public.employees,public.company_teams,public.company_team_members,public.employment_contracts,
 public.employee_events,public.leave_types,public.leave_balances,public.leave_requests,
 public.work_schedules,public.time_entries,public.payroll_periods,public.payroll_variables,
 public.payslips,public.company_audit_log
to authenticated;
grant usage,select on sequence public.company_audit_log_id_seq to authenticated;

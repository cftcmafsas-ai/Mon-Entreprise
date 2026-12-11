-- Dossiers de paie par salarié et période : stockage des données reçues / préparées.
create table if not exists public.payroll_statements (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  payroll_period_id uuid not null,
  employee_id uuid not null,
  country_code char(2) not null default 'FR',
  currency char(3) not null default 'EUR',
  collective_agreement text,
  gross_amount numeric(12,2),
  social_net_amount numeric(12,2),
  taxable_net_amount numeric(12,2),
  net_before_tax numeric(12,2),
  withholding_rate numeric(7,4),
  withholding_amount numeric(12,2),
  net_paid numeric(12,2),
  employer_total numeric(12,2),
  payment_date date,
  provider text,
  provider_reference text,
  document_reference text,
  status text not null default 'preparing'
    check(status in ('preparing','to_review','sent_to_provider','received','distributed','closed')),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,payroll_period_id,employee_id),
  foreign key (organization_id,payroll_period_id) references public.payroll_periods(organization_id,id) on delete cascade,
  foreign key (organization_id,employee_id) references public.employees(organization_id,id) on delete cascade
);

create index if not exists payroll_statements_org_status_idx
  on public.payroll_statements(organization_id,status,payment_date);

alter table public.payroll_statements enable row level security;
drop policy if exists payroll_statements_read on public.payroll_statements;
create policy payroll_statements_read on public.payroll_statements
for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr','payroll'])
  or private.is_company_employee(organization_id,employee_id));
drop policy if exists payroll_statements_manage on public.payroll_statements;
create policy payroll_statements_manage on public.payroll_statements
for all to authenticated
using (private.has_company_access(organization_id,array['admin','payroll']))
with check (private.has_company_access(organization_id,array['admin','payroll']));
grant select,insert,update,delete on public.payroll_statements to authenticated;

drop trigger if exists audit_payroll_statements on public.payroll_statements;
create trigger audit_payroll_statements
after insert or update or delete on public.payroll_statements
for each row execute function private.capture_company_audit();

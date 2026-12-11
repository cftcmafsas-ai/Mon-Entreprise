-- Durcir le journal d'audit et journaliser automatiquement les changements métier.
drop policy if exists company_audit_log_manage on public.company_audit_log;
drop policy if exists company_audit_log_insert on public.company_audit_log;
drop policy if exists company_audit_log_read on public.company_audit_log;
revoke insert, update, delete on public.company_audit_log from authenticated;
grant select on public.company_audit_log to authenticated;
create policy company_audit_log_read on public.company_audit_log
for select to authenticated
using (private.has_company_access(organization_id,array['admin','hr']));

create or replace function private.capture_company_audit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row jsonb;
  v_before jsonb;
  v_after jsonb;
  v_org uuid;
  v_entity uuid;
begin
  if tg_op = 'DELETE' then
    v_row := to_jsonb(old);
    v_before := v_row;
    v_after := null;
  elsif tg_op = 'INSERT' then
    v_row := to_jsonb(new);
    v_before := null;
    v_after := v_row;
  else
    v_row := to_jsonb(new);
    v_before := to_jsonb(old);
    v_after := v_row;
  end if;

  v_org := nullif(v_row->>'organization_id','')::uuid;
  v_entity := nullif(v_row->>'id','')::uuid;

  if v_org is not null then
    insert into public.company_audit_log
      (organization_id,actor_id,action,entity_table,entity_id,before_data,after_data)
    values
      (v_org,auth.uid(),lower(tg_op),tg_table_name,v_entity,v_before,v_after);
  end if;

  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

revoke all on function private.capture_company_audit() from public, anon, authenticated;

do $$
declare
  t text;
begin
  foreach t in array array[
    'company_profiles','company_sites','company_departments','employees','company_teams',
    'company_team_members','employment_contracts','employee_events','leave_types',
    'leave_balances','leave_requests','work_schedules','time_entries','payroll_periods',
    'payroll_variables','payslips'
  ] loop
    execute format('drop trigger if exists %I on public.%I', 'audit_'||t, t);
    execute format(
      'create trigger %I after insert or update or delete on public.%I for each row execute function private.capture_company_audit()',
      'audit_'||t, t
    );
  end loop;
end $$;

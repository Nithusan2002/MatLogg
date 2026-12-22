create table private.kassalapp_lookup_budget (
  singleton boolean primary key check (singleton),
  minute_start timestamptz not null,
  minute_count integer not null,
  month_start timestamptz not null,
  month_count integer not null
);
alter table private.kassalapp_lookup_budget enable row level security;

create function public.reserve_product_name_search_v1()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_now timestamptz;
  v_minute timestamptz;
  v_month timestamptz;
  v_budget private.kassalapp_lookup_budget%rowtype;
begin
  perform pg_catalog.pg_advisory_xact_lock(174105, 1);
  v_now := pg_catalog.clock_timestamp();
  v_minute := date_trunc('minute', v_now, 'UTC');
  v_month := date_trunc('month', v_now, 'UTC');
  insert into private.kassalapp_lookup_budget
    values (true, v_minute, 0, v_month, 0) on conflict do nothing;
  select * into v_budget from private.kassalapp_lookup_budget where singleton;
  if (v_budget.minute_start = v_minute and v_budget.minute_count >= 25)
    or (v_budget.month_start = v_month and v_budget.month_count >= 4500) then
    return false;
  end if;
  update private.kassalapp_lookup_budget
    set minute_start = v_minute,
        minute_count = case when minute_start = v_minute then minute_count + 1 else 1 end,
        month_start = v_month,
        month_count = case when month_start = v_month then month_count + 1 else 1 end
    where singleton;
  return true;
end;
$$;
revoke all on function public.reserve_product_name_search_v1() from public, anon, authenticated;
grant execute on function public.reserve_product_name_search_v1() to service_role;

-- A conflicting parent row can appear after the preliminary ownership check.
-- Require a successful owner-scoped parent write before touching its items.
do $migration$
declare
  definition text;
  previous text;
begin
  select pg_get_functiondef(
    'matlogg_internal.apply_sync_event_unthrottled_v1(uuid,uuid,text,timestamptz,uuid,integer,jsonb)'::regprocedure
  ) into definition;

  previous := definition;
  definition := replace(definition,
    $old$      updated_at = excluded.updated_at where public.saved_meals.owner_id = v_owner;
    select coalesce(jsonb_object_agg$old$,
    $new$      updated_at = excluded.updated_at where public.saved_meals.owner_id = v_owner;
    if not found then
      -- Enter the exception handler so the inbox insert is rolled back as well.
      raise sqlstate 'ML001';
    end if;
    select coalesce(jsonb_object_agg$new$);
  if definition = previous then
    raise exception 'Saved meal ownership guard anchor missing';
  end if;

  previous := definition;
  definition := replace(definition,
    $old$exception
  when unique_violation then$old$,
    $new$exception
  when sqlstate 'ML001' then
    return jsonb_build_object('status', 'rejected', 'code', 'FORBIDDEN', 'message', 'Det lagrede måltidet tilhører en annen bruker');
  when unique_violation then$new$);
  if definition = previous then
    raise exception 'Saved meal ownership exception anchor missing';
  end if;

  execute definition;
end;
$migration$;

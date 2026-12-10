begin;
select plan(8);

insert into auth.users (id, aud, role, email)
values
  ('10000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated', 'meal-owner@example.test'),
  ('20000000-0000-4000-8000-000000000002', 'authenticated', 'authenticated', 'other-account@example.test');

create function pg_temp.write_meal(event_id uuid, ingredient text)
returns jsonb language sql as $$
  select public.apply_sync_event_v1(
    '30000000-0000-4000-8000-000000000003', event_id, 'saved_meal.upsert', now(),
    '40000000-0000-4000-8000-000000000004', 1,
    jsonb_build_object(
      'id', '40000000-0000-4000-8000-000000000004', 'name', 'Test meal', 'updatedAt', now(),
      'items', jsonb_build_array(jsonb_build_object(
        'id', '50000000-0000-4000-8000-000000000005',
        'productId', '60000000-0000-4000-8000-000000000006',
        'productName', ingredient, 'amountG', 100, 'calories', 100,
        'protein', 10, 'carbs', 10, 'fat', 2, 'nutritionSource', 'user', 'sortIndex', 0
      ))
    )
  )
$$;

set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-4000-8000-000000000001', true);
select is(pg_temp.write_meal('70000000-0000-4000-8000-000000000001', 'Oats')->>'code',
  'SYNC_DISABLED', 'saved meal writes are disabled by default');
reset role;

-- Only this rollback-only test transaction enables sync.
update public.app_config set value = 'true'::jsonb where key = 'sync_enabled';
set local role authenticated;
select is(pg_temp.write_meal('70000000-0000-4000-8000-000000000001', 'Oats')->>'status',
  'acked', 'the owner can create a meal with an ingredient');
select is(pg_temp.write_meal('70000000-0000-4000-8000-000000000002', 'Barley')->>'status',
  'acked', 'the owner can replace the ingredient');

select set_config('request.jwt.claim.sub', '20000000-0000-4000-8000-000000000002', true);
select is(pg_temp.write_meal('70000000-0000-4000-8000-000000000003', 'Rice')->>'code',
  'FORBIDDEN', 'another account cannot replace the ingredient');
reset role;

select results_eq(
  $$select product_name from public.saved_meal_items where saved_meal_id = '40000000-0000-4000-8000-000000000004'$$,
  $$values ('Barley'::text)$$,
  'the meal still contains exactly the ingredient the owner saved'
);

-- Exercise the zero-row parent-write guard without relying on session timing.
create function pg_temp.skip_fixture_meal_write()
returns trigger language plpgsql as $$
begin
  return null;
end;
$$;
create trigger skip_fixture_meal_write before insert on public.saved_meals
for each row when (new.id = '40000000-0000-4000-8000-000000000004')
execute function pg_temp.skip_fixture_meal_write();

set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-4000-8000-000000000001', true);
select is(pg_temp.write_meal('70000000-0000-4000-8000-000000000004', 'Wheat')->>'code',
  'FORBIDDEN', 'a skipped parent write rejects the event before touching ingredients');
reset role;

select results_eq(
  $$select product_name from public.saved_meal_items where saved_meal_id = '40000000-0000-4000-8000-000000000004'$$,
  $$values ('Barley'::text)$$,
  'a skipped parent write leaves ingredients intact'
);
select is((select count(*) from public.event_inbox where event_id in (
  '70000000-0000-4000-8000-000000000003', '70000000-0000-4000-8000-000000000004'
)), 0::bigint, 'neither rejected event leaves an inbox receipt');

select * from finish();
rollback;

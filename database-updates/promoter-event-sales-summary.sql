-- Read-only per-event sales summaries for the signed-in event organiser.
-- Install as a migration before publishing the dashboard call in promoter/index.html.
create or replace function public.promoter_event_sales()
returns table (
  event_id uuid,
  event_name text,
  event_date date,
  city text,
  is_active boolean,
  ticket_capacity bigint,
  tickets_sold bigint,
  gross_sales numeric,
  platform_commission numeric,
  promoter_net numeric,
  transferred_total numeric,
  awaiting_transfer numeric,
  needs_review_count bigint
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    e.id,
    e.name,
    e.date,
    e.city,
    e.is_active,
    coalesce((
      select sum(tt.quantity)
      from public.ticket_types as tt
      where tt.event_id = e.id
    ), 0)::bigint,
    coalesce((
      select sum(tt.sold)
      from public.ticket_types as tt
      where tt.event_id = e.id
    ), 0)::bigint,
    coalesce((
      select sum(o.amount_paid)
      from public.orders as o
      where o.event_id = e.id and o.status = 'paid'
    ), 0)::numeric,
    coalesce((
      select sum(o.commission)
      from public.orders as o
      where o.event_id = e.id and o.status = 'paid'
    ), 0)::numeric,
    coalesce((
      select sum(o.amount_paid - coalesce(o.commission, 0))
      from public.orders as o
      where o.event_id = e.id and o.status = 'paid'
    ), 0)::numeric,
    coalesce((
      select sum(o.amount_paid)
      from public.orders as o
      where o.event_id = e.id
        and o.status = 'paid'
        and o.stripe_transfer_id is not null
    ), 0)::numeric,
    coalesce((
      select sum(o.amount_paid)
      from public.orders as o
      where o.event_id = e.id
        and o.status = 'paid'
        and o.stripe_transfer_id is null
    ), 0)::numeric,
    (
      select count(*)
      from public.orders as o
      where o.event_id = e.id
        and o.status = 'paid'
        and o.stripe_transfer_id is null
        and (o.payout_blocked or o.payout_attempted_at is not null)
    )::bigint
  from public.events as e
  where e.promoter_user_id = (select auth.uid())
    and (select auth.uid()) is not null
  order by e.date desc, e.name;
$$;

-- SECURITY DEFINER is required because promoter order RLS intentionally hides
-- individual order rows. The function exposes aggregates only and filters every
-- row to the authenticated user's own promoter_user_id.
revoke all on function public.promoter_event_sales() from public, anon;
grant execute on function public.promoter_event_sales() to authenticated;

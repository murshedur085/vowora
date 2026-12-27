-- Apply after the Wedding account roles and marketplace migrations.
begin;

create table if not exists wedding_marketplace_private.payment_settings (
    singleton boolean primary key default true check (singleton),
    method text not null check (method ~ '^[a-z0-9_]{2,32}$'),
    instructions text not null check (char_length(btrim(instructions)) between 1 and 600),
    commission_bps integer not null check (commission_bps between 0 and 10000)
);

create table if not exists wedding_marketplace_private.order_payments (
    id uuid primary key,
    order_id uuid not null references public.wedding_package_orders(id),
    method text not null,
    reference text not null,
    amount numeric(12,2) not null check (amount > 0),
    plan text not null check (plan in ('advance', 'balance')),
    commission_bps integer not null check (commission_bps between 0 and 10000),
    commission numeric(12,2) not null default 0 check (commission between 0 and amount),
    status text not null default 'pending' check (status in ('pending', 'verified', 'rejected')),
    submitted_at timestamptz not null default now(),
    reviewed_at timestamptz,
    reviewed_by uuid references auth.users(id),
    rejection_reason text,
    check ((status = 'pending') = (reviewed_at is null and reviewed_by is null)),
    check ((status = 'rejected') = (rejection_reason is not null))
);

create unique index if not exists wedding_one_pending_payment
    on wedding_marketplace_private.order_payments(order_id) where status = 'pending';
create unique index if not exists wedding_active_payment_reference
    on wedding_marketplace_private.order_payments(method, reference) where status <> 'rejected';
create index if not exists wedding_payments_by_order
    on wedding_marketplace_private.order_payments(order_id, submitted_at desc);

create table if not exists wedding_marketplace_private.vendor_payouts (
    id uuid primary key,
    order_id uuid not null references public.wedding_package_orders(id),
    amount numeric(12,2) not null check (amount > 0),
    reference text not null unique,
    recorded_at timestamptz not null default now(),
    recorded_by uuid not null references auth.users(id)
);

create index if not exists wedding_payouts_by_order
    on wedding_marketplace_private.vendor_payouts(order_id, recorded_at desc);

alter table wedding_marketplace_private.payment_settings enable row level security;
alter table wedding_marketplace_private.order_payments enable row level security;
alter table wedding_marketplace_private.vendor_payouts enable row level security;
revoke all on wedding_marketplace_private.payment_settings,
    wedding_marketplace_private.order_payments, wedding_marketplace_private.vendor_payouts
    from public, anon, authenticated;

-- The order row serializes balance-changing operations for an order.
create or replace function public.submit_wedding_order_payment(
    p_id uuid, p_order_id uuid, p_plan text, p_amount numeric, p_method text,
    p_reference text
)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
    booking public.wedding_package_orders%rowtype;
    config wedding_marketplace_private.payment_settings%rowtype;
    existing wedding_marketplace_private.order_payments%rowtype;
    txn text := upper(btrim(coalesce(p_reference, '')));
    paid numeric;
    due numeric;
    locked_bps integer;
begin
    if not exists (select 1 from public.wedding_account_roles
                   where user_id = auth.uid() and role = 'client') then
        raise exception 'Client role required' using errcode = '42501';
    end if;
    select * into booking from public.wedding_package_orders
        where id = p_order_id and client_id = auth.uid() and status = 'confirmed'
        for update;
    if not found then raise exception 'Confirmed order unavailable' using errcode = '42501'; end if;
    if p_id is null or p_plan is null or p_plan not in ('advance', 'balance') or
       p_amount is null or p_method is null or txn !~ '^[A-Z0-9][A-Z0-9._/-]{2,79}$' then
        raise exception 'Enter a valid payment reference' using errcode = '22023';
    end if;

    select * into existing from wedding_marketplace_private.order_payments where id = p_id;
    if found then
        if existing.order_id = p_order_id and existing.plan = p_plan and existing.reference = txn
           and existing.amount = p_amount and existing.method = p_method then
            return p_id;
        end if;
        raise exception 'Payment request reference already used' using errcode = '22023';
    end if;
    if exists (select 1 from wedding_marketplace_private.order_payments
               where order_id = p_order_id and status = 'pending') then
        raise exception 'A payment is already awaiting review' using errcode = 'P0001';
    end if;

    select * into config from wedding_marketplace_private.payment_settings where singleton;
    if not found or config.method <> p_method then
        raise exception 'Payment instructions changed. Refresh before submitting' using errcode = 'P0001';
    end if;
    select coalesce(sum(amount), 0), min(commission_bps) into paid, locked_bps
        from wedding_marketplace_private.order_payments where order_id = p_order_id and status = 'verified';
    due := booking.price - paid;
    if p_plan = 'advance' then
        if paid > 0 or round(booking.price / 2, 2) >= booking.price then
            raise exception 'The half advance is unavailable for this order' using errcode = 'P0001';
        end if;
        due := round(booking.price / 2, 2);
    end if;
    if due <= 0 or p_amount <> due then
        raise exception 'The amount due changed. Refresh before submitting' using errcode = 'P0001';
    end if;

    insert into wedding_marketplace_private.order_payments
        (id, order_id, method, reference, amount, plan, commission_bps)
    values (p_id, p_order_id, config.method, txn, due, p_plan,
            coalesce(locked_bps, config.commission_bps));
    return p_id;
exception when unique_violation then
    raise exception 'This payment reference has already been submitted' using errcode = 'P0001';
end;
$$;

create or replace function public.review_wedding_order_payment(
    p_payment_id uuid, p_approve boolean, p_reason text
)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
    booking public.wedding_package_orders%rowtype;
    payment wedding_marketplace_private.order_payments%rowtype;
    reason text := btrim(coalesce(p_reason, ''));
    decision text := case when p_approve then 'verified' else 'rejected' end;
    paid numeric;
    fee numeric := 0;
begin
    if not exists (select 1 from public.wedding_account_roles
                   where user_id = auth.uid() and role = 'admin') then
        raise exception 'Admin role required' using errcode = '42501';
    end if;
    if p_approve is null or (not p_approve and char_length(reason) not between 1 and 300) then
        raise exception 'Enter a rejection reason' using errcode = '22023';
    end if;
    select o.* into booking from public.wedding_package_orders o
        join wedding_marketplace_private.order_payments p on p.order_id = o.id
        where p.id = p_payment_id and o.status = 'confirmed' for update of o;
    if not found then raise exception 'Payment unavailable' using errcode = 'P0001'; end if;
    select * into payment from wedding_marketplace_private.order_payments where id = p_payment_id;
    if payment.status = decision then return p_payment_id; end if;
    if payment.status <> 'pending' then
        raise exception 'Payment has already been reviewed' using errcode = 'P0001';
    end if;
    if p_approve then
        select coalesce(sum(amount), 0) into paid
            from wedding_marketplace_private.order_payments where order_id = booking.id and status = 'verified';
        if paid + payment.amount > booking.price then
            raise exception 'Payment exceeds the remaining order balance' using errcode = 'P0001';
        end if;
        fee := round((paid + payment.amount) * payment.commission_bps / 10000, 2)
             - round(paid * payment.commission_bps / 10000, 2);
    end if;
    update wedding_marketplace_private.order_payments
        set status = decision, commission = fee, reviewed_at = now(), reviewed_by = auth.uid(),
            rejection_reason = case when p_approve then null else reason end
        where id = p_payment_id;
    return p_payment_id;
end;
$$;

create or replace function public.record_wedding_vendor_payout(
    p_id uuid, p_order_id uuid, p_amount numeric, p_reference text
)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
    available numeric;
    existing wedding_marketplace_private.vendor_payouts%rowtype;
    txn text := upper(btrim(coalesce(p_reference, '')));
begin
    if not exists (select 1 from public.wedding_account_roles
                   where user_id = auth.uid() and role = 'admin') then
        raise exception 'Admin role required' using errcode = '42501';
    end if;
    perform 1 from public.wedding_package_orders
        where id = p_order_id and status = 'confirmed' for update;
    if not found then raise exception 'Confirmed order unavailable' using errcode = 'P0001'; end if;
    if p_id is null or p_amount is null or p_amount <= 0 or p_amount > 9999999999.99 or
       p_amount <> round(p_amount, 2) or txn !~ '^[A-Z0-9][A-Z0-9._/-]{2,79}$' then
        raise exception 'Enter a valid payout amount and transfer reference' using errcode = '22023';
    end if;
    select * into existing from wedding_marketplace_private.vendor_payouts where id = p_id;
    if found then
        if existing.order_id = p_order_id and existing.amount = p_amount and existing.reference = txn then
            return p_id;
        end if;
        raise exception 'Payout request reference already used' using errcode = '22023';
    end if;
    select coalesce(sum(amount - commission), 0) into available
        from wedding_marketplace_private.order_payments where order_id = p_order_id and status = 'verified';
    available := available - (select coalesce(sum(amount), 0)
        from wedding_marketplace_private.vendor_payouts where order_id = p_order_id);
    if p_amount > available then
        raise exception 'Payout exceeds the unpaid vendor balance' using errcode = 'P0001';
    end if;
    insert into wedding_marketplace_private.vendor_payouts (id, order_id, amount, reference, recorded_by)
        values (p_id, p_order_id, p_amount, txn, auth.uid());
    return p_id;
exception when unique_violation then
    raise exception 'This payout reference has already been recorded' using errcode = 'P0001';
end;
$$;

create or replace function public.get_wedding_order_finances(p_order_id uuid)
returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare
    caller uuid := auth.uid();
    caller_role text;
    booking public.wedding_package_orders%rowtype;
    config wedding_marketplace_private.payment_settings%rowtype;
    paid numeric;
    fee numeric;
    sent numeric;
    locked_bps integer;
    payments jsonb;
    payouts jsonb;
begin
    select role into caller_role from public.wedding_account_roles where user_id = caller;
    select * into booking from public.wedding_package_orders where id = p_order_id and status = 'confirmed'
        and (caller_role = 'admin' or (caller_role = 'client' and client_id = caller)
            or (caller_role = 'vendor' and vendor_id = caller));
    if not found then raise exception 'Confirmed order unavailable' using errcode = '42501'; end if;

    select coalesce(sum(amount), 0), coalesce(sum(commission), 0), min(commission_bps)
    into paid, fee, locked_bps
    from wedding_marketplace_private.order_payments where order_id = booking.id and status = 'verified';

    if caller_role in ('client', 'admin') then
        select coalesce(jsonb_agg(jsonb_build_object(
            'id', id, 'method', method, 'reference', reference, 'amount', amount,
            'status', status, 'plan', plan, 'submitted_at', submitted_at,
            'rejection_reason', rejection_reason
        ) order by submitted_at desc), '[]'::jsonb) into payments
        from wedding_marketplace_private.order_payments where order_id = booking.id;
    end if;
    if caller_role in ('vendor', 'admin') then
        select coalesce(sum(amount), 0), coalesce(jsonb_agg(
            jsonb_build_object('amount', amount, 'reference', reference, 'recorded_at', recorded_at)
            order by recorded_at desc), '[]'::jsonb)
        into sent, payouts from wedding_marketplace_private.vendor_payouts where order_id = booking.id;
    end if;
    if caller_role = 'client' then
        select * into config from wedding_marketplace_private.payment_settings where singleton;
    end if;
    return jsonb_build_object(
        'total', booking.price, 'verified', paid, 'balance', booking.price - paid,
        'advance', case when paid = 0 and round(booking.price / 2, 2) < booking.price
                       then round(booking.price / 2, 2) end,
        'method', config.method, 'instructions', config.instructions,
        'payments', coalesce(payments, '[]'::jsonb), 'payouts', coalesce(payouts, '[]'::jsonb),
        'commission_bps', case when caller_role <> 'client' then locked_bps end,
        'commission', case when caller_role <> 'client' then fee end,
        'vendor_due', case when caller_role <> 'client' then paid - fee - sent end,
        'vendor_paid', sent
    );
end;
$$;

revoke all on function public.submit_wedding_order_payment(uuid, uuid, text, numeric, text, text),
    public.review_wedding_order_payment(uuid, boolean, text),
    public.record_wedding_vendor_payout(uuid, uuid, numeric, text),
    public.get_wedding_order_finances(uuid) from public, anon, authenticated;
grant execute on function public.submit_wedding_order_payment(uuid, uuid, text, numeric, text, text),
    public.review_wedding_order_payment(uuid, boolean, text),
    public.record_wedding_vendor_payout(uuid, uuid, numeric, text),
    public.get_wedding_order_finances(uuid) to authenticated;

commit;

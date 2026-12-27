-- Apply after the Wedding bKash demo setup.
begin;

create or replace function wedding_marketplace_private.is_wedding_demo_method(method text)
returns boolean language sql immutable strict set search_path = ''
as $$
    select method in (
        'card_demo', 'bank_transfer_demo', 'sonali_bank_demo',
        'islami_bank_demo', 'bkash_demo', 'nagad_demo',
        'rocket_demo', 'upay_demo', 'cellfin_demo', 'cashbaba_demo',
        'rainbow_demo', 'tap_demo', 'ok_wallet_demo', 'pathao_pay_demo'
    );
$$;

create or replace function wedding_marketplace_private.guard_bkash_demo_payment()
returns trigger language plpgsql set search_path = ''
as $$
begin
    if wedding_marketplace_private.is_wedding_demo_method(new.method) is distinct from (new.reference like 'DEMO-%') then
        raise exception 'Use a DEMO- reference for Wedding demo payments only.' using errcode = 'P0001';
    end if;
    if exists (
        select 1 from wedding_marketplace_private.order_payments p
        where p.order_id = new.order_id and p.status <> 'rejected'
          and wedding_marketplace_private.is_wedding_demo_method(p.method) is distinct from wedding_marketplace_private.is_wedding_demo_method(new.method)
    ) then
        raise exception 'Use a separate Wedding order when switching between demo and live payments.' using errcode = 'P0001';
    end if;
    return new;
end;
$$;

create or replace function wedding_marketplace_private.guard_bkash_demo_payout()
returns trigger language plpgsql set search_path = ''
as $$
begin
    if exists (
        select 1 from wedding_marketplace_private.order_payments p
        where p.order_id = new.order_id and p.status = 'verified' and wedding_marketplace_private.is_wedding_demo_method(p.method)
    ) then
        raise exception 'Demo payments cannot be used for vendor payouts.' using errcode = 'P0001';
    end if;
    return new;
end;
$$;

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
    if not found or not (config.method = p_method or (config.method = 'bkash_demo' and wedding_marketplace_private.is_wedding_demo_method(p_method))) then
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
    values (p_id, p_order_id, p_method, txn, due, p_plan,
            coalesce(locked_bps, config.commission_bps));
    return p_id;
exception when unique_violation then
    raise exception 'This payment reference has already been submitted' using errcode = 'P0001';
end;
$$;

update wedding_marketplace_private.payment_settings
set instructions = 'Demo payment only. Do not send money. Enter a unique test reference starting with DEMO-. The Admin can verify your simulated payment in Vowora.'
where singleton and method = 'bkash_demo';

commit;

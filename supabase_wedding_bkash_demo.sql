-- Apply after the Wedding payments migration. Checkout uses test references only.
begin;

create or replace function wedding_marketplace_private.guard_bkash_demo_payment()
returns trigger language plpgsql set search_path = ''
as $$
begin
    if (new.method = 'bkash_demo') is distinct from (new.reference like 'DEMO-%') then
        raise exception 'Use a DEMO- reference for bKash demo payments only.' using errcode = 'P0001';
    end if;
    if exists (
        select 1 from wedding_marketplace_private.order_payments p
        where p.order_id = new.order_id and p.status <> 'rejected'
          and (p.method = 'bkash_demo') is distinct from (new.method = 'bkash_demo')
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
        where p.order_id = new.order_id and p.status = 'verified' and p.method = 'bkash_demo'
    ) then
        raise exception 'Demo payments cannot be used for vendor payouts.' using errcode = 'P0001';
    end if;
    return new;
end;
$$;

create or replace trigger guard_bkash_demo_payment before insert
    on wedding_marketplace_private.order_payments
    for each row execute function wedding_marketplace_private.guard_bkash_demo_payment();
create or replace trigger guard_bkash_demo_payout before insert
    on wedding_marketplace_private.vendor_payouts
    for each row execute function wedding_marketplace_private.guard_bkash_demo_payout();

insert into wedding_marketplace_private.payment_settings
    (singleton, method, instructions, commission_bps)
values (true, 'bkash_demo',
    'bKash demo only. Do not send any money. Enter a unique test reference starting with DEMO-, for example DEMO-5001. Admin can approve the simulated payment in Vowora.',
    1000)
on conflict (singleton) do update
set instructions = excluded.instructions, commission_bps = excluded.commission_bps
where wedding_marketplace_private.payment_settings.method = 'bkash_demo';

commit;

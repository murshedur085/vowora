-- Apply after Wedding marketplace and payments. Authentication remains in Supabase Auth.
begin;

create or replace view public.wedding_admin_accounts as
select r.user_id, u.email, u.created_at
from public.wedding_account_roles r
join auth.users u on u.id = r.user_id
where r.role = 'admin';
revoke all on public.wedding_admin_accounts from public, anon, authenticated;

alter table public.wedding_vendor_packages add column if not exists updated_at timestamptz;
create or replace function wedding_marketplace_private.touch_vendor_package()
returns trigger language plpgsql set search_path = ''
as $$
begin
    new.updated_at := now();
    return new;
end;
$$;
revoke all on function wedding_marketplace_private.touch_vendor_package() from public, anon, authenticated;
drop trigger if exists touch_vendor_package on public.wedding_vendor_packages;
create trigger touch_vendor_package before update on public.wedding_vendor_packages
    for each row execute function wedding_marketplace_private.touch_vendor_package();

-- Legacy receipts remain separate from order-linked payments and settlements.
alter table public.payment_records
    add column if not exists owner_id uuid references auth.users(id),
    add column if not exists reviewed_at timestamptz,
    add column if not exists reviewed_by uuid references auth.users(id),
    add column if not exists rejection_reason text,
    alter column status set default 'Pending Verification';
update public.payment_records r set owner_id = w.user_id
from public.wedding_profiles w join auth.users u on u.id = w.user_id
where r.wedding_id = w.id and r.owner_id is null;
alter table public.payment_records alter column owner_id set default auth.uid();
create or replace function wedding_marketplace_private.owns_wedding_receipt_plan(p_wedding_id text)
returns boolean language sql stable security definer set search_path = ''
as $$
    select exists (
        select 1 from public.wedding_profiles where id = p_wedding_id and user_id = auth.uid()
    );
$$;
revoke all on function wedding_marketplace_private.owns_wedding_receipt_plan(text) from public, anon, authenticated;
grant execute on function wedding_marketplace_private.owns_wedding_receipt_plan(text) to authenticated;
alter table public.payment_records enable row level security;
revoke all on public.payment_records from public, anon, authenticated;
grant select, insert on public.payment_records to authenticated;
drop policy if exists "Payments viewable by wedding owner" on public.payment_records;
drop policy if exists "Owners and admins read wedding receipts" on public.payment_records;
create policy "Owners and admins read wedding receipts" on public.payment_records for select to authenticated
    using (
        owner_id = (select auth.uid())
        or exists (select 1 from public.wedding_account_roles where user_id = (select auth.uid()) and role = 'admin')
    );
drop policy if exists "Clients submit unreviewed wedding receipts" on public.payment_records;
create policy "Clients submit unreviewed wedding receipts" on public.payment_records for insert to authenticated
    with check (
        owner_id = (select auth.uid()) and status = 'Pending Verification'
        and reviewed_at is null and reviewed_by is null and rejection_reason is null
        and wedding_marketplace_private.owns_wedding_receipt_plan(wedding_id)
        and exists (select 1 from public.wedding_account_roles where user_id = (select auth.uid()) and role = 'client')
    );

create or replace function wedding_marketplace_private.require_wedding_admin()
returns void language plpgsql stable security definer set search_path = ''
as $$
begin
    if not exists (select 1 from public.wedding_account_roles where user_id = auth.uid() and role = 'admin') then
        raise exception 'Wedding administrator role required' using errcode = '42501';
    end if;
end;
$$;
revoke all on function wedding_marketplace_private.require_wedding_admin() from public, anon, authenticated;

create or replace function public.wedding_admin_review_legacy_receipt(p_id text, p_approve boolean, p_reason text)
returns void language plpgsql security definer set search_path = ''
as $$
declare
    reason text := nullif(btrim(coalesce(p_reason, '')), '');
begin
    perform wedding_marketplace_private.require_wedding_admin();
    if p_approve is null or (not p_approve and (reason is null or length(reason) > 300)) then
        raise exception 'Enter a reason for rejecting this receipt.' using errcode = '22023';
    end if;
    update public.payment_records
    set status = case when p_approve then 'Verified ✓' else 'Rejected ✖' end,
        reviewed_at = now(), reviewed_by = auth.uid(),
        rejection_reason = case when not p_approve then reason end
    where id = p_id and coalesce(lower(status), '') like 'pending%';
    if not found then
        raise exception 'This receipt is no longer pending review.' using errcode = 'P0001';
    end if;
end;
$$;

create or replace function public.wedding_admin_workspace(p_section text, p_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare
    result jsonb;
begin
    perform wedding_marketplace_private.require_wedding_admin();
    if p_offset is null or p_offset < 0 then
        raise exception 'Invalid page offset' using errcode = '22023';
    end if;
    case p_section
        when 'overview' then
            return jsonb_build_object(
                'clients', (select count(*) from public.wedding_account_roles where role = 'client'),
                'vendors', (select count(*) from public.wedding_account_roles where role = 'vendor'),
                'orders', (select count(*) from public.wedding_package_orders),
                'live_packages', (select count(*) from public.wedding_vendor_packages where published),
                'pending_orders', (select count(*) from public.wedding_package_orders where status = 'pending'),
                'pending_payments', (select count(*) from wedding_marketplace_private.order_payments where status = 'pending')
                    + (select count(*) from public.payment_records where lower(status) like 'pending%'),
                'verified_amount', (select coalesce(sum(amount), 0) from wedding_marketplace_private.order_payments where status = 'verified'),
                'payout_amount', (select coalesce(sum(amount), 0) from wedding_marketplace_private.vendor_payouts)
            );
        when 'orders' then
            select jsonb_agg(to_jsonb(row)) into result from (
                select to_jsonb(o) as booking, u.email as client_email,
                       coalesce(ledger.verified, 0) as verified, coalesce(ledger.pending, 0) as pending
                from (select * from public.wedding_package_orders order by created_at desc, id desc limit 26 offset p_offset) o
                join auth.users u on u.id = o.client_id
                left join lateral (
                    select sum(amount) filter (where status = 'verified') as verified,
                           count(*) filter (where status = 'pending') as pending
                    from wedding_marketplace_private.order_payments where order_id = o.id
                ) ledger on true
                order by o.created_at desc, o.id desc
            ) row;
        when 'payments' then
            select jsonb_agg(to_jsonb(row)) into result from (
                select * from (
                    select p.id::text, p.status, p.amount, p.reference, p.method, p.submitted_at as submitted,
                           o.package_title as title, o.client_name as client, o.business_name as vendor,
                           to_jsonb(o) as booking, false as legacy, p.rejection_reason
                    from wedding_marketplace_private.order_payments p
                    join public.wedding_package_orders o on o.id = p.order_id
                    union all
                    select r.id::text,
                           case when lower(r.status) like 'verified%' or lower(r.status) like 'approved%' then 'verified'
                                when lower(r.status) like 'reject%' or lower(r.status) like 'decline%' then 'rejected'
                                when lower(r.status) like 'pending%' then 'pending' else 'recorded' end,
                           r.amount, r.transaction_id, r.payment_method, r.created_at, r.service_name,
                           concat_ws(' & ', w.bride_name, w.groom_name), null, null, true, r.rejection_reason
                    from public.payment_records r join public.wedding_profiles w on w.id = r.wedding_id
                ) all_payments
                order by (status = 'pending') desc, submitted desc, id desc, legacy
                limit 26 offset p_offset
            ) row;
        when 'accounts' then
            select jsonb_agg(to_jsonb(row)) into result from (
                select u.id, u.email, coalesce(nullif(u.raw_user_meta_data ->> 'full_name', ''), split_part(u.email,'@',1), 'Account') as name,
                       u.created_at, r.role,
                       (select count(*) from public.wedding_vendor_packages p where p.vendor_id = u.id and p.published) as published,
                       (select count(*) from public.wedding_vendor_packages p where p.vendor_id = u.id and not p.published) as drafts,
                       (select max(coalesce(p.updated_at, p.created_at)) from public.wedding_vendor_packages p where p.vendor_id = u.id) as last_package,
                       case when r.role = 'vendor' then (select count(*) from public.wedding_package_orders o where o.vendor_id = u.id)
                            else (select count(*) from public.wedding_package_orders o where o.client_id = u.id) end as orders
                from public.wedding_account_roles r join auth.users u on u.id = r.user_id
                where r.role in ('client', 'vendor')
                order by u.created_at desc, u.id desc limit 26 offset p_offset
            ) row;
        else raise exception 'Unknown workspace section' using errcode = '22023';
    end case;
    return jsonb_build_object('rows', coalesce(result, '[]'::jsonb));
end;
$$;

create or replace function public.wedding_vendor_workspace()
returns jsonb language plpgsql stable security definer set search_path = ''
as $$
begin
    if not wedding_marketplace_private.is_vendor(auth.uid()) then
        raise exception 'Wedding vendor role required' using errcode = '42501';
    end if;
    return jsonb_build_object(
        'published', (select count(*) from public.wedding_vendor_packages where vendor_id = auth.uid() and published),
        'drafts', (select count(*) from public.wedding_vendor_packages where vendor_id = auth.uid() and not published),
        'pending', (select count(*) from public.wedding_package_orders where vendor_id = auth.uid() and status = 'pending'),
        'confirmed', (select count(*) from public.wedding_package_orders where vendor_id = auth.uid() and status = 'confirmed'),
        'recent', coalesce((select jsonb_agg(to_jsonb(o) order by o.created_at desc)
            from (select * from public.wedding_package_orders where vendor_id = auth.uid() order by created_at desc limit 3) o), '[]'::jsonb)
    );
end;
$$;

revoke all on function public.wedding_admin_workspace(text, integer), public.wedding_vendor_workspace(),
    public.wedding_admin_review_legacy_receipt(text, boolean, text) from public, anon, authenticated;
grant execute on function public.wedding_admin_workspace(text, integer), public.wedding_vendor_workspace(),
    public.wedding_admin_review_legacy_receipt(text, boolean, text) to authenticated;

commit;

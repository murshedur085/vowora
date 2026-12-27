-- Apply after the Wedding Manager catalog, budget and payment migrations.
begin;

alter table public.wedding_manager_plans
    add column if not exists payment_required_at timestamptz;

-- An individually planned wedding becomes an order once the admin records
-- the agreed quote and assigns the vendor coordinating the selected services.
alter table public.wedding_package_orders alter column package_id drop not null;

create or replace function wedding_marketplace_private.snapshot_wedding_package_venue()
returns trigger language plpgsql set search_path = ''
as $$
begin
    if new.package_id is not null then
        select venue_name, venue_area, venue_phone, service_providers
            into new.venue_name, new.venue_area, new.venue_phone, new.service_providers
            from public.wedding_vendor_packages where id = new.package_id for share;
    end if;
    return new;
end;
$$;

create or replace function public.start_wedding_manager_payment(
    p_profile jsonb, p_vendor_choices text[], p_food_requirements text,
    p_package_id uuid, p_package_version integer, p_request_id uuid
)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
    caller uuid := auth.uid();
    wedding_id_input text := p_profile ->> 'id';
    order_id uuid;
begin
    if not exists (select 1 from public.wedding_account_roles where user_id = caller and role = 'client') then
        raise exception 'Client role required' using errcode = '42501';
    end if;
    if p_package_id is null and coalesce(cardinality(p_vendor_choices), 0) = 0 then
        raise exception 'Select at least one vendor before requesting payment.' using errcode = 'P0001';
    end if;

    -- Serialize repeat submissions even before the wedding and plan rows exist.
    perform pg_advisory_xact_lock(hashtext(wedding_id_input));
    select package_order_id into order_id from public.wedding_manager_plans
        where wedding_id = wedding_id_input and owner_id = caller and payment_required_at is not null;
    if found then
        return order_id;
    end if;

    order_id := public.save_wedding_manager_plan(
        p_profile, p_vendor_choices, p_food_requirements,
        p_package_id, p_package_version, p_request_id
    );
    update public.wedding_manager_plans set payment_required_at = now()
        where wedding_id = wedding_id_input and owner_id = caller;
    return order_id;
end;
$$;

create or replace function public.get_wedding_manager_payment_status(p_wedding_id text)
returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare
    plan public.wedding_manager_plans%rowtype;
    booking public.wedding_package_orders%rowtype;
    verified numeric := 0;
    minimum_due numeric;
begin
    select * into plan from public.wedding_manager_plans
        where wedding_id = p_wedding_id and owner_id = auth.uid() and payment_required_at is not null
          and exists (select 1 from public.wedding_account_roles where user_id = auth.uid() and role = 'client');
    if not found then
        raise exception 'Wedding payment unavailable' using errcode = '42501';
    end if;
    select * into booking from public.wedding_package_orders
        where id = plan.package_order_id and client_id = auth.uid();
    if booking.id is not null then
        minimum_due := round(booking.price / 2, 2);
        select coalesce(sum(amount), 0) into verified
            from wedding_marketplace_private.order_payments
            where order_id = booking.id and status = 'verified';
    end if;
    return jsonb_build_object(
        'order', case when booking.id is not null then to_jsonb(booking) - 'vendor_id' - 'client_id' end,
        'dashboard_unlocked', coalesce(booking.status = 'confirmed' and verified >= minimum_due, false)
    );
end;
$$;

create or replace function public.list_wedding_individual_quote_requests()
returns jsonb language plpgsql stable security definer set search_path = ''
as $$
begin
    if not exists (select 1 from public.wedding_account_roles where user_id = auth.uid() and role = 'admin') then
        raise exception 'Admin role required' using errcode = '42501';
    end if;
    return jsonb_build_object(
        'requests', coalesce((
            select jsonb_agg(jsonb_build_object('id', plan.wedding_id,
                'client', concat_ws(' & ', profile.bride_name, profile.groom_name),
                'guests', profile.expected_guest_count,
                'event_date', (profile.wedding_date at time zone 'Asia/Dhaka')::date,
                'vendors', plan.vendor_choices)
                order by plan.payment_required_at)
            from public.wedding_manager_plans plan
            join public.wedding_profiles profile on profile.id = plan.wedding_id
            where plan.payment_required_at is not null and plan.package_order_id is null
        ), '[]'::jsonb),
        'coordinators', coalesce((
            select jsonb_agg(to_jsonb(vendor) order by vendor.name)
            from (
                select distinct on (p.vendor_id) p.vendor_id as id, p.business_name as name
                from public.wedding_vendor_packages p
                join public.wedding_account_roles r on r.user_id = p.vendor_id and r.role = 'vendor'
                where p.published
                order by p.vendor_id, p.created_at desc
            ) vendor
        ), '[]'::jsonb)
    );
end;
$$;

create or replace function public.set_wedding_individual_quote(
    p_wedding_id text, p_vendor_id uuid, p_total numeric
)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
    plan public.wedding_manager_plans%rowtype;
    profile public.wedding_profiles%rowtype;
    business text;
    requested_services text;
    order_id uuid := gen_random_uuid();
begin
    if not exists (select 1 from public.wedding_account_roles where user_id = auth.uid() and role = 'admin') then
        raise exception 'Admin role required' using errcode = '42501';
    end if;
    if p_total is null or p_total < 0.02 or p_total > 9999999999.99 or round(p_total, 2) <> p_total then
        raise exception 'Enter a valid agreed quote amount' using errcode = 'P0001';
    end if;
    select * into plan from public.wedding_manager_plans where wedding_id = p_wedding_id
        and payment_required_at is not null for update;
    if not found or plan.package_order_id is not null or jsonb_array_length(plan.vendor_choices) = 0 then
        raise exception 'This request is no longer awaiting a quote' using errcode = 'P0001';
    end if;
    select business_name into business from public.wedding_vendor_packages
        where vendor_id = p_vendor_id and published
          and wedding_marketplace_private.is_vendor(p_vendor_id)
        order by created_at desc limit 1;
    if not found then
        raise exception 'Choose an active coordinating vendor' using errcode = 'P0001';
    end if;
    select * into profile from public.wedding_profiles where id = plan.wedding_id;
    select string_agg(concat(initcap(choice ->> 'category'), ': ', choice ->> 'business_name',
        coalesce(' · ' || (choice ->> 'offer_title'), '')), E'\n')
        into requested_services from jsonb_array_elements(plan.vendor_choices) choice;
    insert into public.wedding_package_orders (
        id, client_id, vendor_id, client_name, business_name, package_title,
        package_description, price, event_date, notes, venue_name, venue_area, venue_phone
    ) values (
        order_id, plan.owner_id, p_vendor_id, concat_ws(' & ', profile.bride_name, profile.groom_name),
        business, 'Individual wedding services', requested_services, p_total,
        (profile.wedding_date at time zone 'Asia/Dhaka')::date,
        concat('Wedding ', profile.id, ' · Guests: ', profile.expected_guest_count),
        profile.venue_name, coalesce(profile.venue_location, ''), ''
    );
    update public.wedding_manager_plans set package_order_id = order_id where wedding_id = p_wedding_id;
    return order_id;
end;
$$;

revoke all on function public.start_wedding_manager_payment(jsonb, text[], text, uuid, integer, uuid),
    public.get_wedding_manager_payment_status(text), public.list_wedding_individual_quote_requests(),
    public.set_wedding_individual_quote(text, uuid, numeric) from public, anon, authenticated;
grant execute on function public.start_wedding_manager_payment(jsonb, text[], text, uuid, integer, uuid),
    public.get_wedding_manager_payment_status(text), public.list_wedding_individual_quote_requests(),
    public.set_wedding_individual_quote(text, uuid, numeric) to authenticated;

commit;

-- Apply after the Wedding marketplace, Sylhet directory and package template SQL.
begin;

alter table public.wedding_vendor_packages
    add column if not exists service_providers jsonb not null default '{}'::jsonb
        check (jsonb_typeof(service_providers) = 'object' and octet_length(service_providers::text) <= 2000);
alter table public.wedding_package_orders
    add column if not exists service_providers jsonb not null default '{}'::jsonb;
grant insert (service_providers), update (service_providers)
    on public.wedding_vendor_packages to authenticated;

create or replace function wedding_marketplace_private.snapshot_wedding_package_venue()
returns trigger language plpgsql set search_path = ''
as $$
begin
    select venue_name, venue_area, venue_phone, service_providers
        into new.venue_name, new.venue_area, new.venue_phone, new.service_providers
        from public.wedding_vendor_packages where id = new.package_id for share;
    return new;
end;
$$;

create table if not exists public.wedding_manager_plans (
    wedding_id text primary key references public.wedding_profiles(id) on delete cascade,
    owner_id uuid not null references auth.users(id) on delete cascade,
    vendor_choices jsonb not null,
    food_requirements text not null default '',
    package_snapshot jsonb,
    package_order_id uuid unique references public.wedding_package_orders(id)
);
alter table public.wedding_manager_plans enable row level security;
revoke all on public.wedding_manager_plans from public, anon, authenticated;
grant select on public.wedding_manager_plans to authenticated;
drop policy if exists "Read own Wedding Manager plan" on public.wedding_manager_plans;
create policy "Read own Wedding Manager plan" on public.wedding_manager_plans
    for select to authenticated using (owner_id = (select auth.uid()));

create or replace function public.save_wedding_manager_plan(
    p_profile jsonb, p_vendor_choices text[], p_food_requirements text,
    p_package_id uuid, p_package_version integer, p_request_id uuid
)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
    caller uuid := auth.uid();
    profile public.wedding_profiles%rowtype;
    existing public.wedding_manager_plans%rowtype;
    package public.wedding_vendor_packages%rowtype;
    selected_vendors jsonb;
    saved_package jsonb;
    request_id uuid;
    guest_limit integer;
    required_choices integer;
begin
    if not exists (select 1 from public.wedding_account_roles where user_id = caller and role = 'client') then
        raise exception 'Client role required' using errcode = '42501';
    end if;
    profile := jsonb_populate_record(null::public.wedding_profiles, p_profile);
    if profile.id is null or profile.id !~ '^WED-[A-Za-z0-9-]{1,80}$' or
       profile.expected_guest_count is null or profile.expected_guest_count < 1 or
       char_length(coalesce(p_food_requirements, '')) > 1000 or
       cardinality(p_vendor_choices) > 12 then
        raise exception 'Invalid wedding plan' using errcode = '22023';
    end if;

    select count(distinct choice) into required_choices from unnest(p_vendor_choices) as choice;
    select coalesce(jsonb_agg(to_jsonb(directory) order by directory.category, directory.vendor_key), '[]'::jsonb)
        into selected_vendors from public.wedding_vendor_directory as directory
        where concat(directory.category, ':', directory.vendor_key) = any(p_vendor_choices);
    if jsonb_array_length(selected_vendors) <> required_choices then
        raise exception 'A vendor listing changed. Review the directory and try again.' using errcode = 'P0001';
    end if;

    -- This upsert also locks the wedding row for any simultaneous submission.
    insert into public.wedding_profiles as saved (
        id, user_id, bride_name, groom_name, bride_phone, groom_phone, wedding_date,
        wedding_time, wedding_type, expected_guest_count, description, bride_photo_url,
        groom_photo_url, cover_photo_url, venue_name, venue_location, total_planned_budget, is_confirmed
    ) values (
        profile.id, caller, profile.bride_name, profile.groom_name, profile.bride_phone,
        profile.groom_phone, profile.wedding_date, profile.wedding_time, profile.wedding_type,
        profile.expected_guest_count, profile.description, profile.bride_photo_url,
        profile.groom_photo_url, profile.cover_photo_url, profile.venue_name,
        profile.venue_location, profile.total_planned_budget, true
    )
    on conflict (id) do update set
        bride_name = excluded.bride_name, groom_name = excluded.groom_name,
        bride_phone = excluded.bride_phone, groom_phone = excluded.groom_phone,
        wedding_date = excluded.wedding_date, wedding_time = excluded.wedding_time,
        wedding_type = excluded.wedding_type, expected_guest_count = excluded.expected_guest_count,
        description = excluded.description, bride_photo_url = excluded.bride_photo_url,
        groom_photo_url = excluded.groom_photo_url, cover_photo_url = excluded.cover_photo_url,
        venue_name = excluded.venue_name, venue_location = excluded.venue_location,
        total_planned_budget = excluded.total_planned_budget, is_confirmed = true
    where saved.user_id = caller;
    if not found then
        raise exception 'Wedding plan unavailable' using errcode = '42501';
    end if;

    insert into public.guests (
        id, wedding_id, name, phone, email, group_family,
        number_of_guests, is_invited, rsvp_status
    )
    select guest.id, profile.id, guest.name, guest.phone, guest.email, guest.group_family,
           guest.number_of_guests, guest.is_invited, guest.rsvp_status
    from jsonb_to_recordset(coalesce(p_profile -> 'guests', '[]'::jsonb)) as guest(
        id text, name text, phone text, email text, group_family text,
        number_of_guests integer, is_invited boolean, rsvp_status text
    )
    on conflict (id) do nothing;

    select * into existing from public.wedding_manager_plans where wedding_id = profile.id;
    if existing.package_order_id is not null then
        if existing.owner_id <> caller or
           (existing.package_snapshot ->> 'id')::uuid is distinct from p_package_id or
           not exists (select 1 from public.wedding_package_orders
                where id = existing.package_order_id
                  and event_date = (profile.wedding_date at time zone 'Asia/Dhaka')::date) then
            raise exception 'The requested package and booking date are already recorded.' using errcode = 'P0001';
        end if;
        request_id := existing.package_order_id;
        saved_package := existing.package_snapshot;
    elsif p_package_id is not null then
        select * into package from public.wedding_vendor_packages where id = p_package_id for share;
        guest_limit := case package.template_key
            when 'essentials' then 150 when 'signature' then 250 when 'grand' then 300 end;
        if profile.expected_guest_count > guest_limit then
            raise exception 'This package cannot cover the planned guest count.' using errcode = 'P0001';
        end if;
        request_id := public.place_wedding_package_order(
            p_request_id, p_package_id, p_package_version,
            (profile.wedding_date at time zone 'Asia/Dhaka')::date,
            concat('Wedding ', profile.id, ' · Guests: ', profile.expected_guest_count)
        );
        saved_package := to_jsonb(package) - 'vendor_id';
    end if;

    insert into public.wedding_manager_plans as plan (
        wedding_id, owner_id, vendor_choices, food_requirements, package_snapshot, package_order_id
    ) values (
        profile.id, caller, selected_vendors, coalesce(p_food_requirements, ''), saved_package, request_id
    )
    on conflict (wedding_id) do update set
        vendor_choices = excluded.vendor_choices, food_requirements = excluded.food_requirements,
        package_snapshot = excluded.package_snapshot, package_order_id = excluded.package_order_id
    where plan.owner_id = caller;
    if not found then
        raise exception 'Wedding plan unavailable' using errcode = '42501';
    end if;
    return request_id;
end;
$$;
revoke all on function public.save_wedding_manager_plan(jsonb, text[], text, uuid, integer, uuid)
    from public, anon, authenticated;
grant execute on function public.save_wedding_manager_plan(jsonb, text[], text, uuid, integer, uuid)
    to authenticated;

commit;

-- Run after supabase_wedding_account_roles_migration.sql.
begin;

create table if not exists public.wedding_vendor_packages (
    id uuid primary key,
    vendor_id uuid not null default auth.uid() references auth.users(id),
    business_name text not null check (char_length(btrim(business_name)) between 1 and 100),
    title text not null check (char_length(btrim(title)) between 1 and 100),
    description text not null check (char_length(btrim(description)) between 1 and 1500),
    price numeric(12,2) not null check (price > 0 and price <= 9999999999.99),
    published boolean not null default true,
    version integer not null default 1,
    created_at timestamptz not null default now()
);

create table if not exists public.wedding_package_orders (
    id uuid primary key,
    package_id uuid not null references public.wedding_vendor_packages(id),
    client_id uuid not null references auth.users(id),
    vendor_id uuid not null references auth.users(id),
    client_name text not null,
    business_name text not null,
    package_title text not null,
    package_description text not null,
    price numeric(12,2) not null check (price > 0 and price <= 9999999999.99),
    event_date date not null,
    notes text not null default '' check (char_length(notes) <= 1000),
    status text not null default 'pending' check (status in ('pending', 'confirmed')),
    created_at timestamptz not null default now(),
    confirmed_at timestamptz,
    check ((status = 'confirmed') = (confirmed_at is not null))
);

create index if not exists wedding_packages_vendor_idx
    on public.wedding_vendor_packages (vendor_id, created_at desc);
create index if not exists wedding_packages_catalog_idx
    on public.wedding_vendor_packages (created_at desc) where published;
create index if not exists wedding_orders_client_idx
    on public.wedding_package_orders (client_id, created_at desc);
create index if not exists wedding_orders_vendor_idx
    on public.wedding_package_orders (vendor_id, created_at desc);
create index if not exists wedding_orders_confirmed_idx
    on public.wedding_package_orders (confirmed_at desc) where status = 'confirmed';

alter table public.wedding_vendor_packages enable row level security;
alter table public.wedding_package_orders enable row level security;
revoke all on public.wedding_vendor_packages, public.wedding_package_orders
    from public, anon, authenticated;
grant select on public.wedding_vendor_packages, public.wedding_package_orders to authenticated;
grant insert (id, business_name, title, description, price, published)
    on public.wedding_vendor_packages to authenticated;
grant update (business_name, title, description, price, published)
    on public.wedding_vendor_packages to authenticated;

create schema if not exists wedding_marketplace_private;
revoke all on schema wedding_marketplace_private from public, anon, authenticated;
grant usage on schema wedding_marketplace_private to authenticated;

create or replace function wedding_marketplace_private.is_vendor(p_user_id uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
    select exists (
        select 1 from public.wedding_account_roles
        where user_id = p_user_id and role = 'vendor'
    );
$$;
revoke all on function wedding_marketplace_private.is_vendor(uuid) from public, anon, authenticated;
grant execute on function wedding_marketplace_private.is_vendor(uuid) to authenticated;

drop policy if exists "Read wedding packages" on public.wedding_vendor_packages;
create policy "Read wedding packages" on public.wedding_vendor_packages
    for select to authenticated using (
        (vendor_id = (select auth.uid()) and
         (select role from public.wedding_account_roles where user_id = (select auth.uid())) = 'vendor')
        or (published and wedding_marketplace_private.is_vendor(vendor_id) and
            (select role from public.wedding_account_roles where user_id = (select auth.uid())) = 'client')
    );

drop policy if exists "Publish own wedding packages" on public.wedding_vendor_packages;
create policy "Publish own wedding packages" on public.wedding_vendor_packages
    for insert to authenticated with check (
        vendor_id = (select auth.uid()) and
        (select role from public.wedding_account_roles where user_id = (select auth.uid())) = 'vendor'
    );

drop policy if exists "Edit own wedding packages" on public.wedding_vendor_packages;
create policy "Edit own wedding packages" on public.wedding_vendor_packages
    for update to authenticated using (
        vendor_id = (select auth.uid()) and
        (select role from public.wedding_account_roles where user_id = (select auth.uid())) = 'vendor'
    ) with check (
        vendor_id = (select auth.uid()) and
        (select role from public.wedding_account_roles where user_id = (select auth.uid())) = 'vendor'
    );

drop policy if exists "Read wedding orders by role" on public.wedding_package_orders;
create policy "Read wedding orders by role" on public.wedding_package_orders
    for select to authenticated using (
        case (select role from public.wedding_account_roles where user_id = (select auth.uid()))
            when 'client' then client_id = (select auth.uid())
            when 'vendor' then vendor_id = (select auth.uid())
            when 'admin' then status = 'confirmed'
            else false
        end
    );

create or replace function wedding_marketplace_private.increment_package_version()
returns trigger language plpgsql set search_path = ''
as $$
begin
    new.version := old.version + 1;
    return new;
end;
$$;
revoke all on function wedding_marketplace_private.increment_package_version() from public, anon, authenticated;
drop trigger if exists wedding_package_version on public.wedding_vendor_packages;
create trigger wedding_package_version before update on public.wedding_vendor_packages
    for each row execute function wedding_marketplace_private.increment_package_version();

-- Orders have no direct client write grants. Only these checked operations
-- can set ownership, snapshot a price or confirm an order.
create or replace function public.place_wedding_package_order(
    p_request_id uuid, p_package_id uuid, p_package_version integer,
    p_event_date date, p_notes text
)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
    caller uuid := auth.uid();
    package public.wedding_vendor_packages%rowtype;
    saved public.wedding_package_orders%rowtype;
    order_notes text := btrim(coalesce(p_notes, ''));
begin
    if not exists (select 1 from public.wedding_account_roles where user_id = caller and role = 'client') then
        raise exception 'Client role required' using errcode = '42501';
    end if;
    if p_request_id is null or p_package_id is null or p_package_version is null or
       p_event_date is null or char_length(order_notes) > 1000 then
        raise exception 'Invalid wedding order details' using errcode = '22023';
    end if;

    select * into saved from public.wedding_package_orders
        where id = p_request_id and client_id = caller;
    if not found then
        if p_event_date < (now() at time zone 'Asia/Dhaka')::date then
            raise exception 'Choose today or a later event date' using errcode = '22023';
        end if;
        select * into package from public.wedding_vendor_packages
            where id = p_package_id and published for share;
        if not found or not wedding_marketplace_private.is_vendor(package.vendor_id) then
            raise exception 'This package is no longer available' using errcode = 'P0001';
        end if;
        if package.version <> p_package_version then
            raise exception 'This package changed. Refresh the catalog before ordering' using errcode = 'P0001';
        end if;
        insert into public.wedding_package_orders
            (id, package_id, client_id, vendor_id, client_name, business_name, package_title,
             package_description, price, event_date, notes)
        values
            (p_request_id, package.id, caller, package.vendor_id,
             coalesce((
                 select nullif(left(btrim(raw_user_meta_data ->> 'full_name'), 100), '')
                 from auth.users where id = caller
             ), 'Client'), package.business_name,
             package.title, package.description, package.price, p_event_date, order_notes)
        on conflict (id) do nothing;
        select * into saved from public.wedding_package_orders
            where id = p_request_id and client_id = caller;
    end if;
    if saved.id is null or saved.package_id <> p_package_id or
       saved.event_date <> p_event_date or saved.notes <> order_notes then
        raise exception 'Order reference already used' using errcode = '22023';
    end if;
    return saved.id;
end;
$$;

create or replace function public.confirm_wedding_package_order(p_order_id uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
    caller uuid := auth.uid();
begin
    if not wedding_marketplace_private.is_vendor(caller) then
        raise exception 'Vendor role required' using errcode = '42501';
    end if;
    update public.wedding_package_orders
        set status = 'confirmed', confirmed_at = now()
        where id = p_order_id and vendor_id = caller and status = 'pending';
    if not found and not exists (
        select 1 from public.wedding_package_orders
        where id = p_order_id and vendor_id = caller and status = 'confirmed'
    ) then
        raise exception 'Order unavailable' using errcode = '42501';
    end if;
    return p_order_id;
end;
$$;

revoke all on function public.place_wedding_package_order(uuid, uuid, integer, date, text)
    from public, anon, authenticated;
grant execute on function public.place_wedding_package_order(uuid, uuid, integer, date, text)
    to authenticated;
revoke all on function public.confirm_wedding_package_order(uuid) from public, anon, authenticated;
grant execute on function public.confirm_wedding_package_order(uuid) to authenticated;

commit;

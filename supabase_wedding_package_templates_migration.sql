-- Run after supabase_wedding_marketplace_migration.sql.
-- Run the Sylhet directory SQL to populate the venue picker.
begin;

alter table public.wedding_vendor_packages
    add column if not exists template_key text
        check (template_key in ('essentials', 'signature', 'grand')),
    add column if not exists venue_name text
        check (char_length(btrim(venue_name)) between 1 and 120),
    add column if not exists venue_area text
        check (char_length(btrim(venue_area)) between 1 and 160),
    add column if not exists venue_phone text
        check (
            venue_phone ~ '^\+?[0-9() -]{7,32}$' and
            char_length(regexp_replace(venue_phone, '[^0-9]', '', 'g')) between 7 and 15
        );

alter table public.wedding_vendor_packages
    drop constraint if exists wedding_template_venue_required,
    add constraint wedding_template_venue_required check (
        (template_key is null and venue_name is null and venue_area is null and venue_phone is null)
        or (template_key is not null and venue_name is not null and venue_area is not null and venue_phone is not null)
    );

create unique index if not exists wedding_packages_vendor_template_idx
    on public.wedding_vendor_packages(vendor_id, template_key)
    where template_key is not null;

grant insert (template_key, venue_name, venue_area, venue_phone),
      update (venue_name, venue_area, venue_phone)
    on public.wedding_vendor_packages to authenticated;

drop policy if exists "Admin reads wedding packages" on public.wedding_vendor_packages;
create policy "Admin reads wedding packages" on public.wedding_vendor_packages
    for select to authenticated using (
        (select role from public.wedding_account_roles where user_id = (select auth.uid())) = 'admin'
    );

create or replace function wedding_marketplace_private.keep_wedding_template_inclusions()
returns trigger language plpgsql set search_path = ''
as $$
begin
    if old.template_key is not null and (
        new.title is distinct from old.title or new.description is distinct from old.description
    ) then
        raise exception 'Recommended package inclusions cannot be edited' using errcode = '23514';
    end if;
    return new;
end;
$$;
revoke all on function wedding_marketplace_private.keep_wedding_template_inclusions()
    from public, anon, authenticated;
drop trigger if exists keep_wedding_template_inclusions on public.wedding_vendor_packages;
create trigger keep_wedding_template_inclusions before update on public.wedding_vendor_packages
    for each row execute function wedding_marketplace_private.keep_wedding_template_inclusions();

alter table public.wedding_package_orders
    add column if not exists venue_name text,
    add column if not exists venue_area text,
    add column if not exists venue_phone text;

-- The existing order RPC locks the selected package and checks its version.
-- Capture the venue from that same row so future edits do not change orders.
create or replace function wedding_marketplace_private.snapshot_wedding_package_venue()
returns trigger language plpgsql set search_path = ''
as $$
begin
    select venue_name, venue_area, venue_phone
        into new.venue_name, new.venue_area, new.venue_phone
        from public.wedding_vendor_packages where id = new.package_id for share;
    return new;
end;
$$;
revoke all on function wedding_marketplace_private.snapshot_wedding_package_venue()
    from public, anon, authenticated;
drop trigger if exists snapshot_wedding_package_venue on public.wedding_package_orders;
create trigger snapshot_wedding_package_venue before insert on public.wedding_package_orders
    for each row execute function wedding_marketplace_private.snapshot_wedding_package_venue();

commit;

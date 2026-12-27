-- Apply after supabase_wedding_manager_catalog_migration.sql.
begin;

alter table public.wedding_vendor_directory
    add column if not exists photo_url text check (photo_url like 'https://%'),
    add column if not exists photo_source_url text check (photo_source_url like 'https://%'),
    add column if not exists offer_title text,
    add column if not exists additional_offering boolean not null default false;

alter table public.wedding_vendor_packages
    add column if not exists budget_tier text check (budget_tier in ('low', 'medium', 'high')),
    add column if not exists included_categories text[] not null default '{}'
        check (included_categories <@ array['decoration', 'catering', 'photography']::text[]
            and array_position(included_categories, null) is null);

grant insert (budget_tier, included_categories), update (budget_tier, included_categories)
    on public.wedding_vendor_packages to authenticated;

update public.wedding_vendor_directory as directory
set offer_title = offers.title
from (values
    ('panorama-rooftop', 'catering', 'Royal Kacchi Special'),
    ('wedding-tales', 'photography', 'Standard Bride Side Wedding')
) as offers(vendor_key, category, title)
where (directory.vendor_key, directory.category) = (offers.vendor_key, offers.category);

-- Distinct directory IDs let Wedding Manager save and price the chosen offer
-- while grouping all options under the same business card.
insert into public.wedding_vendor_directory (
    vendor_key, category, business_name, location, description, phone,
    source_url, source_type, contact_source_url, checked_on, price_bdt,
    price_basis, price_scope, offer_title, additional_offering
)
select
    base.vendor_key || '-' || offer.slug, base.category, base.business_name,
    base.location, base.description, base.phone, base.source_url, base.source_type,
    base.contact_source_url, base.checked_on, offer.price_bdt, 'published',
    offer.scope, offer.title, true
from public.wedding_vendor_directory as base
join (values
    ('panorama-rooftop', 'catering', 'family-feast', 730, 'Premium Family Feast', 'Party menu per guest'),
    ('panorama-rooftop', 'catering', 'royal-signature', 860, 'Royal Signature Package', 'Party menu per guest'),
    ('wedding-tales', 'photography', 'groom-side', 15000, 'Standard Groom Side Wedding', 'One wedding event, nine hours of coverage'),
    ('wedding-tales', 'photography', 'bride-holud-wedding', 23000, 'Bride Side Holud and Wedding', 'Holud night and wedding day')
) as offer(vendor_key, category, slug, price_bdt, title, scope)
on (base.vendor_key, base.category) = (offer.vendor_key, offer.category)
on conflict (vendor_key, category) do update set
    business_name = excluded.business_name,
    location = excluded.location,
    description = excluded.description,
    phone = excluded.phone,
    source_url = excluded.source_url,
    source_type = excluded.source_type,
    contact_source_url = excluded.contact_source_url,
    checked_on = excluded.checked_on,
    price_bdt = excluded.price_bdt,
    price_basis = excluded.price_basis,
    price_scope = excluded.price_scope,
    offer_title = excluded.offer_title,
    additional_offering = true;

-- Only direct image URLs that responded as images are seeded. Keep a separate
-- source page so the business attribution is available with the photo.
update public.wedding_vendor_directory as directory
set photo_url = images.photo, photo_source_url = images.source
from (values
    ('grand-palace-sylhet', 'venue',
     'https://grandpalacebd.com/wp-content/uploads/2024/11/banquet-sylhet-02.jpg',
     'https://grandpalacebd.com/grand-palace-hotel-sylhet/banquet-conference-sylhet/'),
    ('grand-sylhet', 'venue',
     'https://media.licdn.com/dms/image/v2/C4E22AQH-nMM_ZrD5sw/feedshare-image-high-res/feedshare-image-high-res/0/1658162885291?e=2147483647&v=beta&t=AnF4Z_h2HUP-JVvradYohCXmF8Q9qMMWsYsnDSOHMlY',
     'https://www.linkedin.com/posts/grandsylhet_grand-sylhet-hotel-activity-6954839233740079106-oblj'),
    ('khans-palace', 'venue',
     'https://kpchbd.com/assets/dist/about/image/6385dbef765b8.png',
     'https://kpchbd.com/web-social-events'),
    ('khans-palace', 'catering',
     'https://kpchbd.com/assets/dist/about/image/6385dbe9da2af.png',
     'https://kpchbd.com/web-social-catering'),
    ('panorama-rooftop', 'catering',
     'https://www.panoramarooftopsylhet.com/wp-content/uploads/2025/06/1751036148387.jpg',
     'https://www.panoramarooftopsylhet.com/'),
    ('trope-events', 'decoration',
     'https://www.tropevents.com/_next/static/media/001-124.08316daf.jpg',
     'https://www.tropevents.com/'),
    ('kashful-event-management', 'photography',
     'https://kashful-eventmanagement.odoo.com/web/image/2606-5a56b948/DSC02117%20copy.jpg',
     'https://kashful-eventmanagement.odoo.com/fariha-samsul-the-beginning-of-forever'),
    ('wedding-story', 'photography',
     'https://www.weddingstory.com.bd/img/about/about-main-1.jpg',
     'https://www.weddingstory.com.bd/about.html')
) as images(vendor_key, category, photo, source)
where directory.category = images.category and (
    directory.vendor_key = images.vendor_key or (
        directory.additional_offering and starts_with(directory.vendor_key, images.vendor_key || '-')
    )
);

-- The save RPC writes the plan, wedding and optional market order in one
-- transaction. Reject an over-budget plan using the same directory and
-- package snapshots that the RPC is about to store.
create or replace function wedding_marketplace_private.check_wedding_manager_budget()
returns trigger language plpgsql set search_path = ''
as $$
declare
    guest_count integer;
    budget numeric;
    estimate numeric;
    covered_categories text[];
begin
    select expected_guest_count, total_planned_budget
        into guest_count, budget from public.wedding_profiles where id = new.wedding_id;
    if budget is null or budget < 0 then
        raise exception 'Enter a valid wedding budget.' using errcode = 'P0001';
    end if;
    if budget = 0 then
        return new;
    end if;

    if new.package_snapshot ->> 'template_key' is not null then
        covered_categories := array['venue', 'decoration', 'catering', 'photography'];
    else
        select array(select jsonb_array_elements_text(
            coalesce(new.package_snapshot -> 'included_categories', '[]'::jsonb)
        )) into covered_categories;
    end if;

    select coalesce(sum((choice ->> 'price_bdt')::numeric *
            case when choice ->> 'category' = 'catering' then guest_count else 1 end), 0)
        into estimate
        from jsonb_array_elements(new.vendor_choices) as choice
        where not ((choice ->> 'category') = any(covered_categories));
    estimate := estimate + coalesce((new.package_snapshot ->> 'price')::numeric, 0);
    if estimate > budget then
        raise exception 'This plan is over budget. Review your selections or change your budget limit.'
            using errcode = 'P0001';
    end if;
    return new;
end;
$$;

revoke all on function wedding_marketplace_private.check_wedding_manager_budget()
    from public, anon, authenticated;
drop trigger if exists check_wedding_manager_budget on public.wedding_manager_plans;
create trigger check_wedding_manager_budget before insert or update on public.wedding_manager_plans
    for each row execute function wedding_marketplace_private.check_wedding_manager_budget();

commit;

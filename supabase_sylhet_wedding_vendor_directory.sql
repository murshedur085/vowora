-- Publicly sourced contacts and planning figures, checked on 2026-12-26.
-- Running this file again refreshes the same listings without duplicating them.
begin;

create table if not exists public.wedding_vendor_directory (
    vendor_key text not null,
    category text not null check (category in ('venue', 'catering', 'decoration', 'photography')),
    business_name text not null,
    location text not null,
    description text not null,
    phone text not null check (phone ~ '^\+880[0-9]{10}$'),
    source_url text not null check (source_url like 'https://%'),
    source_type text not null check (source_type in ('official', 'business_profile', 'directory_mirror')),
    contact_source_url text check (contact_source_url like 'https://%'),
    checked_on date not null,
    price_bdt integer not null check (price_bdt > 0),
    price_basis text not null check (price_basis in ('published', 'estimate')),
    price_scope text not null,
    primary key (vendor_key, category)
);

alter table public.wedding_vendor_directory enable row level security;
revoke all on public.wedding_vendor_directory from public, anon, authenticated;
grant select on public.wedding_vendor_directory to authenticated;
drop policy if exists "Read Wedding vendor directory" on public.wedding_vendor_directory;
create policy "Read Wedding vendor directory" on public.wedding_vendor_directory
    for select to authenticated using ((select auth.uid()) is not null);

insert into public.wedding_vendor_directory (
    vendor_key, category, business_name, location, description, phone,
    source_url, source_type, contact_source_url, checked_on, price_bdt, price_basis, price_scope
) values
    ('grand-palace-sylhet', 'venue', 'Grand Palace Hotel Sylhet', 'Jallarpar Road, Sylhet',
     'Level 2 banquet hall for wedding receptions. The hotel lists seating for more than 300 guests.',
     '+8801713558866', 'https://grandpalacebd.com/grand-palace-hotel-sylhet/banquet-conference-sylhet/',
     'official', null, '2026-12-26', 65000, 'estimate', 'Hall budget for one event, before food'),
    ('grand-sylhet', 'venue', 'Grand Sylhet Hotel & Resort', 'Boroshala, Airport Road, Sylhet Sadar',
     'Hotel wedding events and customized menus. Ask the hotel about capacity and the current event offer.',
     '+8801321201600', 'https://www.linkedin.com/posts/grandsylhet_grand-sylhet-hotel-activity-6954839233740079106-oblj',
     'business_profile', 'https://grandsylhet.book-onlinenow.net/mobile/index.aspx?Page=15&cur=KWD',
     '2026-12-26', 85000, 'estimate', 'Venue budget for one event, before food'),
    ('khans-palace', 'venue', 'Khan''s Palace Convention Hall', '19 Doyel, Subidbazar, Sylhet',
     'Convention hall that accepts bookings for weddings, receptions and other social events.',
     '+8801730591391', 'https://kpchbd.com/web-social-events',
     'official', null, '2026-12-26', 75000, 'estimate', 'Hall budget for one event, before food'),
    ('khans-palace', 'catering', 'Khan''s Palace Convention Hall', '19 Doyel, Subidbazar, Sylhet',
     'Outside catering for social events. The provider lists Sylhet among its service areas.',
     '+8801730591391', 'https://kpchbd.com/web-social-catering',
     'official', null, '2026-12-26', 650, 'estimate', 'Per guest for one meal'),
    ('panorama-rooftop', 'catering', 'Panorama Rooftop Restaurant & Party Centre',
     'Level 9, Akthar Shopping City, Modina Market, Sylhet',
     'Publishes party menus for events, including a Kacchi menu described for weddings and walima.',
     '+8801813474747', 'https://www.panoramarooftopsylhet.com/party-menu/',
     'official', 'https://www.panoramarooftopsylhet.com/panorama-events-maker/',
     '2026-12-26', 920, 'published', 'Per guest, Royal Kacchi Special'),
    ('eventos', 'catering', 'Eventos', 'West World Shopping City, Zindabazar, Sylhet',
     'Advertises event catering alongside wedding planning and coordination.',
     '+8801936859399', 'https://www.evepla.com/BD/Sylhet/2016263898470894/Eventos',
     'directory_mirror', null, '2026-12-26', 600, 'estimate', 'Per guest for one meal'),
    ('eventos', 'decoration', 'Eventos', 'West World Shopping City, Zindabazar, Sylhet',
     'Shows wedding and holud projects and advertises event décor and planning.',
     '+8801936859399', 'https://www.evepla.com/BD/Sylhet/2016263898470894/Eventos',
     'directory_mirror', null, '2026-12-26', 45000, 'estimate', 'Stage and entrance budget for one event'),
    ('sajai', 'decoration', 'Sajai - সাজাই', 'West World Shopping City, Zindabazar, Sylhet',
     'Advertises wedding stage, entrance, lighting and photo booth decoration.',
     '+8801752437188', 'https://www.evepla.com/BD/Sylhet/107932198808564/Sajai---%E0%A6%B8%E0%A6%BE%E0%A6%9C%E0%A6%BE%E0%A6%87',
     'directory_mirror', null, '2026-12-26', 30000, 'estimate', 'Stage and entrance budget for one event'),
    ('trope-events', 'decoration', 'Trope Events', 'Block B, Kumarpara, Sylhet',
     'Offers wedding stage design, floral styling and event coordination.',
     '+8801911919534', 'https://www.tropevents.com/services',
     'official', null, '2026-12-26', 65000, 'estimate', 'Stage and floral styling budget for one event'),
    ('kashful-event-management', 'photography', 'Kashful Event Management', 'Sylhet',
     'Offers wedding and reception photography, cinematography and couple shoots.',
     '+8801712903640', 'https://kashful-eventmanagement.odoo.com/',
     'official', null, '2026-12-26', 18000, 'estimate', 'Photography and video budget for one event'),
    ('wedding-story', 'photography', 'Wedding Story', 'Level 7, Blue Water Shopping City, Sylhet',
     'Sylhet studio offering wedding photography and event films.',
     '+8801710461444', 'https://www.weddingstory.com.bd/about.html',
     'official', null, '2026-12-26', 25000, 'estimate', 'Photography and video budget for one event'),
    ('wedding-tales', 'photography', 'Wedding Tales', 'Serves Sylhet and Moulvibazar',
     'Portfolio lists a bride-side wedding package with eight hours of photo and video coverage.',
     '+8801718223773', 'https://framewed.com/p/wedding-tales',
     'business_profile', null, '2026-12-26', 13000, 'published', 'One event, Standard Bride Side Wedding')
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
    price_scope = excluded.price_scope;

commit;

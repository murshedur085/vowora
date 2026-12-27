-- Apply in the Supabase SQL Editor. Safe to rerun. Existing accounts start
-- as clients unless already assigned a role in this table.
begin;

create table if not exists public.wedding_account_roles (
    user_id uuid primary key references auth.users(id) on delete cascade,
    role text not null default 'client' check (role in ('client', 'vendor', 'admin'))
);

alter table public.wedding_account_roles enable row level security;
revoke all on table public.wedding_account_roles from public, anon, authenticated;
grant select on table public.wedding_account_roles to authenticated;

drop policy if exists "Read own Wedding account role" on public.wedding_account_roles;
create policy "Read own Wedding account role"
    on public.wedding_account_roles for select to authenticated
    using (user_id = (select auth.uid()));

create or replace function public.create_wedding_account_role()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
    insert into public.wedding_account_roles (user_id, role)
    values (
        new.id,
        case when new.raw_user_meta_data ->> 'wedding_signup_role' = 'vendor'
             then 'vendor' else 'client' end
    )
    on conflict (user_id) do nothing;
    return new;
end;
$$;

revoke all on function public.create_wedding_account_role() from public, anon, authenticated;

drop trigger if exists on_auth_user_created_wedding_role on auth.users;
create trigger on_auth_user_created_wedding_role
    after insert on auth.users
    for each row execute function public.create_wedding_account_role();

-- Do not import user-editable Auth metadata or legacy profile roles.
insert into public.wedding_account_roles (user_id)
select id from auth.users
on conflict (user_id) do nothing;

create or replace function public.wedding_admin_account_counts()
returns table (clients bigint, vendors bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
    if not exists (
        select 1
        from public.wedding_account_roles
        where user_id = (select auth.uid()) and role = 'admin'
    ) then
        raise exception 'Wedding administrator role required' using errcode = '42501';
    end if;

    return query
    select count(*) filter (where role = 'client'),
           count(*) filter (where role = 'vendor')
    from public.wedding_account_roles;
end;
$$;

revoke all on function public.wedding_admin_account_counts() from public, anon, authenticated;
grant execute on function public.wedding_admin_account_counts() to authenticated;

commit;

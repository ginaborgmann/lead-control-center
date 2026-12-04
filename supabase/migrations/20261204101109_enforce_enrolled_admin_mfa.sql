create or replace function gb_internal.mfa_satisfied()
returns boolean language sql stable security definer set search_path=''
as $$
 select (select auth.uid()) is not null and (
   (select auth.jwt())->>'aal'='aal2'
   or not exists(select 1 from auth.mfa_factors where user_id=(select auth.uid()) and status='verified')
 );
$$;
revoke all on function gb_internal.mfa_satisfied() from public, anon;
grant usage on schema gb_internal to authenticated;
grant execute on function gb_internal.mfa_satisfied() to authenticated;
create or replace function public.is_app_admin()
returns boolean language sql stable set search_path=''
as $$
select exists(select 1 from public.app_admins where user_id=(select auth.uid()))
and (select gb_internal.mfa_satisfied())
and exists (
 select 1 from jsonb_array_elements(coalesce((select auth.jwt())->'amr','[]'::jsonb)) entry
 where entry->>'method'='password'
 and case when entry->>'timestamp' ~ '^[0-9]+$'
 then (entry->>'timestamp')::numeric > extract(epoch from now())-14400
      and (entry->>'timestamp')::numeric <= extract(epoch from now())+60
 else false end
);
$$;
revoke all on function public.is_app_admin() from public,anon;
grant execute on function public.is_app_admin() to authenticated;
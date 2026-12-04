create or replace function public.is_app_admin()
returns boolean language sql stable security invoker set search_path=''
as $$
select exists(select 1 from public.app_admins where user_id=(select auth.uid()))
and exists (
 select 1 from jsonb_array_elements(coalesce((select auth.jwt())->'amr','[]'::jsonb)) entry
 where entry->>'method'='password'
 and case when entry->>'timestamp' ~ '^[0-9]+$'
 then (entry->>'timestamp')::numeric > extract(epoch from now())-14400
      and (entry->>'timestamp')::numeric <= extract(epoch from now())+60
 else false end
);
$$;
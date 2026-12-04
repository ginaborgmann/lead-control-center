create function public.secure_assignment_input()
returns trigger language plpgsql security invoker set search_path=''
as $$
declare lead_status text; expected_supplier uuid;
begin
  select status into lead_status from public.leads where id=new.lead_id for update;
  if not found or lead_status <> 'new' then
    raise exception 'Dieser Lead ist bereits zugewiesen oder nicht verfügbar.';
  end if;
  if current_user <> 'service_role' then
    new.assigned_by := auth.uid();
    new.assigned_at := now();
  end if;
  if new.order_id is not null then
    select supplier_id into expected_supplier from public.lead_orders
      where id=new.order_id and partner_id=new.partner_id for share;
    if not found then raise exception 'Die Bestellung gehört nicht zum ausgewählten Berater.'; end if;
    if new.supplier_id is not null and new.supplier_id is distinct from expected_supplier then
      raise exception 'Leadquelle und Bestellung passen nicht zusammen.';
    end if;
    new.supplier_id := expected_supplier;
  end if;
  return new;
end;
$$;
revoke execute on function public.secure_assignment_input() from public,anon,authenticated;
create trigger assignment_input_guard before insert on public.lead_assignments
for each row execute function public.secure_assignment_input();
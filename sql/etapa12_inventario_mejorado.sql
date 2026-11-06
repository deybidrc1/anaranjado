-- ETAPA 12: ejecutar DESPUÉS de etapa11_inventario_contactos_tostion.sql.
-- Respalda la base de datos antes de aplicar cambios en producción.
-- Ajuste exacto atómico: evita sobrescribir ventas simultáneas y registra auditoría.
create or replace function public.establecer_inventario(p_area text,p_id bigint,p_cantidad integer,p_motivo text)
returns void language plpgsql security definer set search_path='' as $$
declare v_anterior integer; v_nombre text; v_cambio integer;
begin
 if public.my_role() not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 if p_cantidad is null or p_cantidad<0 or length(trim(coalesce(p_motivo,'')))<3 then raise exception 'Cantidad y motivo obligatorios'; end if;
 if p_area='Cafetería' then
  select i.cantidad,m.nombre into v_anterior,v_nombre from public.inventario_cafeteria i
   join public.menu_items m on m.id=i.menu_item_id where i.menu_item_id=p_id for update of i;
  if not found then raise exception 'Producto no activado en inventario'; end if;
  update public.inventario_cafeteria set cantidad=p_cantidad,actualizado_at=now() where menu_item_id=p_id;
 elsif p_area='Cafés especiales' then
  select cantidad,variedad||' '||gramos||' g' into v_anterior,v_nombre
   from public.inventario_especiales where id=p_id for update;
  if not found then raise exception 'Producto no encontrado'; end if;
  update public.inventario_especiales set cantidad=p_cantidad,actualizado_at=now() where id=p_id;
 else raise exception 'Área no válida'; end if;
 v_cambio=p_cantidad-v_anterior;
 if v_cambio=0 then return; end if;
 insert into public.inventario_movimientos(area,producto,cantidad_cambio,motivo,referencia,usuario)
 values(p_area,v_nombre,v_cambio,trim(p_motivo),'Ajuste exacto: '||v_anterior||' → '||p_cantidad,auth.uid());
end $$;
revoke all on function public.establecer_inventario(text,bigint,integer,text) from public,anon;
grant execute on function public.establecer_inventario(text,bigint,integer,text) to authenticated;

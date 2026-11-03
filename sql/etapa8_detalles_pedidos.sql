-- ETAPA 8: ejecutar UNA VEZ en Supabase SQL Editor.
-- Conserva pedidos y ventas existentes. Los pedidos anteriores no pueden recuperar
-- descripciones históricas que nunca se guardaron.
alter table public.pedido_detalles add column if not exists descripcion text;

-- Recuperación opcional para pedidos antiguos: copia descripción ACTUAL del menú.
-- No se ejecuta automáticamente porque podría diferir de la descripción original.
-- update public.pedido_detalles d set descripcion=m.descripcion
-- from public.menu_items m where d.menu_item_id=m.id and d.descripcion is null;

create or replace function public.crear_pedido_mesa(p_token uuid, p_items jsonb)
returns bigint language plpgsql security definer set search_path='' as $$
declare v_mesa bigint; v_id bigint; v_total numeric(14,2):=0; v_count int; v_item jsonb; v_producto record; v_cantidad int;
begin
 if p_items is null or jsonb_typeof(p_items)<>'array' or jsonb_array_length(p_items) not between 1 and 20 then raise exception 'Pedido inválido'; end if;
 select id into v_mesa from public.mesas where token=p_token and activa=true;
 if v_mesa is null then raise exception 'Mesa no disponible'; end if;
 for v_item in select value from jsonb_array_elements(p_items) loop
  if jsonb_typeof(v_item)<>'object' or (v_item->>'id') !~ '^[0-9]+$' or (v_item->>'cantidad') !~ '^[0-9]+$' then raise exception 'Producto inválido'; end if;
  v_cantidad:=(v_item->>'cantidad')::int;
  if v_cantidad<1 or v_cantidad>30 then raise exception 'Cantidad inválida'; end if;
  select id,nombre,descripcion,precio into v_producto from public.menu_items where id=(v_item->>'id')::bigint and activo=true;
  if not found then raise exception 'Producto no disponible'; end if;
  v_total:=v_total+v_producto.precio*v_cantidad;
 end loop;
 insert into public.pedidos_mesa(mesa_id,total) values(v_mesa,v_total) returning id into v_id;
 for v_item in select value from jsonb_array_elements(p_items) loop
  select id,nombre,descripcion,precio into v_producto from public.menu_items where id=(v_item->>'id')::bigint and activo=true;
  insert into public.pedido_detalles(pedido_id,menu_item_id,producto,descripcion,cantidad,precio_unitario)
  values(v_id,v_producto.id,v_producto.nombre,v_producto.descripcion,(v_item->>'cantidad')::int,v_producto.precio);
 end loop;
 return v_id;
end $$;
revoke all on function public.crear_pedido_mesa(uuid,jsonb) from public;
grant execute on function public.crear_pedido_mesa(uuid,jsonb) to anon,authenticated;

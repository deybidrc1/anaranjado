-- ETAPA 14: ejecutar solo después de las etapas 11 y 12.
-- No borra productos, ventas ni movimientos históricos.
alter table public.inventario_cafeteria add column if not exists activo boolean not null default true;
alter table public.inventario_especiales add column if not exists activo boolean not null default true;

-- Cambia el estado de forma autorizada y conserva una entrada de auditoría.
create or replace function public.cambiar_estado_inventario(p_area text,p_id bigint,p_activo boolean)
returns void language plpgsql security definer set search_path='' as $$
declare v_nombre text; v_actual boolean;
begin
 if public.my_role() not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 if p_activo is null then raise exception 'Estado inválido'; end if;
 if p_area='Cafetería' then
  select m.nombre,i.activo into v_nombre,v_actual from public.inventario_cafeteria i join public.menu_items m on m.id=i.menu_item_id where i.menu_item_id=p_id for update of i;
  if not found then raise exception 'Producto no encontrado'; end if;
  update public.inventario_cafeteria set activo=p_activo,actualizado_at=now() where menu_item_id=p_id;
 elsif p_area='Cafés especiales' then
  select variedad||' '||gramos||' g',activo into v_nombre,v_actual from public.inventario_especiales where id=p_id for update;
  if not found then raise exception 'Producto no encontrado'; end if;
  update public.inventario_especiales set activo=p_activo,actualizado_at=now() where id=p_id;
 else raise exception 'Área no válida'; end if;
 if v_actual is distinct from p_activo then
  insert into public.inventario_movimientos(area,producto,cantidad_cambio,motivo,referencia,usuario)
  values(p_area,v_nombre,0,case when p_activo then 'Producto restaurado' else 'Producto retirado' end,'Cambio de estado',auth.uid());
 end if;
end $$;
revoke all on function public.cambiar_estado_inventario(text,bigint,boolean) from public,anon;
grant execute on function public.cambiar_estado_inventario(text,bigint,boolean) to authenticated;

-- Al retirar un producto de cafetería deja de controlarse su stock,
-- pero sigue en el menú hasta que se desactive allí por separado.
create or replace function public.descontar_stock_venta_cafeteria() returns trigger language plpgsql security definer set search_path='' as $$
declare v_id bigint; v_total integer;
begin
 select count(*),min(m.id) into v_total,v_id from public.menu_items m
 join public.inventario_cafeteria i on i.menu_item_id=m.id and i.activo=true where m.nombre=new.producto;
 if v_total>1 then raise exception 'Nombre de producto duplicado en inventario: %',new.producto; end if;
 if v_total=1 then
  update public.inventario_cafeteria set cantidad=cantidad-new.cantidad,actualizado_at=now()
  where menu_item_id=v_id and activo=true and cantidad>=new.cantidad;
  if not found then raise exception 'Inventario insuficiente para %',new.producto; end if;
  insert into public.inventario_movimientos(area,producto,cantidad_cambio,motivo,referencia)
  values('Cafetería',new.producto,-new.cantidad,'Venta','Venta cafetería #'||new.id);
 end if;
 return new;
end $$;

-- Cafés especiales retirados no pueden tener nuevas compras/ventas
-- hasta restaurarlos, para evitar existencias desincronizadas.
create or replace function public.actualizar_stock_especial() returns trigger language plpgsql security definer set search_path='' as $$
declare v_id bigint; v_cambio integer; v_activo boolean;
begin
 if new.gramos_bolsa is null or new.cantidad_bolsas is null then return new; end if;
 v_cambio=case when new.tipo='Compra' then new.cantidad_bolsas else -new.cantidad_bolsas end;
 if new.tipo='Compra' then
  insert into public.inventario_especiales(variedad,gramos,cantidad) values(new.variedad,new.gramos_bolsa,0)
  on conflict(variedad,gramos) do nothing;
 end if;
 select activo into v_activo from public.inventario_especiales where variedad=new.variedad and gramos=new.gramos_bolsa;
 if v_activo is false then raise exception 'El café especial está retirado del inventario; restáuralo antes de registrar movimientos'; end if;
 update public.inventario_especiales set cantidad=cantidad+v_cambio,actualizado_at=now()
 where variedad=new.variedad and gramos=new.gramos_bolsa and activo=true and cantidad+v_cambio>=0 returning id into v_id;
 if v_id is null then raise exception 'Inventario insuficiente o producto no registrado: % % g',new.variedad,new.gramos_bolsa; end if;
 insert into public.inventario_movimientos(area,producto,cantidad_cambio,motivo,referencia)
 values('Cafés especiales',new.variedad||' '||new.gramos_bolsa||' g',v_cambio,new.tipo,'Movimiento café #'||new.id);
 return new;
end $$;

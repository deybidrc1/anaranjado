-- ETAPA 3. Ejecutar UNA VEZ después de esquema.sql. No borra tablas existentes.
create extension if not exists pgcrypto;
create table if not exists public.mesas (
 id bigint generated always as identity primary key,
 nombre text not null unique check (length(trim(nombre)) between 1 and 60),
 token uuid not null unique default gen_random_uuid(),
 activa boolean not null default true,
 created_at timestamptz not null default now()
);
create table if not exists public.pedidos_mesa (
 id bigint generated always as identity primary key,
 mesa_id bigint not null references public.mesas(id),
 estado text not null default 'Pendiente' check (estado in ('Pendiente','Preparando','Entregado','Pagado','Cancelado')),
 total numeric(14,2) not null check (total>=0),
 metodo_pago text,
 created_at timestamptz not null default now(),
 pagado_at timestamptz,
 constraint pago_consistente check ((estado='Pagado' and pagado_at is not null and metodo_pago is not null) or (estado<>'Pagado' and pagado_at is null))
);
create table if not exists public.pedido_detalles (
 id bigint generated always as identity primary key,
 pedido_id bigint not null references public.pedidos_mesa(id) on delete restrict,
 menu_item_id bigint references public.menu_items(id),
 producto text not null,
 cantidad integer not null check (cantidad>0),
 precio_unitario numeric(14,2) not null check(precio_unitario>=0)
);
create index if not exists pedidos_mesa_fecha_idx on public.pedidos_mesa(created_at desc);
create index if not exists detalles_pedido_idx on public.pedido_detalles(pedido_id);
alter table public.mesas enable row level security;
alter table public.pedidos_mesa enable row level security;
alter table public.pedido_detalles enable row level security;
-- Los tokens de mesa son privados: nunca se expone la tabla mesas al público.
create policy "Mesas leer personal" on public.mesas for select to authenticated using(public.my_role() in ('admin','encargada','consulta'));
create policy "Mesas crear admin" on public.mesas for insert to authenticated with check(public.my_role()='admin');
create policy "Mesas editar admin" on public.mesas for update to authenticated using(public.my_role()='admin') with check(public.my_role()='admin');
create policy "Pedidos leer personal" on public.pedidos_mesa for select to authenticated using(public.my_role() in ('admin','encargada','consulta'));
create policy "Detalles leer personal" on public.pedido_detalles for select to authenticated using(public.my_role() in ('admin','encargada','consulta'));
-- Función pública limitada: valida token de mesa y precios en servidor.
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
  select id,nombre,precio into v_producto from public.menu_items where id=(v_item->>'id')::bigint and activo=true;
  if not found then raise exception 'Producto no disponible'; end if;
  v_total:=v_total+v_producto.precio*v_cantidad;
 end loop;
 insert into public.pedidos_mesa(mesa_id,total) values(v_mesa,v_total) returning id into v_id;
 for v_item in select value from jsonb_array_elements(p_items) loop
  select id,nombre,precio into v_producto from public.menu_items where id=(v_item->>'id')::bigint and activo=true;
  insert into public.pedido_detalles(pedido_id,menu_item_id,producto,cantidad,precio_unitario)
  values(v_id,v_producto.id,v_producto.nombre,(v_item->>'cantidad')::int,v_producto.precio);
 end loop;
 return v_id;
end $$;
revoke all on function public.crear_pedido_mesa(uuid,jsonb) from public;
grant execute on function public.crear_pedido_mesa(uuid,jsonb) to anon,authenticated;
-- Actualizar estado y registrar pago de manera atómica. Evita doble contabilización.
create or replace function public.actualizar_pedido_mesa(p_id bigint,p_estado text,p_metodo_pago text default null)
returns void language plpgsql security definer set search_path='' as $$
declare v_pedido public.pedidos_mesa%rowtype; v_det record;
begin
 if (select public.my_role()) not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 select * into v_pedido from public.pedidos_mesa where id=p_id for update;
 if not found then raise exception 'Pedido no encontrado'; end if;
 if v_pedido.estado in ('Pagado','Cancelado') then raise exception 'El pedido ya está cerrado'; end if;
 if p_estado='Pagado' then
  if p_metodo_pago not in ('Efectivo','Transferencia','Otro') then raise exception 'Selecciona método de pago'; end if;
  -- Cada producto se incorpora al historial de ventas al recibir el pago.
  for v_det in select * from public.pedido_detalles where pedido_id=p_id loop
   insert into public.ventas_cafeteria(producto,cantidad,precio_unitario,metodo_pago,observaciones)
   values(v_det.producto,v_det.cantidad,v_det.precio_unitario,p_metodo_pago,'Pedido mesa #'||p_id);
  end loop;
  update public.pedidos_mesa set estado='Pagado',metodo_pago=p_metodo_pago,pagado_at=now() where id=p_id;
 elsif p_estado in ('Preparando','Entregado','Cancelado') then
  update public.pedidos_mesa set estado=p_estado where id=p_id;
 else raise exception 'Estado no permitido'; end if;
end $$;
revoke all on function public.actualizar_pedido_mesa(bigint,text,text) from public;
grant execute on function public.actualizar_pedido_mesa(bigint,text,text) to authenticated;

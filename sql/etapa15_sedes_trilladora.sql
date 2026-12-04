-- ETAPA 15: separación de sedes y operación independiente de trilladora.
-- Ejecutar una sola vez en Supabase SQL Editor después de respaldar la base.
alter table public.ordenes_trilla add column if not exists sede text not null default 'cafeteria';
alter table public.ordenes_trilla drop constraint if exists ordenes_trilla_sede_check;
alter table public.ordenes_trilla add constraint ordenes_trilla_sede_check check (sede in ('cafeteria','trilladora'));

create table if not exists public.inventario_trilladora(
 id bigint generated always as identity primary key,
 nombre text not null,
 categoria text not null default 'Otros',
 unidad text not null default 'unidad',
 cantidad numeric(14,3) not null default 0 check(cantidad>=0),
 minimo numeric(14,3) not null default 0 check(minimo>=0),
 observaciones text,
 actualizado_at timestamptz not null default now(),
 created_at timestamptz not null default now()
);
create table if not exists public.productos_trilladora(
 id bigint generated always as identity primary key,
 nombre text not null,
 categoria text not null default 'Otros',
 precio numeric(14,2) not null check(precio>=0),
 descripcion text,
 activo boolean not null default true,
 created_at timestamptz not null default now()
);
create table if not exists public.ventas_trilladora(
 id bigint generated always as identity primary key,
 producto text not null,
 cantidad integer not null check(cantidad>0),
 precio_unitario numeric(14,2) not null check(precio_unitario>=0),
 metodo_pago text not null,
 observaciones text,
 created_at timestamptz not null default now()
);
alter table public.inventario_trilladora enable row level security;
alter table public.productos_trilladora enable row level security;
alter table public.ventas_trilladora enable row level security;
do $$declare t text;begin
 foreach t in array array['inventario_trilladora','productos_trilladora','ventas_trilladora'] loop
  execute format('drop policy if exists "trilladora_lectura" on public.%I',t);
  execute format('create policy "trilladora_lectura" on public.%I for select to authenticated using(public.my_role() in (''admin'',''encargada'',''consulta''))',t);
  execute format('drop policy if exists "trilladora_alta" on public.%I',t);
  execute format('create policy "trilladora_alta" on public.%I for insert to authenticated with check(public.my_role() in (''admin'',''encargada''))',t);
  execute format('drop policy if exists "trilladora_editar" on public.%I',t);
  execute format('create policy "trilladora_editar" on public.%I for update to authenticated using(public.my_role() in (''admin'',''encargada'')) with check(public.my_role() in (''admin'',''encargada''))',t);
  execute format('drop policy if exists "trilladora_borrar" on public.%I',t);
  execute format('create policy "trilladora_borrar" on public.%I for delete to authenticated using(public.my_role() in (''admin'',''encargada''))',t);
 end loop;
end$$;

-- Eliminación permanente de la ficha de inventario. Se conserva el historial textual.
create or replace function public.eliminar_registro_inventario(p_area text,p_id bigint)
returns void language plpgsql security definer set search_path='' as $$
begin
 if public.my_role() not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 if p_area='Cafetería' then
  delete from public.inventario_cafeteria where menu_item_id=p_id;
 elsif p_area='Cafés especiales' then
  delete from public.inventario_especiales where id=p_id;
 else raise exception 'Área no válida'; end if;
 if not found then raise exception 'No existe esa ficha de inventario'; end if;
end $$;
revoke all on function public.eliminar_registro_inventario(text,bigint) from public,anon;
grant execute on function public.eliminar_registro_inventario(text,bigint) to authenticated;

-- Elimina el producto de menú y su ficha de stock en una sola transacción.
-- No permite borrar productos ligados a detalles de pedidos, para proteger la historia.
create or replace function public.eliminar_producto_menu(p_id bigint)
returns void language plpgsql security definer set search_path='' as $$
begin
 if public.my_role() not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 if exists(select 1 from public.pedido_detalles where menu_item_id=p_id) then
  raise exception 'No se puede eliminar: el producto aparece en pedidos históricos. Márcalo como agotado para conservar la historia.';
 end if;
 delete from public.inventario_cafeteria where menu_item_id=p_id;
 delete from public.menu_items where id=p_id;
 if not found then raise exception 'Producto no encontrado'; end if;
end $$;
revoke all on function public.eliminar_producto_menu(bigint) from public,anon;
grant execute on function public.eliminar_producto_menu(bigint) to authenticated;

-- Las ventas descuentan unidades cuando existe una ficha de inventario con el
-- mismo nombre. Los productos sin ficha de stock siguen pudiéndose vender.
create or replace function public.descontar_stock_venta_trilladora()
returns trigger language plpgsql security definer set search_path='' as $$
declare v_id bigint; v_stock numeric;
begin
 select id,cantidad into v_id,v_stock from public.inventario_trilladora
 where lower(trim(nombre))=lower(trim(new.producto)) for update;
 if found then
  if v_stock < new.cantidad then raise exception 'Inventario insuficiente para %',new.producto; end if;
  update public.inventario_trilladora set cantidad=cantidad-new.cantidad,actualizado_at=now() where id=v_id;
 end if;
 return new;
end $$;
drop trigger if exists venta_trilladora_descuenta_stock on public.ventas_trilladora;
create trigger venta_trilladora_descuenta_stock before insert on public.ventas_trilladora
for each row execute function public.descontar_stock_venta_trilladora();

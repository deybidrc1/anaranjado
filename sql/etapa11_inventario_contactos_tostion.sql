-- ETAPA 11. Ejecutar una sola vez en Supabase SQL Editor, después de respaldar los datos.
-- Inventario comienza desde el stock ingresado tras instalar esta actualización.
create table if not exists public.inventario_cafeteria (
 menu_item_id bigint primary key references public.menu_items(id) on delete restrict,
 cantidad integer not null default 0 check(cantidad>=0), minimo integer not null default 5 check(minimo>=0),
 actualizado_at timestamptz not null default now()
);
create table if not exists public.inventario_especiales (
 id bigint generated always as identity primary key,
 variedad text not null, gramos numeric(12,3) not null check(gramos>0),
 cantidad integer not null default 0 check(cantidad>=0), minimo integer not null default 5 check(minimo>=0),
 actualizado_at timestamptz not null default now(),
 unique(variedad,gramos)
);
create table if not exists public.inventario_movimientos (
 id bigint generated always as identity primary key, area text not null,
 producto text not null, cantidad_cambio integer not null,
 motivo text not null, referencia text, usuario uuid default auth.uid(),
 created_at timestamptz not null default now()
);
create table if not exists public.proveedores (
 id bigint generated always as identity primary key,nombre text not null,
 telefono text,correo text,direccion text,notas text,created_at timestamptz not null default now()
);
alter table public.ordenes_trilla add column if not exists tipo_tostion text;
alter table public.ordenes_trilla drop constraint if exists ordenes_trilla_tipo_tostion_check;
alter table public.ordenes_trilla add constraint ordenes_trilla_tipo_tostion_check check(tipo_tostion in ('Media','Alta') or tipo_tostion is null);
-- Clientes/proveedores pueden vincularse por nombre sin alterar registros anteriores.
alter table public.inventario_cafeteria enable row level security;
alter table public.inventario_especiales enable row level security;
alter table public.inventario_movimientos enable row level security;
alter table public.proveedores enable row level security;
do $$ declare t text; begin foreach t in array array['inventario_cafeteria','inventario_especiales','inventario_movimientos','proveedores'] loop
 execute format('drop policy if exists "etapa11_lectura" on public.%I',t);
 execute format('create policy "etapa11_lectura" on public.%I for select to authenticated using (public.my_role() in (''admin'',''encargada'',''consulta''))',t);
end loop; end $$;
-- Inventario sólo se modifica por funciones autorizadas, no mediante escrituras directas desde el navegador.
drop policy if exists "etapa11_proveedores_insert" on public.proveedores;
create policy "etapa11_proveedores_insert" on public.proveedores for insert to authenticated with check(public.my_role() in ('admin','encargada'));
drop policy if exists "etapa11_proveedores_update" on public.proveedores;
create policy "etapa11_proveedores_update" on public.proveedores for update to authenticated using(public.my_role() in ('admin','encargada')) with check(public.my_role() in ('admin','encargada'));
-- Ajustes de stock con historial auditable.
create or replace function public.ajustar_inventario(p_area text,p_id bigint,p_cambio integer,p_motivo text)
returns void language plpgsql security definer set search_path='' as $$
declare v_cantidad integer; v_nombre text;
begin
 if public.my_role() not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 if p_cambio=0 or length(trim(coalesce(p_motivo,'')))<3 then raise exception 'Cantidad y motivo obligatorios'; end if;
 if p_area='Cafetería' then
  select m.nombre into v_nombre from public.menu_items m where m.id=p_id;
  if v_nombre is null then raise exception 'Producto inexistente'; end if;
  insert into public.inventario_cafeteria(menu_item_id,cantidad) values(p_id,0) on conflict do nothing;
  update public.inventario_cafeteria set cantidad=cantidad+p_cambio,actualizado_at=now() where menu_item_id=p_id and cantidad+p_cambio>=0 returning cantidad into v_cantidad;
 elsif p_area='Cafés especiales' then
  select variedad||' '||gramos||' g' into v_nombre from public.inventario_especiales where id=p_id;
  if v_nombre is null then raise exception 'Producto inexistente'; end if;
  update public.inventario_especiales set cantidad=cantidad+p_cambio,actualizado_at=now() where id=p_id and cantidad+p_cambio>=0 returning cantidad into v_cantidad;
 else raise exception 'Área no válida'; end if;
 if v_cantidad is null then raise exception 'Existencias insuficientes'; end if;
 insert into public.inventario_movimientos(area,producto,cantidad_cambio,motivo,referencia) values(p_area,v_nombre,p_cambio,p_motivo,'Ajuste manual');
end $$;
revoke all on function public.ajustar_inventario(text,bigint,integer,text) from public,anon;
grant execute on function public.ajustar_inventario(text,bigint,integer,text) to authenticated;
create or replace function public.crear_producto_especial(p_variedad text,p_gramos numeric,p_minimo integer default 5)
returns bigint language plpgsql security definer set search_path='' as $$
declare v_id bigint;
begin
 if public.my_role() not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 if trim(coalesce(p_variedad,''))='' or p_gramos<=0 or p_minimo<0 then raise exception 'Datos inválidos'; end if;
 insert into public.inventario_especiales(variedad,gramos,minimo) values(trim(p_variedad),p_gramos,p_minimo)
 on conflict(variedad,gramos) do update set minimo=excluded.minimo returning id into v_id;
 return v_id;
end $$;
revoke all on function public.crear_producto_especial(text,numeric,integer) from public,anon;
grant execute on function public.crear_producto_especial(text,numeric,integer) to authenticated;
-- Una venta directa o por QR descuenta solamente productos controlados del menú.
create or replace function public.descontar_stock_venta_cafeteria() returns trigger language plpgsql security definer set search_path='' as $$
declare v_id bigint; v_total integer;
begin
 select count(*),min(m.id) into v_total,v_id from public.menu_items m join public.inventario_cafeteria i on i.menu_item_id=m.id where m.nombre=new.producto;
 if v_total>1 then raise exception 'Nombre de producto duplicado en inventario: %',new.producto; end if;
 if v_total=1 then
  update public.inventario_cafeteria set cantidad=cantidad-new.cantidad,actualizado_at=now() where menu_item_id=v_id and cantidad>=new.cantidad;
  if not found then raise exception 'Inventario insuficiente para %',new.producto; end if;
  insert into public.inventario_movimientos(area,producto,cantidad_cambio,motivo,referencia) values('Cafetería',new.producto,-new.cantidad,'Venta','Venta cafetería #'||new.id);
 end if;
 return new;
end $$;
drop trigger if exists etapa11_venta_cafeteria on public.ventas_cafeteria;
create trigger etapa11_venta_cafeteria after insert on public.ventas_cafeteria for each row execute function public.descontar_stock_venta_cafeteria();
-- Compras y ventas de café especial afectan el stock de la variedad y gramaje registrados.
create or replace function public.actualizar_stock_especial() returns trigger language plpgsql security definer set search_path='' as $$
declare v_id bigint; v_cambio integer;
begin
 if new.gramos_bolsa is null or new.cantidad_bolsas is null then return new; end if;
 v_cambio=case when new.tipo='Compra' then new.cantidad_bolsas else -new.cantidad_bolsas end;
 if new.tipo='Compra' then
  insert into public.inventario_especiales(variedad,gramos,cantidad) values(new.variedad,new.gramos_bolsa,0)
  on conflict(variedad,gramos) do nothing;
 end if;
 update public.inventario_especiales set cantidad=cantidad+v_cambio,actualizado_at=now()
 where variedad=new.variedad and gramos=new.gramos_bolsa and cantidad+v_cambio>=0 returning id into v_id;
 if v_id is null then raise exception 'Inventario insuficiente o producto no registrado: % % g',new.variedad,new.gramos_bolsa; end if;
 insert into public.inventario_movimientos(area,producto,cantidad_cambio,motivo,referencia)
 values('Cafés especiales',new.variedad||' '||new.gramos_bolsa||' g',v_cambio,new.tipo,'Movimiento café #'||new.id);
 return new;
end $$;
drop trigger if exists etapa11_movimiento_especial on public.movimientos_cafe;
create trigger etapa11_movimiento_especial after insert on public.movimientos_cafe for each row execute function public.actualizar_stock_especial();
-- Nota: no se recalculan ventas ni compras anteriores; cargar stock inicial actual en Inventario.

-- Alta de productos del menú en inventario (stock inicial cero).
drop policy if exists "etapa11_activar_cafeteria" on public.inventario_cafeteria;
create policy "etapa11_activar_cafeteria" on public.inventario_cafeteria for insert to authenticated with check(public.my_role() in ('admin','encargada') and cantidad=0);

drop policy if exists "etapa11_clientes_update" on public.clientes;
create policy "etapa11_clientes_update" on public.clientes for update to authenticated using(public.my_role() in ('admin','encargada')) with check(public.my_role() in ('admin','encargada'));

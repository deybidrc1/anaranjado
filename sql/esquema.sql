-- Ejecutar en Supabase > SQL Editor. Revisar antes de aplicar en producción.
-- No se permite registro público: crear usuarios manualmente en Authentication > Users.
create table if not exists public.profiles(id uuid primary key references auth.users(id) on delete cascade, role text not null check(role in ('admin','encargada','consulta')));
create or replace function public.my_role() returns text language sql stable security definer set search_path=public as $$select role from public.profiles where id=auth.uid()$$;
revoke all on function public.my_role() from public;
grant execute on function public.my_role() to authenticated;
create table if not exists public.menu_items(id bigint generated always as identity primary key,nombre text not null,descripcion text,precio numeric(14,2) not null check(precio>=0),activo boolean not null default true,created_at timestamptz not null default now());
create table if not exists public.ventas_cafeteria(id bigint generated always as identity primary key,producto text not null,cantidad integer not null check(cantidad>0),precio_unitario numeric(14,2) not null check(precio_unitario>=0),metodo_pago text not null,observaciones text,created_at timestamptz not null default now());
create table if not exists public.movimientos_cafe(id bigint generated always as identity primary key,tipo text not null check(tipo in ('Compra','Venta')),cliente_proveedor text not null,variedad text not null,cantidad_kg numeric(14,2) not null check(cantidad_kg>0),valor_total numeric(14,2) not null check(valor_total>=0),observaciones text,created_at timestamptz not null default now());
create table if not exists public.ordenes_trilla(id bigint generated always as identity primary key,numero_orden text not null unique,cliente text not null,kg_entrada numeric(14,2) not null check(kg_entrada>0),kg_salida numeric(14,2) not null check(kg_salida>=0),valor_servicio numeric(14,2) not null check(valor_servicio>=0),estado text not null check(estado in ('Recibida','En proceso','Entregada','Cancelada')),observaciones text,created_at timestamptz not null default now());
create table if not exists public.gastos(id bigint generated always as identity primary key,categoria text not null,concepto text not null,area text not null,cantidad numeric(14,2) not null check(cantidad>=0),valor_total numeric(14,2) not null check(valor_total>=0),proveedor text,created_at timestamptz not null default now());
create table if not exists public.clientes(id bigint generated always as identity primary key,nombre text not null,telefono text,correo text,direccion text,notas text,created_at timestamptz not null default now());
-- Activar seguridad por fila en todas las tablas.
alter table public.profiles enable row level security;
alter table public.menu_items enable row level security;
alter table public.ventas_cafeteria enable row level security;
alter table public.movimientos_cafe enable row level security;
alter table public.ordenes_trilla enable row level security;
alter table public.gastos enable row level security;
alter table public.clientes enable row level security;
-- Roles: admin y encargada escriben; consulta solo lee.
create policy "Perfil propio" on public.profiles for select to authenticated using (id=auth.uid());
create policy "Menu visible al publico" on public.menu_items for select to anon,authenticated using (activo=true or public.my_role() in ('admin','encargada','consulta'));
create policy "Menu editar personal" on public.menu_items for insert to authenticated with check(public.my_role() in ('admin','encargada'));
create policy "Menu actualizar personal" on public.menu_items for update to authenticated using(public.my_role() in ('admin','encargada')) with check(public.my_role() in ('admin','encargada'));
-- Nota: políticas de SELECT separadas por tabla.
do $$declare t text;begin foreach t in array array['ventas_cafeteria','movimientos_cafe','ordenes_trilla','gastos','clientes'] loop
 execute format('create policy "Lectura personal" on public.%I for select to authenticated using (public.my_role() in (''admin'',''encargada'',''consulta''))',t);
 execute format('create policy "Alta personal" on public.%I for insert to authenticated with check (public.my_role() in (''admin'',''encargada''))',t);
end loop;end$$;
-- Después de crear un usuario en Authentication > Users, asigna su UUID:
-- insert into public.profiles(id,role) values ('UUID_DEL_USUARIO','admin');
-- Mantener deshabilitado el registro abierto (Sign Ups) en Auth > Providers > Email.

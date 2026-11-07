-- Etapa 13: categorías editables del menú. Ejecutar después de respaldar la base.
create table if not exists public.menu_categorias (
 id bigint generated always as identity primary key,
 nombre text not null check (length(trim(nombre)) between 1 and 80),
 activa boolean not null default true,
 created_at timestamptz not null default now()
);
create unique index if not exists menu_categorias_nombre_unico on public.menu_categorias(lower(trim(nombre)));
alter table public.menu_categorias enable row level security;
drop policy if exists "Categorias visibles" on public.menu_categorias;
create policy "Categorias visibles" on public.menu_categorias for select to anon,authenticated using (activa or public.my_role() in ('admin','encargada','consulta'));
drop policy if exists "Categorias crear personal" on public.menu_categorias;
create policy "Categorias crear personal" on public.menu_categorias for insert to authenticated with check (public.my_role() in ('admin','encargada'));
drop policy if exists "Categorias editar personal" on public.menu_categorias;
create policy "Categorias editar personal" on public.menu_categorias for update to authenticated using (public.my_role() in ('admin','encargada')) with check (public.my_role() in ('admin','encargada'));
-- Migrar las categorías ya usadas sin modificar productos.
insert into public.menu_categorias(nombre)
select distinct trim(categoria) from public.menu_items
where categoria is not null and trim(categoria) <> ''
on conflict do nothing;
-- Categorías iniciales para menú nuevo; no se duplican al ejecutar otra vez.
insert into public.menu_categorias(nombre)
select x.nombre from (values ('Cafés'),('Cafés filtrados'),('Sodas'),('Bebidas'),('Gaseosas'),('Bebidas frías'),('Cerveza'),('Cerveza artesanal'),('Jugos naturales'),('Sándwiches'),('Canastillas'),('Chocolates'),('Tortas'),('Postres'),('Pasabocas'),('Otros')) as x(nombre)
where not exists(select 1 from public.menu_categorias c where lower(trim(c.nombre))=lower(x.nombre));
-- Renombrar una categoría y actualizar los productos en una única transacción.
create or replace function public.renombrar_categoria_menu(p_id bigint,p_nombre text)
returns void language plpgsql security definer set search_path=public as $$
declare v_anterior text; v_nuevo text := trim(p_nombre);
begin
 if auth.uid() is null or public.my_role() not in ('admin','encargada') then raise exception 'No autorizado'; end if;
 if length(v_nuevo) < 1 or length(v_nuevo) > 80 then raise exception 'Nombre inválido'; end if;
 select nombre into v_anterior from public.menu_categorias where id=p_id for update;
 if not found then raise exception 'Categoría no encontrada'; end if;
 if exists(select 1 from public.menu_categorias where id<>p_id and lower(trim(nombre))=lower(v_nuevo)) then raise exception 'Ya existe una categoría con ese nombre'; end if;
 update public.menu_categorias set nombre=v_nuevo where id=p_id;
 update public.menu_items set categoria=v_nuevo where categoria=v_anterior;
end $$;
revoke all on function public.renombrar_categoria_menu(bigint,text) from public;
grant execute on function public.renombrar_categoria_menu(bigint,text) to authenticated;

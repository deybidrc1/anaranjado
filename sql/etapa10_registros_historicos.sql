-- ETAPA 10: ejecutar una vez en Supabase > SQL Editor.
-- Tabla separada: no altera caja, inventarios ni operaciones actuales.
create table if not exists public.registros_historicos (
 id bigint generated always as identity primary key,
 actividad text not null check (actividad in ('Cafetería','Cafés especiales','Trilla')),
 tipo text not null check (tipo in ('Ingreso','Gasto')),
 fecha_operacion date not null,
 concepto text,
 valor numeric(14,2) not null check (valor>0),
 observaciones text,
 origen text not null default 'Cuaderno físico' check (origen='Cuaderno físico'),
 created_at timestamptz not null default now()
);
alter table public.registros_historicos enable row level security;
drop policy if exists "Históricos lectura personal" on public.registros_historicos;
create policy "Históricos lectura personal" on public.registros_historicos for select to authenticated using (public.my_role() in ('admin','encargada','consulta'));
drop policy if exists "Históricos inserción personal" on public.registros_historicos;
create policy "Históricos inserción personal" on public.registros_historicos for insert to authenticated with check (public.my_role() in ('admin','encargada'));
drop policy if exists "Históricos edición personal" on public.registros_historicos;
create policy "Históricos edición personal" on public.registros_historicos for update to authenticated using (public.my_role() in ('admin','encargada')) with check (public.my_role() in ('admin','encargada'));

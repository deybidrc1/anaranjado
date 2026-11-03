-- ETAPA 4: ejecutar UNA VEZ, DESPUES de etapas 1 y 3. No borra datos.
alter table public.menu_items add column if not exists categoria text not null default 'Otros';
alter table public.menu_items add column if not exists imagen_url text;
create table if not exists public.caja_diaria (
 id bigint generated always as identity primary key,
 fecha date not null unique,
 apertura numeric(14,2) not null check(apertura>=0),
 abierto_por uuid not null references auth.users(id),
 abierta_at timestamptz not null default now(),
 cierre_efectivo numeric(14,2) check(cierre_efectivo>=0),
 cerrada_at timestamptz,
 cerrada_por uuid references auth.users(id),
 observaciones text,
 constraint cierre_coherente check ((cerrada_at is null and cierre_efectivo is null and cerrada_por is null) or (cerrada_at is not null and cierre_efectivo is not null and cerrada_por is not null))
);
alter table public.caja_diaria enable row level security;
create policy "Caja lectura personal" on public.caja_diaria for select to authenticated using (public.my_role() in ('admin','encargada','consulta'));
-- Apertura y cierre solo mediante RPC con validaciones en servidor.
create or replace function public.abrir_caja(p_apertura numeric)
returns bigint language plpgsql security definer set search_path='' as $$
declare v_id bigint; v_fecha date := (now() at time zone 'America/Bogota')::date;
begin
 if (select public.my_role()) not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 if p_apertura is null or p_apertura<0 then raise exception 'Base de caja inválida'; end if;
 insert into public.caja_diaria(fecha,apertura,abierto_por) values(v_fecha,p_apertura,auth.uid()) returning id into v_id;
 return v_id;
exception when unique_violation then raise exception 'La caja de hoy ya fue abierta';
end $$;
create or replace function public.cerrar_caja(p_efectivo numeric,p_observaciones text default null)
returns void language plpgsql security definer set search_path='' as $$
declare v_fecha date := (now() at time zone 'America/Bogota')::date;
begin
 if (select public.my_role()) not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 if p_efectivo is null or p_efectivo<0 then raise exception 'Efectivo contado inválido'; end if;
 update public.caja_diaria set cierre_efectivo=p_efectivo,cerrada_at=now(),cerrada_por=auth.uid(),observaciones=left(p_observaciones,500)
 where fecha=v_fecha and cerrada_at is null;
 if not found then raise exception 'No hay caja abierta para hoy'; end if;
end $$;
-- Resumen del día: se calcula en servidor para no truncar a 1.000 registros.
create or replace function public.resumen_caja_hoy()
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v_fecha date := (now() at time zone 'America/Bogota')::date;
 v_apertura numeric; v_cierre numeric; v_cerrada timestamptz; v_efectivo numeric; v_transferencia numeric; v_otro numeric; v_ventas numeric; v_cantidad bigint;
begin
 if (select public.my_role()) not in ('admin','encargada','consulta') then raise exception 'Sin autorización'; end if;
 select apertura,cierre_efectivo,cerrada_at into v_apertura,v_cierre,v_cerrada from public.caja_diaria where fecha=v_fecha;
 select coalesce(sum(cantidad*precio_unitario) filter (where metodo_pago='Efectivo'),0),
 coalesce(sum(cantidad*precio_unitario) filter (where metodo_pago='Transferencia'),0),
 coalesce(sum(cantidad*precio_unitario) filter (where metodo_pago not in ('Efectivo','Transferencia')),0),
 coalesce(sum(cantidad*precio_unitario),0),count(*)
 into v_efectivo,v_transferencia,v_otro,v_ventas,v_cantidad
 from public.ventas_cafeteria
 where (created_at at time zone 'America/Bogota')::date=v_fecha;
 return jsonb_build_object('fecha',v_fecha,'apertura',v_apertura,'cierre',v_cierre,'cerrada',v_cerrada is not null,'efectivo',v_efectivo,'transferencia',v_transferencia,'otro',v_otro,'ventas',v_ventas,'registros',v_cantidad,'esperado',coalesce(v_apertura,0)+v_efectivo,'diferencia',case when v_cierre is null then null else v_cierre-(coalesce(v_apertura,0)+v_efectivo) end);
end $$;
revoke all on function public.abrir_caja(numeric) from public,anon;
revoke all on function public.cerrar_caja(numeric,text) from public,anon;
revoke all on function public.resumen_caja_hoy() from public,anon;
grant execute on function public.abrir_caja(numeric) to authenticated;
grant execute on function public.cerrar_caja(numeric,text) to authenticated;
grant execute on function public.resumen_caja_hoy() to authenticated;
-- Imágenes públicas de productos, nunca documentos privados.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('productos','productos',true,2097152,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public=true,file_size_limit=2097152,allowed_mime_types=array['image/jpeg','image/png','image/webp'];
create policy "Imagenes menu visibles" on storage.objects for select to anon,authenticated using(bucket_id='productos');
create policy "Imagenes menu subir" on storage.objects for insert to authenticated with check(bucket_id='productos' and public.my_role() in ('admin','encargada'));
-- No permitir que usuarios anónimos editen o eliminen archivos.

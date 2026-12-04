-- ETAPA 16: cajas independientes por punto físico y soporte para reportes consolidados.
-- Ejecutar UNA SOLA VEZ después de las etapas anteriores y de etapa15_sedes_trilladora.sql.
-- No elimina movimientos ni cajas existentes: las cajas actuales quedan asignadas a cafetería.

alter table public.caja_diaria add column if not exists sede text not null default 'cafeteria';
alter table public.caja_diaria drop constraint if exists caja_diaria_sede_check;
alter table public.caja_diaria add constraint caja_diaria_sede_check check (sede in ('cafeteria','trilladora'));
-- La restricción anterior permitía una sola caja por fecha para todo el negocio.
alter table public.caja_diaria drop constraint if exists caja_diaria_fecha_key;
create unique index if not exists caja_diaria_fecha_sede_uidx on public.caja_diaria(fecha,sede);

-- Reemplaza las funciones anteriores para que cada sede tenga su caja independiente.
drop function if exists public.abrir_caja(numeric);
drop function if exists public.cerrar_caja(numeric,text);
drop function if exists public.resumen_caja_hoy();

create or replace function public.abrir_caja(p_apertura numeric,p_sede text default 'cafeteria')
returns bigint language plpgsql security definer set search_path='' as $$
declare v_id bigint; v_fecha date := (now() at time zone 'America/Bogota')::date;
begin
 if public.my_role() not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 if p_sede not in ('cafeteria','trilladora') then raise exception 'Sede no válida'; end if;
 if p_apertura is null or p_apertura<0 then raise exception 'Base de caja inválida'; end if;
 insert into public.caja_diaria(fecha,sede,apertura,abierto_por) values(v_fecha,p_sede,p_apertura,auth.uid()) returning id into v_id;
 return v_id;
exception when unique_violation then raise exception 'La caja de esta sede ya fue abierta hoy';
end $$;

create or replace function public.cerrar_caja(p_efectivo numeric,p_observaciones text default null,p_sede text default 'cafeteria')
returns void language plpgsql security definer set search_path='' as $$
declare v_fecha date := (now() at time zone 'America/Bogota')::date;
begin
 if public.my_role() not in ('admin','encargada') then raise exception 'Sin autorización'; end if;
 if p_sede not in ('cafeteria','trilladora') then raise exception 'Sede no válida'; end if;
 if p_efectivo is null or p_efectivo<0 then raise exception 'Efectivo contado inválido'; end if;
 update public.caja_diaria set cierre_efectivo=p_efectivo,cerrada_at=now(),cerrada_por=auth.uid(),observaciones=left(p_observaciones,500)
 where fecha=v_fecha and sede=p_sede and cerrada_at is null;
 if not found then raise exception 'No hay caja abierta para hoy en esta sede'; end if;
end $$;

create or replace function public.resumen_caja_hoy(p_sede text default 'cafeteria')
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v_fecha date := (now() at time zone 'America/Bogota')::date;
 v_apertura numeric; v_cierre numeric; v_cerrada timestamptz; v_efectivo numeric:=0; v_transferencia numeric:=0; v_otro numeric:=0; v_ventas numeric:=0; v_cantidad bigint:=0;
begin
 if public.my_role() not in ('admin','encargada','consulta') then raise exception 'Sin autorización'; end if;
 if p_sede not in ('cafeteria','trilladora') then raise exception 'Sede no válida'; end if;
 select apertura,cierre_efectivo,cerrada_at into v_apertura,v_cierre,v_cerrada from public.caja_diaria where fecha=v_fecha and sede=p_sede;
 if p_sede='cafeteria' then
  select coalesce(sum(cantidad*precio_unitario) filter (where metodo_pago='Efectivo'),0),coalesce(sum(cantidad*precio_unitario) filter (where metodo_pago='Transferencia'),0),coalesce(sum(cantidad*precio_unitario) filter (where metodo_pago not in ('Efectivo','Transferencia')),0),coalesce(sum(cantidad*precio_unitario),0),count(*)
  into v_efectivo,v_transferencia,v_otro,v_ventas,v_cantidad from public.ventas_cafeteria where (created_at at time zone 'America/Bogota')::date=v_fecha;
 else
  select coalesce(sum(cantidad*precio_unitario) filter (where metodo_pago='Efectivo'),0),coalesce(sum(cantidad*precio_unitario) filter (where metodo_pago='Transferencia'),0),coalesce(sum(cantidad*precio_unitario) filter (where metodo_pago not in ('Efectivo','Transferencia')),0),coalesce(sum(cantidad*precio_unitario),0),count(*)
  into v_efectivo,v_transferencia,v_otro,v_ventas,v_cantidad from public.ventas_trilladora where (created_at at time zone 'America/Bogota')::date=v_fecha;
 end if;
 return jsonb_build_object('fecha',v_fecha,'sede',p_sede,'apertura',v_apertura,'cierre',v_cierre,'cerrada',v_cerrada is not null,'efectivo',v_efectivo,'transferencia',v_transferencia,'otro',v_otro,'ventas',v_ventas,'registros',v_cantidad,'esperado',coalesce(v_apertura,0)+v_efectivo,'diferencia',case when v_cierre is null then null else v_cierre-(coalesce(v_apertura,0)+v_efectivo) end);
end $$;

revoke all on function public.abrir_caja(numeric,text) from public,anon;
revoke all on function public.cerrar_caja(numeric,text,text) from public,anon;
revoke all on function public.resumen_caja_hoy(text) from public,anon;
grant execute on function public.abrir_caja(numeric,text) to authenticated;
grant execute on function public.cerrar_caja(numeric,text,text) to authenticated;
grant execute on function public.resumen_caja_hoy(text) to authenticated;

-- Índices para acelerar los filtros por fecha de los reportes.
create index if not exists ventas_cafeteria_created_at_idx on public.ventas_cafeteria(created_at);
create index if not exists ventas_trilladora_created_at_idx on public.ventas_trilladora(created_at);
create index if not exists ordenes_trilla_created_at_idx on public.ordenes_trilla(created_at);
create index if not exists movimientos_cafe_created_at_idx on public.movimientos_cafe(created_at);
create index if not exists gastos_created_at_idx on public.gastos(created_at);

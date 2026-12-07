-- ANARANJADO | Etapa 17: fortalecimiento de seguridad
-- Autor: Deybid Rojas Cuellar
-- Migración para una base con las etapas anteriores instaladas.
-- Probar primero en un entorno local. No modifica registros comerciales.
BEGIN;
DO $$
DECLARE
    f record;
    definicion text;
    nueva text;
    total integer := 0;
BEGIN
    FOR f IN
        SELECT p.oid, p.proname, pg_get_function_identity_arguments(p.oid) AS args
        FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' AND p.proname IN (
            'abrir_caja', 'actualizar_pedido_mesa', 'ajustar_inventario',
            'cambiar_estado_inventario', 'cerrar_caja', 'crear_producto_especial',
            'eliminar_producto_menu', 'eliminar_registro_inventario',
            'establecer_inventario', 'renombrar_categoria_menu', 'resumen_caja_hoy'
        )
    LOOP
        definicion := pg_get_functiondef(f.oid);
        nueva := replace(definicion,
            'if (select public.my_role()) not in',
            'if coalesce(public.my_role(), '''') not in');
        nueva := replace(nueva,
            'if public.my_role() not in',
            'if coalesce(public.my_role(), '''') not in');
        nueva := replace(nueva,
            'or public.my_role() not in',
            'or coalesce(public.my_role(), '''') not in');
        IF position('coalesce(public.my_role()' IN lower(nueva)) = 0 THEN
            RAISE EXCEPTION 'Validación no reconocida en %', f.proname;
        END IF;
        IF nueva <> definicion THEN EXECUTE nueva; END IF;
        EXECUTE format('REVOKE EXECUTE ON FUNCTION public.%I(%s) FROM PUBLIC, anon', f.proname, f.args);
        EXECUTE format('GRANT EXECUTE ON FUNCTION public.%I(%s) TO authenticated, service_role', f.proname, f.args);
        IF has_function_privilege('anon', f.oid, 'EXECUTE') OR NOT has_function_privilege('authenticated', f.oid, 'EXECUTE') THEN
            RAISE EXCEPTION 'Permisos inesperados en %', f.proname;
        END IF;
        total := total + 1;
    END LOOP;
    IF total <> 11 THEN RAISE EXCEPTION 'Se esperaban 11 funciones; encontradas: %', total; END IF;
    -- Conservar el acceso necesario para el menú y los pedidos públicos.
    IF NOT has_function_privilege('anon', 'public.crear_pedido_mesa(uuid,jsonb)', 'EXECUTE')
       OR NOT has_function_privilege('anon', 'public.my_role()', 'EXECUTE') THEN
        RAISE EXCEPTION 'Faltan permisos públicos requeridos por el menú QR';
    END IF;
END;
$$;
COMMIT;

-- Verificación posterior (solo lectura).
SELECT p.proname AS funcion,
       position('coalesce(public.my_role()' IN lower(pg_get_functiondef(p.oid))) > 0 AS validacion_rol_nulo,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS acceso_anonimo,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS acceso_autenticado
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname IN (
    'abrir_caja', 'actualizar_pedido_mesa', 'ajustar_inventario',
    'cambiar_estado_inventario', 'cerrar_caja', 'crear_producto_especial',
    'eliminar_producto_menu', 'eliminar_registro_inventario',
    'establecer_inventario', 'renombrar_categoria_menu', 'resumen_caja_hoy'
) ORDER BY p.proname;

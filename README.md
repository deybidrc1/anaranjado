# ANARANJADO — Etapa 4: Diseño, categorías, fotos y caja diaria

## Instalación
1. Conserva copia de la carpeta anterior y usa esta carpeta nueva.
2. Abre `js/config.js` y escribe TU Project URL y TU clave pública de Supabase. No publiques service_role, secret keys ni contraseñas.
3. En Supabase > SQL Editor > New query, ejecuta **solo** `sql/etapa4_diseno_caja.sql` una vez. **No vuelvas a ejecutar esquema.sql ni etapa3**.
4. En VS Code abre `index.html` con Live Server, inicia sesión con tu usuario actual.
5. En **Administrar menú**, registra categorías y fotografías. En **Caja diaria**, registra base inicial y cierre.
6. Para tu logo reemplaza `img/logo.svg` por tu logo SVG; o usa un archivo `img/logo.png` y cambia la ruta en `index.html`.

## Caja diaria
- Un registro por día, zona horaria America/Bogota.
- Apertura y cierre se hacen por funciones de Supabase y solo para admin/encargada.
- Ventas de cafetería: los pedidos de mesa solo cuentan cuando son marcados Pagado. La caja suma las ventas registradas directamente y las provenientes de pedidos pagados.
- Efectivo esperado = base inicial + ventas en efectivo. Diferencia = efectivo contado − efectivo esperado.
- Las transferencias y otros pagos se muestran aparte; NO se incluyen en el efectivo físico.
- Importante: la versión actual **no** registra retiros de efectivo, devoluciones, propinas, movimientos de caja ajenos a ventas, ni conciliación bancaria. La diferencia puede ser inexacta si ocurren estos movimientos. Tampoco bloquea registrar ventas después del cierre. No usar como contabilidad oficial.
- La tabla caja_diaria solo tiene una apertura por fecha. Para turnos múltiples o correcciones se necesita otra versión.

## Imágenes
- Bucket público `productos`, máximo 2 MB por foto, JPG/PNG/WebP.
- Se suben con usuarios autorizados; las fotos son visibles públicamente en el menú.
- Evita subir datos privados o documentos al bucket público.
- Reemplazar una foto no elimina automáticamente la antigua: administrar archivos desde Storage si necesitas liberar espacio.

## Precauciones
- Los QR localhost no funcionan desde otros celulares; publicar primero con HTTPS antes de imprimir.
- Los pedidos QR requieren controles antiabuso adicionales antes de abrir a público real.
- Esta etapa no implementa facturación electrónica DIAN.
- Conserva el SQL y realiza respaldos periódicos antes de utilizar datos reales.

## Corrección del formulario (27 octubre 2026)
- Se corrigió el botón Guardar producto, que impedía enviar el formulario.
- Si aparece un error de columnas `categoria` o `imagen_url`, ejecutar el SQL de etapa 4.
- Si falla la carga de imágenes, revisar en Supabase Storage el bucket público `productos` y sus políticas.


## Actualización: categorías en pedidos por mesa
Se añadieron filtros de categoría en el menú abierto mediante QR, con carrito persistente al cambiar de categoría. No requiere ejecutar SQL nuevo. Para instalar sobre la versión 4 corregida basta con reemplazar `js/mesas.js` (haz respaldo antes). Si instalas la carpeta completa, vuelve a configurar los valores públicos en `js/config.js`.


## Etapa 5 — Reportes y estadísticas
- Pestaña **Reportes**: filtros hoy, semana actual (lunes a domingo), mes actual y rango personalizado (hasta 366 días).
- Gráficos de barras y líneas para ventas de cafetería por hora/día; gráfico circular para distribución de ingresos registrados por actividad. Requiere internet para cargar Chart.js desde jsDelivr.
- Tarjetas de ingresos/egresos, tabla por actividad, productos más vendidos, métodos de pago y exportación CSV.
- La consulta lee registros paginados (hasta 20.000 por tabla y rango), no se limita a los últimos 200. Muestra advertencia si se alcanza el límite. Para conjuntos grandes se recomienda crear reportes SQL/RPC agregados en servidor.
- **No requiere SQL nuevo**. Reutiliza las tablas existentes y sus permisos RLS.
- **Limitaciones contables**: trilla se informa por separado, porque no hay campo de pago; compras/ventas de café especial no tienen estado de cobro; fechas son de registro. No es un estado financiero ni cálculo de utilidad.
- Para actualizar sin cambiar otros archivos de la etapa 4: copia `js/reportes.js`, reemplaza `js/app.js` y agrega el CSS de reportes al final de `css/estilos.css`. Es más sencillo abrir la carpeta completa de esta etapa y volver a colocar las claves públicas en `js/config.js`.


## Etapa 6: variedades de café y pedidos diarios

- En Administrar menú, crea cada variedad de café como producto separado, en categoría **Cafés**. Usa **Disponible / Agotado**. No se requiere SQL adicional: se reutiliza el campo `activo` de `menu_items`.
- El menú público por QR muestra solo productos disponibles; los agotados no pueden añadirse al carrito.
- Pedidos por mesa: pestañas **Hoy**, **Pendientes** y **Historial**. La fecha del día se calcula en zona horaria de Colombia (America/Bogota). Los pedidos históricos no se borran. Los pendientes de días anteriores permanecen en la pestaña Pendientes.
- Nota: la consulta de pedidos recupera los últimos 500; para un historial de muchos meses habrá que incorporar paginación.
- Antes de actualizar, respalda tu carpeta y copia tu propia configuración pública de Supabase a `js/config.js`. Nunca pongas claves `service_role` en el navegador.

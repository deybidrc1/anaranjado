# ANARANJADO
## Sistema web de gestión de información comercial y financiera

**Proyecto aplicado – Ingeniería de Sistemas**  
**Organización beneficiaria:** Asociación de Mujeres Emprendedoras de Oporapa, Huila.

---

## 1. Descripción general

ANARANJADO es una aplicación web desarrollada para apoyar la gestión de información comercial y financiera de la Asociación de Mujeres Emprendedoras de Oporapa.

La solución permite organizar y consultar información relacionada con las actividades de cafetería y trilladora, mediante módulos que facilitan el registro de ventas, compras, gastos, inventarios, pedidos, órdenes de trilla, movimientos de caja y reportes.

El sistema cuenta con dos sedes de trabajo independientes: **Cafetería** y **Trilladora**. Cada una dispone de módulos y consultas correspondientes a sus actividades, manteniendo la información organizada de acuerdo con su operación.

## 2. Tecnologías y servicios utilizados

- **HTML5:** estructura de las interfaces.
- **CSS3:** presentación y diseño visual.
- **JavaScript:** lógica de funcionamiento e interacción.
- **Supabase:** servicios de base de datos, autenticación y almacenamiento.
- **PostgreSQL:** gestión de la información relacional.
- **GitHub:** almacenamiento y control de versiones del código fuente.
- **Netlify:** publicación de la aplicación web.
- **Chart.js:** representación gráfica de estadísticas y reportes.

## 3. Organización funcional del sistema

### 3.1. Acceso y selección de sede

El ingreso se realiza mediante usuarios previamente registrados. Después de iniciar sesión, el usuario puede seleccionar la sede de trabajo:

- **Cafetería:** acceso a las operaciones comerciales de la cafetería.
- **Trilladora:** acceso a las operaciones relacionadas con trilla, inventario y comercialización de productos.

La sede seleccionada queda almacenada en el navegador para conservar la elección en el siguiente ingreso.

Los roles y permisos de acceso continúan siendo los definidos en la tabla `profiles` de Supabase. La selección de sede no crea usuarios ni modifica contraseñas.

### 3.2. Módulos de cafetería

La sede Cafetería dispone de funcionalidades para:

- Administración de productos, categorías y fotografías.
- Gestión del menú y disponibilidad de productos.
- Pedidos mediante códigos QR asociados a las mesas.
- Consulta de pedidos del día, pendientes e historial.
- Registro de ventas de cafetería.
- Gestión de cafés especiales.
- Registro de compras de café.
- Registro de gastos e insumos.
- Gestión de inventario.
- Apertura y cierre de caja diaria.
- Consulta de reportes comerciales y financieros.

### 3.3. Módulos de trilladora

La sede Trilladora dispone de los siguientes módulos:

- Órdenes de trilla.
- Gestión de inventario.
- Productos a la venta.
- Registro de ventas.
- Caja de trilladora.
- Reportes independientes de la sede.

En el inventario se pueden clasificar los artículos como cafés especiales, productos de venta o insumos.

Para realizar descuentos automáticos de existencias al registrar una venta, el artículo del inventario debe tener el mismo nombre que el producto del catálogo y contar con cantidad suficiente.

### 3.4. Gestión de productos y fotografías

El sistema permite registrar productos, asignarles categorías, establecer precios, cargar fotografías y controlar su disponibilidad.

Las variedades de café se pueden registrar como productos independientes dentro de la categoría **Cafés**.

Los estados Disponible y Agotado se gestionan mediante el campo `activo` de la tabla `menu_items`. Los productos agotados no se muestran como disponibles para realizar pedidos desde el menú público.

### 3.5. Pedidos mediante códigos QR

Los clientes pueden consultar el menú desde sus dispositivos móviles mediante el código QR asociado a cada mesa.

El menú permite filtrar los productos por categoría y conserva el carrito cuando el cliente cambia de categoría.

Desde el panel administrativo, los pedidos se organizan en las pestañas:

- **Hoy:** pedidos correspondientes a la fecha actual.
- **Pendientes:** pedidos que todavía requieren atención, incluidos los de días anteriores.
- **Historial:** consulta de pedidos anteriores.

La fecha de operación se calcula utilizando la zona horaria de Colombia (`America/Bogota`).

Los pedidos históricos se conservan y no se eliminan automáticamente.

### 3.6. Caja diaria por sede

El sistema dispone de mecanismos independientes de apertura y cierre de caja para Cafetería y Trilladora.

Cada sede puede registrar su base inicial, consultar las ventas correspondientes y realizar el cierre diario.

En la caja se presentan los valores de efectivo y los pagos realizados mediante otros métodos de manera separada.

Para la caja de cafetería, los pedidos de mesa únicamente se contabilizan cuando se encuentran marcados como Pagado.

El efectivo esperado se calcula de la siguiente manera:

**Efectivo esperado = Base inicial + Ventas en efectivo**

**Diferencia = Efectivo contado − Efectivo esperado**

Las transferencias y otros medios de pago no se incluyen en el efectivo físico.

Cada sede puede realizar su apertura y cierre de manera independiente en una misma fecha.

### 3.7. Reportes y estadísticas

El sistema dispone de consultas estadísticas para facilitar el seguimiento de las actividades comerciales.

Entre las funcionalidades se encuentran:

- Filtros por día, semana, mes y rango personalizado.
- Gráficos de barras y líneas.
- Gráficos circulares para distribución de ingresos.
- Consulta de ingresos y egresos registrados.
- Información de productos más vendidos.
- Consulta de métodos de pago.
- Comparación de ventas entre actividades y sedes.
- Exportación de información en formato CSV.

En Cafetería se encuentra disponible el reporte general de sedes, que permite consultar ventas de cafetería, cafés especiales, ventas de productos de trilladora y servicios de trilla.

En Trilladora se encuentra disponible un módulo de reportes correspondiente a los movimientos de esa sede.

---

## 4. Instalación y configuración

### 4.1. Requisitos

- Visual Studio Code.
- Navegador web actualizado.
- Extensión Live Server para pruebas locales.
- Proyecto configurado en Supabase.
- Acceso a los archivos del proyecto.
- Conexión a internet.

### 4.2. Configuración de Supabase

Abrir el archivo:

`js/config.js`

Configurar los siguientes datos:

- Project URL del proyecto de Supabase.
- Clave pública correspondiente al proyecto.

No incluir claves `service_role`, claves secretas ni contraseñas en los archivos que se ejecutan desde el navegador.

### 4.3. Configuración de la base de datos

La base de datos utiliza PostgreSQL mediante Supabase. Su estructura se ha complementado mediante scripts SQL correspondientes a las diferentes etapas del desarrollo.

Para una instalación desde una base de datos que ya tiene aplicadas las etapas anteriores, se deben conservar los scripts y respetar el orden de las migraciones.

**Migraciones principales:**

| Etapa | Archivo SQL | Función |
|---|---|---|
| Etapa inicial | `esquema.sql` | Creación de la estructura inicial. |
| Etapa 4 | `etapa4_diseno_caja.sql` | Diseño, categorías, fotografías y caja diaria. |
| Etapa 15 | `etapa15_sedes_trilladora.sql` | Incorporación de la separación entre Cafetería y Trilladora. |
| Etapa 16 | `etapa16_cajas_reportes_sedes.sql` | Cajas y reportes independientes por sede. |

**Importante:** los scripts deben ejecutarse según el estado actual de la base de datos. No se deben volver a ejecutar los esquemas iniciales ni las migraciones que ya fueron aplicadas.

Para una base de datos que ya cuenta con las etapas anteriores, la etapa 15 debe ejecutarse después de las modificaciones previas y la etapa 16 después de la etapa 15.

La etapa 5 y la etapa 6 no requieren migraciones SQL adicionales.

### 4.4. Ejecución local

1. Abrir la carpeta del proyecto en Visual Studio Code.
2. Verificar la configuración de `js/config.js`.
3. Localizar el archivo `index.html`.
4. Ejecutar mediante la extensión Live Server.
5. Iniciar sesión con un usuario previamente registrado.
6. Seleccionar la sede correspondiente para comenzar a utilizar sus módulos.

### 4.5. Publicación de la aplicación

La aplicación se encuentra preparada para su publicación mediante Netlify.

Para utilizar los códigos QR desde otros dispositivos es necesario publicar previamente la aplicación mediante una dirección HTTPS.

Las direcciones locales como `localhost` no funcionan para acceder desde otros celulares.

---

## 5. Base de datos y seguridad

La información se administra mediante Supabase y PostgreSQL.

El sistema utiliza mecanismos de autenticación, permisos y políticas de seguridad a nivel de fila (RLS), además de funciones de base de datos para determinadas operaciones.

La separación de sedes permite organizar las operaciones comerciales de acuerdo con el contexto de trabajo seleccionado.

Los roles y permisos continúan dependiendo de la configuración de usuarios existente en `profiles`.

### Almacenamiento de imágenes

Las fotografías de los productos se almacenan en un bucket público denominado `productos`.

Características:

- Tamaño máximo por fotografía: 2 MB.
- Formatos admitidos: JPG, PNG y WebP.
- Las fotografías son visibles públicamente desde el menú.
- La carga se realiza mediante usuarios autorizados.

No se deben almacenar documentos privados ni información confidencial en este espacio.

Cuando se reemplaza una fotografía, el archivo anterior no se elimina automáticamente. Si se requiere liberar espacio, los archivos deben administrarse desde Supabase Storage.

---

## 6. Actualizaciones y modificaciones implementadas

### Etapa 4 – Diseño, categorías, fotografías y caja diaria

Se incorporaron las funcionalidades para administrar categorías, fotografías de productos y caja diaria.

Se corrigió el botón Guardar producto el 27 de octubre de 2026.

Si aparecen errores relacionados con las columnas `categoria` o `imagen_url`, se debe verificar que la migración correspondiente esté aplicada.

Si falla la carga de fotografías, revisar el bucket público `productos` y sus políticas de acceso.

### Actualización – Categorías en pedidos por mesa

Se incorporaron filtros de categorías en el menú consultado mediante QR.

El carrito conserva los productos seleccionados cuando se cambia de categoría.

Esta actualización no requiere modificaciones de la base de datos. Para instalarla sobre la versión 4 corregida, basta con reemplazar `js/mesas.js`, conservando una copia de seguridad.

### Etapa 5 – Reportes y estadísticas

Se incorporó una pestaña de reportes con filtros para:

- Día actual.
- Semana actual, de lunes a domingo.
- Mes actual.
- Rango personalizado de hasta 366 días.

Se añadieron gráficos para consultar ventas por hora y día, distribución de ingresos por actividad, tarjetas de ingresos y egresos, productos más vendidos, métodos de pago y exportación CSV.

Los reportes consultan registros paginados, hasta 20.000 por tabla y rango. Si se alcanza el límite, se presenta una advertencia.

Para conjuntos de datos mayores se recomienda implementar consultas agregadas mediante SQL o funciones RPC en el servidor.

Esta etapa reutiliza las tablas existentes y sus permisos RLS. No requiere SQL nuevo.

### Etapa 6 – Variedades de café y pedidos diarios

Se incorporó la gestión de variedades de café como productos independientes dentro de la categoría Cafés.

Se utiliza el campo `activo` de `menu_items` para controlar la disponibilidad.

El menú público muestra únicamente los productos disponibles y evita agregar productos agotados al carrito.

Se organizaron los pedidos en las pestañas Hoy, Pendientes e Historial.

La consulta de pedidos recupera los últimos 500 registros. Para historiales extensos se requiere incorporar paginación.

Esta etapa no requiere modificaciones adicionales de la base de datos.

### Etapa 15 – Separación de cafetería y trilladora

Se incorporó la separación funcional de las dos sedes de trabajo.

Para aplicar esta actualización:

1. Realizar una copia de seguridad de Supabase.
2. Conservar la carpeta anterior del proyecto.
3. Ejecutar una sola vez `sql/etapa15_sedes_trilladora.sql`, después de las migraciones anteriores.
4. Publicar los archivos actualizados.
5. Conservar la configuración pública de Supabase en `js/config.js`.

Después de iniciar sesión, el usuario puede seleccionar Cafetería o Trilladora.

En Trilladora se habilitan los módulos de órdenes de trilla, inventario, productos a la venta y ventas.

En Cafetería permanecen las operaciones correspondientes a esta sede.

Se incorporó la opción Eliminar totalmente en Inventario y Administrar menú. La eliminación de productos del menú se bloquea cuando existen pedidos históricos asociados. En estos casos se puede marcar el producto como agotado para conservar la información.

Las órdenes antiguas quedan clasificadas como cafetería por defecto. Si existen órdenes correspondientes a la trilladora, se debe revisar y actualizar su campo `sede` en Supabase antes de utilizar el nuevo módulo.

La eliminación permanente de un artículo del inventario elimina su ficha actual de existencias, pero conserva el historial de movimientos.

### Etapa 16 – Cajas y reportes independientes por sede

Se incorporaron mecanismos independientes para la gestión de caja y consulta de reportes.

Para aplicar esta actualización:

1. Realizar un respaldo de la base de datos.
2. Ejecutar una sola vez `sql/etapa16_cajas_reportes_sedes.sql`, después de la etapa 15.
3. Reemplazar los archivos del proyecto.
4. Conservar las claves públicas de Supabase en `js/config.js`.

Los cambios principales son:

**Cafetería**
- Caja diaria correspondiente a las ventas de cafetería.
- Reporte general de sedes.
- Consulta de ventas y actividades comerciales.

**Trilladora**
- Caja independiente para ventas de productos de trilladora.
- Reportes correspondientes a los movimientos de esta sede.

Cada sede puede realizar su apertura y cierre en la misma fecha de forma independiente.

Las cajas existentes se conservan y quedan asignadas a cafetería. La migración no modifica ni elimina las ventas históricas.

---

## 7. Consideraciones y limitaciones

El sistema está orientado al apoyo de los procesos internos de la asociación. Por esta razón, deben tenerse en cuenta las siguientes consideraciones:

### Caja y movimientos financieros

- La versión actual no registra retiros de efectivo, devoluciones, propinas ni movimientos de caja ajenos a las ventas.
- No se realiza conciliación bancaria.
- No se bloquea el registro de ventas después del cierre.
- La diferencia de caja puede verse afectada por movimientos que no estén registrados en el sistema.
- Las cajas no contemplan todavía gastos pagados directamente desde efectivo, cartera ni otros ajustes.

### Reportes

- Los reportes presentan información registrada, no estados financieros oficiales.
- Los servicios de trilla se presentan como servicios registrados, no como pagos confirmados.
- Las compras y ventas de cafés especiales se basan en movimientos registrados y no incluyen un estado de cobro.
- Las fechas utilizadas corresponden a las fechas de registro.
- Los resultados no representan utilidad neta, balance contable ni declaración tributaria.
- No se incluyen todos los costos asociados al inventario.

### Pedidos

- La consulta de pedidos recupera hasta 500 registros.
- Se recomienda incorporar paginación para historiales de varios meses.
- Los pedidos QR requieren controles antiabuso adicionales antes de habilitar el servicio al público sin restricciones.

### Facturación

La aplicación no cuenta con integración de facturación electrónica de la DIAN.

---

## 8. Mantenimiento y recomendaciones

Para conservar la integridad de la información se recomienda:

1. Realizar respaldos periódicos de la base de datos.
2. Conservar copias del código fuente antes de actualizar los archivos.
3. Verificar las políticas RLS y los permisos de los usuarios.
4. No compartir claves secretas ni contraseñas.
5. Revisar el almacenamiento de fotografías.
6. Comprobar el funcionamiento de cada sede después de aplicar una migración.
7. Realizar pruebas con usuarios de prueba antes de trabajar con información real.
8. Conservar los scripts SQL de cada etapa como parte de la documentación técnica.

---

## 9. Información académica

**Nombre del proyecto:** ANARANJADO  
**Modalidad:** Proyecto aplicado  
**Programa académico:** Ingeniería de Sistemas  
**Institución:** Universidad Nacional Abierta y a Distancia – UNAD  
**Organización beneficiaria:** Asociación de Mujeres Emprendedoras de Oporapa, Huila.

**Propósito:** apoyar la organización y gestión de la información comercial y financiera de la asociación mediante una solución tecnológica adaptada a sus actividades de cafetería y trilladora.

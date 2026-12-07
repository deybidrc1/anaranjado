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

**Migraciones disponibles en el repositorio (orden numérico):**

| Orden | Archivo SQL | Función |
|---|---|---|
| 1 | [`esquema.sql`](sql/esquema.sql) | Estructura inicial y roles |
| 2 | [`etapa3_mesas_pedidos.sql`](sql/etapa3_mesas_pedidos.sql) | Mesas y pedidos QR |
| 3 | [`etapa4_diseno_caja.sql`](sql/etapa4_diseno_caja.sql) | Categorías, imágenes y caja |
| 4 | [`etapa8_detalles_pedidos.sql`](sql/etapa8_detalles_pedidos.sql) | Descripción histórica de pedidos |
| 5 | [`etapa9_productos_especiales.sql`](sql/etapa9_productos_especiales.sql) | Presentaciones de café |
| 6 | [`etapa10_registros_historicos.sql`](sql/etapa10_registros_historicos.sql) | Registros históricos |
| 7 | [`etapa11_inventario_contactos_tostion.sql`](sql/etapa11_inventario_contactos_tostion.sql) | Inventarios, contactos y tostión |
| 8 | [`etapa12_inventario_mejorado.sql`](sql/etapa12_inventario_mejorado.sql) | Ajustes exactos de inventario |
| 9 | [`etapa13_categorias_menu.sql`](sql/etapa13_categorias_menu.sql) | Categorías editables |
| 10 | [`etapa14_retirar_productos.sql`](sql/etapa14_retirar_productos.sql) | Retiro y reactivación de inventario |
| 11 | [`etapa15_sedes_trilladora.sql`](sql/etapa15_sedes_trilladora.sql) | Separación de sedes |
| 12 | [`etapa16_cajas_reportes_sedes.sql`](sql/etapa16_cajas_reportes_sedes.sql) | Caja y reportes por sede |

Antes de instalar, revisar los scripts y probar la secuencia en un proyecto Supabase separado. En una base existente, ejecutar únicamente las migraciones pendientes, después de respaldar los datos. Algunos scripts no son idempotentes. Las etapas 5 y 6 no requieren SQL adicional. Comprobar la configuración y el funcionamiento de la base de datos antes de publicar la aplicación.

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

### Etapa 1 – Estructura inicial

`sql/esquema.sql` define perfiles, roles, menú, ventas de cafetería, movimientos de café, órdenes de trilla, gastos y clientes. Habilita RLS y la función `my_role()`. Los usuarios se crean manualmente en Supabase Auth y se les asigna un perfil.

### Etapa 3 – Mesas, códigos QR y pedidos

`sql/etapa3_mesas_pedidos.sql` crea mesas con token UUID, pedidos y detalles. La función `crear_pedido_mesa` permite recibir pedidos públicos y valida la mesa y los productos. `actualizar_pedido_mesa` gestiona estados y registra ventas al marcar un pedido como pagado. La administración de mesas está reservada al rol administrador según las políticas del script.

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

### Etapa 8 – Detalles de pedidos

`sql/etapa8_detalles_pedidos.sql` añade la descripción del producto a `pedido_detalles` y actualiza la función de creación de pedidos. Conserva los registros anteriores; las descripciones originales que no se almacenaron no pueden recuperarse con certeza.

### Etapa 9 – Presentaciones de cafés especiales

`sql/etapa9_productos_especiales.sql` incorpora gramos por bolsa y cantidad de bolsas en `movimientos_cafe`, amplía la precisión de los kilogramos y valida cantidades positivas. No crea inventario por sí sola.

### Etapa 10 – Registros históricos

`sql/etapa10_registros_historicos.sql` crea una tabla independiente para digitalizar ingresos y gastos procedentes de cuadernos físicos, con fecha, actividad, concepto, valor y observaciones. Estos registros no alteran automáticamente la caja ni el inventario actual. La interfaz se encuentra en `js/historicos.js`.

### Etapa 11 – Inventarios, contactos y tostión

`sql/etapa11_inventario_contactos_tostion.sql` incorpora inventarios de cafetería y cafés especiales, historial de movimientos, proveedores y el campo de tipo de tostión. Incluye funciones para ajustes y creación de productos especiales. Los módulos `js/inventario.js` y `js/contactos.js` permiten gestionar existencias y contactos. El inventario parte del stock registrado al implementar la actualización.

### Etapa 12 – Inventario mejorado

`sql/etapa12_inventario_mejorado.sql` incorpora `establecer_inventario`, que valida cantidades y motivos, bloquea la fila durante el ajuste y registra el movimiento de auditoría. Requiere la etapa 11.

### Etapa 13 – Categorías editables

`sql/etapa13_categorias_menu.sql` crea `menu_categorias`, migra categorías existentes y establece políticas de lectura y edición. Permite gestionar categorías desde el módulo administrativo sin depender exclusivamente de una lista fija.

### Etapa 14 – Retiro y reactivación de productos

`sql/etapa14_retirar_productos.sql` añade el estado activo a los inventarios y la función `cambiar_estado_inventario`, que registra cambios de estado sin borrar ventas ni movimientos históricos. Requiere las etapas 11 y 12. La eliminación permanente se incorpora posteriormente en la etapa 15.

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
### Etapa 17 – Fortalecimiento de seguridad

**Archivo:** `sql/etapa17_fortalecimiento_seguridad.sql`

**Fecha:** 7 de diciembre de 2026.

- Revisión técnica de las 17 funciones SQL.
- Fortalecimiento de las validaciones de autorización en 11 funciones.
- Tratamiento explícito de roles nulos mediante COALESCE.
- Restricción de ejecución anónima de funciones administrativas.
- Conservación de los permisos necesarios para el menú público y los pedidos mediante QR.
- Verificación de las políticas RLS y pruebas de autorización por roles.
- Comprobación de los permisos de inserción de metadatos en el almacenamiento de imágenes.


## 7. Arquitectura y documentación técnica

```mermaid
flowchart LR
  U[Personal y clientes] --> N[Navegador / HTML CSS JavaScript]
  H[Netlify] --> N
  G[GitHub] --> H
  N --> A[Supabase Auth]
  N --> D[API y funciones RPC]
  D --> P[(PostgreSQL / RLS)]
  N --> S[Supabase Storage]
```

La aplicación utiliza una arquitectura cliente-servicios gestionados; sin servidor de aplicación propio. La selección de sede se conserva en el navegador y organiza los módulos, pero no constituye por sí sola una frontera de autorización. Las políticas de acceso se basan principalmente en roles, no en asignaciones individuales por sede.

### Estructura del repositorio

| Ruta | Responsabilidad |
|---|---|
| `index.html`, `css/estilos.css`, `img/` | Interfaz, estilos y recursos gráficos |
| `js/app.js`, `js/supabase.js`, `js/config.js` | Navegación, sesión, conexión y configuración pública |
| `js/cafeteria.js`, `js/menuadmin.js`, `js/mesas.js` | Ventas, menú y pedidos QR |
| `js/especiales.js`, `js/inventario.js`, `js/trilladora.js` | Café, existencias y operación de trilladora |
| `js/contactos.js`, `js/historicos.js` | Clientes, proveedores y registros históricos |
| `js/caja.js`, `js/reportes.js`, `js/reportes_sedes.js` | Caja y consultas estadísticas |
| `sql/` | Esquema y migraciones de base de datos |

### Tablas de la base de datos

| Área | Tablas |
|---|---|
| Acceso | `profiles` |
| Menú y pedidos | `menu_items`, `menu_categorias`, `mesas`, `pedidos_mesa`, `pedido_detalles` |
| Operaciones | `ventas_cafeteria`, `movimientos_cafe`, `ordenes_trilla`, `gastos`, `caja_diaria` |
| Inventarios | `inventario_cafeteria`, `inventario_especiales`, `inventario_movimientos` |
| Trilladora | `inventario_trilladora`, `productos_trilladora`, `ventas_trilladora` |
| Contactos e históricos | `clientes`, `proveedores`, `registros_historicos` |

### Acceso y seguridad

Los scripts definen los roles `admin`, `encargada` y `consulta`. Los tres pueden consultar registros autorizados; administrador y encargada pueden realizar operaciones de escritura según cada política o RPC. La creación y edición de mesas se reserva al administrador. El menú público y la creación de pedidos por token constituyen accesos específicos sin inicio de sesión. No debe habilitarse registro público de personal. Verificar las políticas y permisos efectivos en Supabase, especialmente las consultas anónimas que invocan `my_role()`.

### Consideraciones técnicas

- La caja de etapa 16 calcula efectivo esperado como base más ventas en efectivo de la sede; no descuenta gastos ni incluye automáticamente todos los movimientos de café o servicios de trilla. No equivale a una conciliación financiera integral.
- La separación por sede no demuestra aislamiento de datos entre usuarios de distintas sedes.
- Para realizar respaldos, exportar la base y conservar los archivos de Storage por separado; comprobar la restauración en un entorno de prueba antes de intervenir producción.
- Comprobar el funcionamiento de Supabase y Netlify después de cada actualización.

### Pruebas funcionales de referencia

| Prueba | Resultado esperado | Resultado obtenido |
|---|---|---|
| Inicio de sesión y roles | Acceso según perfil | Pendiente de registrar |
| Pedido QR | Pedido asociado a mesa activa y detalle correcto | Pendiente de registrar |
| Pago de pedido | Registro de venta sin duplicación | Pendiente de registrar |
| Ajuste de inventario | Cantidad actualizada y movimiento registrado | Pendiente de registrar |
| Caja por sede | Apertura y cierre independientes | Pendiente de registrar |
| Reportes | Filtros y totales coherentes con registros | Pendiente de registrar |
| Acceso no autorizado | Operación rechazada por políticas o RPC | Pendiente de registrar |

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

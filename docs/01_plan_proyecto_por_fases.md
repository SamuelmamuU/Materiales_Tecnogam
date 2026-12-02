# Plan de Proyecto por Fases — Sistema de Control de Materiales, Avances y Seguimiento de Proyecto

> Este documento está escrito para ser ejecutado por un agente de IA de forma secuencial, fase por fase, tarea por tarea. Cada tarea es unívoca, acotada y verificable. Antes de iniciar, el agente debe leer `02_tecnologias.md` (stack obligatorio) y `03_requerimientos.md` (qué debe cumplir cada entregable).

## Convenciones para el agente de IA

- **Repositorio**: monorepo con 3 paquetes: `apps/backend` (NestJS), `apps/web` (React), `apps/mobile` (Flutter).
- **Ramas**: `feature/<fase>-<tarea-corta>` (ej. `feature/f3-motor-contraste`). Un PR por tarea o por grupo pequeño de tareas relacionadas.
- **Commits**: convención `tipo(alcance): descripción` (`feat`, `fix`, `test`, `docs`, `chore`).
- **Definición de "hecho" (Definition of Done) por tarea**:
  1. Código implementado siguiendo el stack de `02_tecnologias.md`.
  2. Pruebas automatizadas cuando la tarea involucre lógica de negocio (unitarias en backend, widget/unit en Flutter).
  3. Endpoint documentado en Swagger/OpenAPI si aplica.
  4. Sin errores de lint/build.
  5. Si la tarea tiene una pantalla equivalente en el mockup (`mockup_app_control_materiales.html`), la UI implementada debe replicar los campos, estados y flujos ahí definidos — el mockup es la fuente de verdad visual.
- **Ambigüedad**: si una tarea es ambigua, el agente debe resolverla primero contra el mockup, luego contra `03_requerimientos.md`, y documentar la decisión tomada en el PR.
- **No agregar dependencias de pago** sin marcarlo explícitamente como excepción — ver restricción de costo en `03_requerimientos.md`.

---

## Fase 0 — Preparación del entorno (previa, no facturable al cliente)

| # | Tarea | Criterio de aceptación |
|---|---|---|
| 0.1 | Crear monorepo con carpetas `apps/backend`, `apps/web`, `apps/mobile`, `docs/` | Estructura versionada en Git, README raíz con instrucciones de arranque |
| 0.2 | Configurar Docker Compose local: PostgreSQL, Redis, MinIO | `docker compose up` levanta los 3 servicios sin errores |
| 0.3 | Configurar linters/formatters (ESLint+Prettier en backend/web, `dart format`+`flutter_lints` en mobile) | `lint` pasa en los 3 paquetes |
| 0.4 | Configurar GitHub Actions básico (build + lint + test por paquete) | Pipeline verde en la primera PR |

---

## Fase 1 — Base de Materiales (2–3 semanas)

**Objetivo:** dejar el catálogo maestro de materiales de la empresa listo, limpio y conectado al sistema.

| # | Tarea | Detalle | Criterio de aceptación |
|---|---|---|---|
| 1.1 | Auditar la base de datos de materiales existente | Exportar el catálogo actual, detectar duplicados, códigos huérfanos, unidades inconsistentes | Reporte de auditoría (`docs/auditoria-materiales.md`) con hallazgos y propuesta de normalización |
| 1.2 | Diseñar el modelo `Material` (catálogo maestro) | Campos: `id`, `codigo`, `descripcion`, `unidad`, `categoria`, `activo`, `created_at`, `updated_at` | Migración Prisma aplicada, tabla creada |
| 1.3 | Construir script ETL de importación | Del origen (Excel/BD existente) hacia PostgreSQL, con validación de duplicados por `codigo` | Ejecuta sin errores sobre el dataset real, reporta filas importadas/rechazadas |
| 1.4 | Definir el contrato de integración con el sistema de materiales existente | Documentar si es vía API, exportación periódica de archivo, o conexión directa a BD; documentar endpoints/tablas fuente | Documento de integración aprobado antes de continuar (dependencia crítica) |
| 1.5 | Implementar servicio de sincronización con el sistema de materiales existente | Job programado o endpoint on-demand que actualiza el catálogo maestro | Corrida de prueba trae cambios nuevos sin duplicar registros |
| 1.6 | Endpoint `GET /materials` con búsqueda y filtros | Filtro por código, descripción, categoría, estado activo | Devuelve resultados paginados y filtrados correctamente |
| 1.7 | Pruebas unitarias del modelo y del ETL | Casos: material duplicado, unidad inválida, campo vacío | Cobertura de los casos límite documentados en 1.1 |

---

## Fase 2 — Creación del Sistema Base (3–4 semanas)

**Objetivo:** arquitectura, autenticación, control de acceso y ambiente de despliegue funcionando.

| # | Tarea | Detalle | Criterio de aceptación |
|---|---|---|---|
| 2.1 | Inicializar backend NestJS | Módulos base: `AuthModule`, `UsersModule`, `ProjectsModule`, `MaterialsModule` | Servidor arranca, `GET /health` responde 200 |
| 2.2 | Configurar Prisma + PostgreSQL | Esquema inicial de acuerdo al modelo de datos completo (ver `03_requerimientos.md`) | `prisma migrate dev` corre sin errores |
| 2.3 | Implementar autenticación JWT + refresh tokens | Endpoints: `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout` | Login válido devuelve access+refresh token; token expirado se renueva |
| 2.4 | Implementar RBAC | Roles: `administrador`, `supervisor`, `trabajador`, `cliente`. Guard `@Roles()` por endpoint | Endpoint protegido rechaza rol no autorizado con 403 |
| 2.5 | Implementar scoping por proyecto | Guard/middleware que valida pertenencia usuario-proyecto en cada request con `projectId` | Usuario sin acceso al proyecto recibe 403 aunque el rol sea correcto |
| 2.6 | Documentar API con Swagger/OpenAPI | Servido en `/docs` | Todos los endpoints de Fase 1–2 documentados |
| 2.7 | Configurar entorno de staging | Provisionar VM en Oracle Cloud (Always Free), Docker Compose en producción, dominio + HTTPS (Let's Encrypt o túnel Cloudflare) | Staging accesible por HTTPS con login funcional |
| 2.8 | Inicializar app web React | Estructura de carpetas por feature, routing, cliente HTTP (React Query) apuntando al backend | Pantalla de login renderiza y autentica contra el backend real |
| 2.9 | Inicializar app Flutter (solo Android) | Estructura data/domain/presentation, configuración de entorno (dev/staging), target exclusivo Android | App compila en Android/emulador Android y hace login contra staging |

---

## Fase 3 — Declaración y Control de Materiales (3–4 semanas)

**Objetivo:** motor de contraste cotizado / capturado / recibido, y reporte resumen al cliente.

| # | Tarea | Detalle | Criterio de aceptación |
|---|---|---|---|
| 3.1 | Modelar `MaterialCotizado`, `MaterialCapturado`, `MaterialExtra`, `DeclaracionMaterial` | `DeclaracionMaterial` con estado enum: `declarado_cliente`, `declarado_cotizado`, `real_recibido` | Migraciones aplicadas, relaciones con `Proyecto` y `Material` correctas |
| 3.2 | Endpoint de carga de listado cotizado por proyecto | Importación desde Excel/CSV | Carga masiva sin duplicar materiales ya cotizados en el proyecto |
| 3.3 | Endpoint de registro de material capturado en campo | Consumido por la app móvil (ver Fase 6) | Registra cantidad, fecha, ubicación, evidencia, proyecto |
| 3.4 | Endpoint de registro de materiales extra | Fuera del alcance cotizado original | Se marca automáticamente como "fuera de alcance" |
| 3.5 | Pantalla web "Declaración de materiales" | Tabla editable con los 3 estados, filtrable por proyecto | Un usuario admin/supervisor puede declarar un material en los 3 estados desde la UI |
| 3.6 | Motor de contraste automático | Compara cotizado vs. capturado vs. recibido; calcula "dentro de alcance" / "fuera de alcance" por material | Ante un material no cotizado con captura, el sistema lo marca "fuera de alcance" automáticamente |
| 3.7 | Endpoint de resumen/traducción del listado para el cliente | Arma un reporte simplificado sin datos operativos internos | Reporte solo expone campos permitidos para el rol Cliente (ver RNF de roles) |
| 3.8 | Pruebas de integración del motor de contraste | Casos: material no cotizado, cantidad excedida, material duplicado en dos declaraciones | Casos límite cubiertos y documentados |

---

## Fase 4 — Usuarios y Proyectos (3 semanas)

**Objetivo:** administración de usuarios, proyectos, plan de trabajo e hitos.

| # | Tarea | Detalle | Criterio de aceptación |
|---|---|---|---|
| 4.1 | CRUD de usuarios | Alta, baja, edición, asignación de rol | Solo Administrador puede ejecutar estas operaciones |
| 4.2 | Asignación usuario-proyecto (N:M) | Tabla intermedia `ProjectMembers` | Un usuario solo ve proyectos donde tiene membresía |
| 4.3 | CRUD de proyectos | Nombre, cliente, fecha inicio, fecha fin estimada | Replica el flujo de la pantalla "Crear proyecto" del mockup |
| 4.4 | CRUD de hitos por proyecto | Nombre, fecha objetivo, estatus | Se pueden agregar/editar/eliminar hitos desde la pantalla de creación de proyecto |
| 4.5 | Pantalla web "Proyectos" (Administrador) | Listado, filtros, acceso a detalle/edición | Administrador ve todos los proyectos |
| 4.6 | Pantalla web/móvil "Proyectos" (Trabajador/Supervisor) | Solo proyectos asignados, plan de trabajo visible | Un trabajador no ve proyectos donde no está asignado |
| 4.7 | Pruebas de control de acceso por proyecto | Usuario A no debe poder leer/escribir datos del proyecto B | Intento cruzado devuelve 403 |

---

## Fase 5 — Pantalla de Avances (2–3 semanas)

**Objetivo:** registrar avances planeados y no planeados, incluyendo ambos en un mismo reporte de captura.

| # | Tarea | Detalle | Criterio de aceptación |
|---|---|---|---|
| 5.1 | Modelar entidad `Avance` y `AvanceItem` | `Avance` (proyecto, fecha, frente, autor) tiene N `AvanceItem` con `tipo` (planeado/no_planeado), `subtipo` (retrabajo/extra/modificacion, solo si no_planeado), `material_id` o `material_manual`, `cantidad` | Un mismo `Avance` admite items planeados y no planeados mezclados |
| 5.2 | Endpoint `POST /avances` que acepta ambos apartados en un solo payload | Replica el mockup: sección "Avance planeado" (material de catálogo) + sección "Avance no planeado" (subtipo + material manual) | Un solo request puede crear un avance con 2 items planeados y 1 no planeado, por ejemplo |
| 5.3 | Validación de negocio | Material manual obligatorio solo si `tipo=no_planeado`; `material_id` obligatorio si `tipo=planeado` | Rechaza payloads inconsistentes con error claro |
| 5.4 | Pantalla web de consulta de avances | Filtros por proyecto, tipo, subtipo, rango de fecha | Lista y permite exportar |
| 5.5 | Cálculo de avance acumulado y diario por proyecto | Job/función que agrega `AvanceItem` por fecha y por proyecto | Alimenta correctamente los dashboards de Fase 7 (vista general y vista diaria) |

---

## Fase 6 — App de Campo Offline (5–6 semanas)

**Objetivo:** captura 100% funcional sin conexión, con sincronización automática.

| # | Tarea | Detalle | Criterio de aceptación |
|---|---|---|---|
| 6.1 | Configurar SQLite local (Drift) | Tablas espejo: avances, avance_items, incidentes, tiempos_muertos, cola_sincronizacion | Esquema local coherente con el backend |
| 6.2 | Pantalla de login offline-aware | Selector de rol, sesión persistida localmente | Login exitoso sin red si ya hubo sesión previa cacheada |
| 6.3 | Pantalla de captura diaria — encabezado | Proyecto, Fecha, Frente | Valores persistidos localmente antes de guardar el registro completo |
| 6.4 | Pantalla de captura diaria — apartado "Avance planeado" | Selector de material de catálogo (sincronizado localmente), cantidad, botón "Agregar" que suma a una lista editable | Se pueden agregar N materiales planeados a un mismo registro |
| 6.5 | Pantalla de captura diaria — apartado "Avance no planeado" | Subtipo (retrabajo/extra/modificación), material en texto libre, cantidad, botón "Agregar" con su propia lista | Se pueden agregar N materiales no planeados, independientes de los planeados |
| 6.6 | Guardado combinado del registro | Un solo botón "Guardar captura" persiste ambos apartados como un único `Avance` con sus `AvanceItem` | Registro local queda completo y marcado como `pendiente_sincronizacion` |
| 6.7 | Captura de evidencia fotográfica | Cámara nativa, almacenamiento local vinculado al registro | Foto se asocia correctamente al avance/incidente correspondiente |
| 6.8 | Georreferenciación automática | GPS al momento de la captura | Coordenadas guardadas junto al registro sin intervención manual |
| 6.9 | Pantalla de incidentes | Categorías configurables (traídas del catálogo sincronizado) | Registro de incidente funciona offline |
| 6.10 | Pantalla de tiempos muertos | Causa, duración, frente | Registro funciona offline |
| 6.11 | Motor de sincronización | Cola local + detección de conectividad (Wi-Fi/datos) + envío batch al backend | Al recuperar conexión, todos los registros pendientes se envían sin duplicarse |
| 6.12 | Resolución de conflictos | Comparación por timestamp/versión; bitácora de auditoría de cambios | Conflicto simulado (mismo registro editado en 2 dispositivos) se resuelve sin pérdida de datos |
| 6.13 | Indicador visual de estado de sincronización | Badge "Sin conexión" / "Sincronizado" en cada pantalla relevante | Refleja en tiempo real el estado real de la cola |
| 6.14 | Prueba de campo controlada | Captura continua 24–48h en modo avión, luego reconexión | 100% de los registros capturados aparecen en el backend tras sincronizar |

---

## Fase 7 — Dashboards Tecnogam y Cliente (4–5 semanas)

**Objetivo:** visualización de métricas con vista general y vista diaria consistentes en todo el panel.

| # | Tarea | Detalle | Criterio de aceptación |
|---|---|---|---|
| 7.1 | Endpoints de métricas agregadas | Avance (general/diario), material instalado, incidentes abiertos, tiempo muerto — parametrizados por proyecto y por fecha | Devuelven datos correctos para ambos modos |
| 7.2 | Toggle global "Vista general / Vista diaria" | Un solo control que reconfigura tarjetas de métricas, gráfica, panel de incidentes y tabla de proyectos | Cambiar el toggle actualiza *todos* los componentes de la pantalla de forma consistente, sin mezclar datos de ambos modos |
| 7.3 | Gráfica "Avance planeado vs. real" — modo acumulado | Diagrama de áreas de doble línea (planeado/real) por semana | Coincide con los datos agregados de 7.1 |
| 7.4 | Gráfica "Avance planeado vs. real" — modo diario | Barras agrupadas planeado/real por periodo | Coincide con los datos agregados de 7.1 |
| 7.5 | Panel de incidentes | "Últimos incidentes" (vista general) / "Incidentes de hoy" (vista diaria) | Cambia de contenido y título según el toggle |
| 7.6 | Tabla de proyectos | Columna "Avance" (general) o "Avance hoy" (diario) según el toggle | Refleja el modo activo |
| 7.7 | Dashboard Cliente | Avance total, estado de materiales (cotizado/recibido/instalado), resumen de materiales con badge dentro/fuera de alcance | Solo expone los campos permitidos para el rol Cliente |
| 7.8 | Exportación de reporte cliente | PDF/Excel con el resumen del Dashboard Cliente | Archivo descargable coherente con lo mostrado en pantalla |
| 7.9 | Prueba de carga ligera | Simular 10 usuarios concurrentes sobre 4 proyectos activos | Tiempos de respuesta aceptables (< 1s en endpoints de dashboard) |

---

## Fase 8 — Pruebas, Ajustes y Despliegue (2–3 semanas)

**Objetivo:** salida a producción confiable.

| # | Tarea | Detalle | Criterio de aceptación |
|---|---|---|---|
| 8.1 | Pruebas end-to-end de flujos críticos | Captura offline → sincronización → declaración → dashboard | Flujo completo sin errores ni pérdida de datos |
| 8.2 | Matriz de pruebas de control de acceso | Los 4 roles × todos los módulos | Ningún acceso indebido detectado |
| 8.3 | Pruebas de conectividad intermitente | Simulación de wifi intermitente/modo avión en la app móvil | Sin duplicados ni pérdida de registros |
| 8.4 | Piloto con usuarios reales | 1 trabajador, 1 supervisor, 1 administrador | Retroalimentación documentada y ajustes de UX aplicados |
| 8.5 | Respaldos automáticos | `pg_dump` programado hacia almacenamiento de objetos (MinIO/Oracle Object Storage) | Restauración de prueba exitosa desde un respaldo reciente |
| 8.6 | Monitoreo y alertas | Grafana + Prometheus o Sentry (capa gratuita) | Alerta de prueba disparada correctamente |
| 8.7 | Manual de usuario por rol | Documento breve por perfil (Trabajador, Supervisor, Administrador, Cliente) | Entregado y validado con el cliente |
| 8.8 | Capacitación a usuarios finales | Sesión por rol | Registro de asistencia y dudas resueltas |
| 8.9 | Despliegue a producción | Checklist de salida a producción (variables de entorno, dominio, HTTPS, respaldos activos, monitoreo activo) | Sistema operando en producción con los 4 roles funcionando |
| 8.10 | Plan de soporte post-lanzamiento | Ventana de garantía, canal de reporte de incidencias | Documento acordado con el cliente |

---

## Fase 9 — Ajustes Operativos, Seguridad de Sesión y Reglas de Negocio

**Fecha de Planificación y Realización:** 13 de Octubre de 2026  
**Objetivo:** Extender la duración de sesión, restringir estrictamente el scoping y permisos de supervisores, implementar culminación y bloqueo de proyectos, corregir desfase de fechas en hitos, y agregar datos de contacto y visibilidad de contraseñas.

| # | Tarea | Detalle | Fecha | Estado | Criterio de Aceptación |
|---|---|---|---|---|---|
| 9.1 | **Extensión de Sesión y Manejo de JWT** | Ampliar la vigencia del Access Token de 15 minutos a 24 horas (`JWT_ACCESS_EXPIRATION="24h"`) y Refresh Token a 30 días. En Web, implementar interceptor para refrescar token automáticamente en 401 sin expulsar al usuario. | 13/10/2026 | ✅ Completado | El usuario puede permanecer autenticado por horas operando la app sin desconexiones repentinas. |
| 9.2 | **Scoping Estricto para Supervisores** | Revertir el acceso global de supervisores en `projects.service.ts` (`findAllForUser`) y `project.guard.ts`. Los supervisores solo acceden a proyectos donde tienen membresía en `miembros_proyecto`. | 13/10/2026 | ✅ Completado | Un supervisor no asignado recibe 403 y no ve proyectos ajenos en su selector ni en su catálogo. |
| 9.3 | **Pantalla de Espera (Esqueleto Vacío)** | Cuando un usuario (supervisor/trabajador) no tenga proyectos asignados, mostrar una vista esqueleto limpia con el mensaje: *"esperando el supervisor te asigne un proyecto"*. | 13/10/2026 | ✅ Completado | La interfaz muestra claramente el estado de espera y orientación para el usuario sin proyectos activos. |
| 9.4 | **Confirmación de Proyecto Culminado y Bloqueo Operativo** | Botón en cabecera/ficha técnica (solo para Administrador) para confirmar culminación. Al culminar, el backend y frontend bloquean creación, modificación y eliminación de avances, hitos, materiales e incidencias. | 13/10/2026 | ✅ Completado | Proyecto culminado pasa a modo solo lectura; cualquier intento de mutación devuelve error 400 descriptivo. |
| 9.5 | **Botón de Visualización de Contraseña** | Agregar alternador mostrar/ocultar contraseña (icono de ojo `Eye` / `EyeOff`) en todos los campos de contraseña restantes (modal de creación/edición de usuario en Web y asegurar en Login). | 13/10/2026 | ✅ Completado | El usuario puede alternar la visibilidad de texto plano/oculto de la contraseña con un solo clic. |
| 9.6 | **Permisos de Modificación de Avances por Autor** | En `updateAvanceItem` y `deleteAvanceItem`, validar que si el rol es `supervisor`, el registro pertenezca a `autorId === user.id`. El `administrador` mantiene control total sobre cualquier registro. | 13/10/2026 | ✅ Completado | Supervisor no puede editar ni borrar avances de otro colega; la UI solo muestra botones de acción en sus propios registros. |
| 9.7 | **Ficha de Proyecto Exclusiva para Administrador** | Restringir `PUT /projects/:projectId` a `@Roles('administrador')`. El botón "Editar Ficha" en el frontend solo se muestra si `user.rol === 'administrador'`. | 13/10/2026 | ✅ Completado | Un supervisor no puede modificar fichas técnicas, plazos, líderes ni logos de ningún proyecto. |
| 9.8 | **Corrección de Desfase de Zona Horaria en Hitos** | Corregir parsing y visualización de fechas en hitos (`fechaObjetivo`) para evitar que `2026-09-02` se visualice como `1 de septiembre` debido a medianoche UTC vs huso horario local. | 13/10/2026 | ✅ Completado | La fecha visualizada coincide exactamente con el día seleccionado al crear o editar el hito. |
| 9.9 | **Registro de Fecha de Culminación de Hitos** | Agregar columna `fecha_completado` al modelo `Hito`. Al marcar un hito como completado, almacenar automáticamente la fecha y hora de culminación y mostrarla en la interfaz. | 13/10/2026 | ✅ Completado | Hitos completados muestran la fecha en que se marcaron como completados. |
| 9.10 | **Teléfono del Líder Cliente en Ficha de Proyecto** | Agregar campo `telefono_lider_cliente` en el modelo `Proyecto`, DTOs de creación/edición, formulario de ficha técnica y visualización en la cabecera del proyecto. | 13/10/2026 | ✅ Completado | Administrador puede registrar y consultar el teléfono de contacto del líder del cliente en la ficha técnica. |

---

## Fase 10 — Pestañas Especializadas de Avances (Instrumentación, Válvulas y Motor) y Auditoría Celda por Celda

**Fecha de Planificación y Realización:** 17 de Octubre de 2026  
**Objetivo:** Incorporar al módulo "Historial de Avances" 3 pestañas especializadas de avance de obra basadas en `docs/Tabla de Avances.xlsx` (**Instrumentación**, **Válvulas** y **Motor**), implementando segregación de datos entre Administrador (columnas de especificación técnica con cabecera negra) y Supervisor (columnas de avance en planta con cabecera naranja), auditoría celda por celda a nivel de base de datos con timestamps y autor visible exclusivamente para Administradores, y exportación a Excel (.xlsx) con estilización fiel y filtrado de auditoría por rol.

| # | Tarea | Detalle | Fecha | Estado | Criterio de Aceptación |
|---|---|---|---|---|---|
| 10.1 | **Extracción y Validación de Esquemas desde Excel** | Inspeccionar y validar los encabezados, jerarquías y tipos de datos de las hojas `INSTRUMENTACION`, `VALVULAS` y `MOTOR` en `docs/Tabla de Avances.xlsx`. Separar columnas negras (Administrador) y naranjas (Supervisor). | 17/10/2026 | ✅ Completado | Mapeo 100% fiel de nombres, orden y tipos sin invenciones ni omisiones. |
| 10.2 | **Modelo de Datos y Auditoría Celda por Celda en Prisma** | Crear modelos `AvanceInstrumentacion`, `AvanceValvula` y `AvanceMotor` con llaves foráneas a `Proyecto`, campo `celdasAudit: Json?` para O(1) lectura de autor/timestamp por celda naranja, y tabla `AvanceCeldaAuditoria` para historial inmutable. | 17/10/2026 | ✅ Completado | Migración Prisma ejecutada exitosamente en PostgreSQL. |
| 10.3 | **Seed / Carga Inicial de Filas desde Excel** | Crear script o endpoint administrativo para sembrar o importar las filas base de especificaciones técnicas (columnas negras) correspondientes a cada hoja para los proyectos activos. | 17/10/2026 | ✅ Completado | Los proyectos cargan las especificaciones técnicas completas del catálogo del Excel. |
| 10.4 | **Endpoints de Consulta con Filtrado RBAC de Auditoría** | Endpoints `GET /projects/:projectId/avances-especializados/:modulo`. Si el usuario es Administrador, retorna el payload enriquecido con `celdasAudit`. Si el usuario es Supervisor o Trabajador, remueve completamente los metadatos de auditoría. | 17/10/2026 | ✅ Completado | Un supervisor no recibe fechas ni autores de auditoría en la respuesta HTTP bajo ninguna circunstancia. |
| 10.5 | **Endpoints de Modificación con Validación Estricta de Columnas** | `PUT /projects/:projectId/avances-especializados/:modulo/rows/:rowId`. Valida que si el rol es `supervisor`, el request SOLO contenga claves de columnas naranjas; de lo contrario devuelve 403. Registra autor y timestamp en auditoría. | 17/10/2026 | ✅ Completado | Intentos de supervisores de modificar columnas negras son rechazados por el backend. Modificaciones de celdas naranjas quedan auditadas. |
| 10.6 | **Generador de Exportación Excel (.xlsx) con Estilos y RBAC** | `GET /projects/:projectId/avances-especializados/:modulo/export` utilizando `exceljs`. Encabezados negros con texto blanco, encabezados naranjas con texto blanco. Para Administradores, incluye columnas de auditoría adyacentes; para Supervisores, las excluye. | 17/10/2026 | ✅ Completado | Descarga archivo `.xlsx` estéticamente idéntico al diseño corporativo y con control estricto de visibilidad de auditoría. |
| 10.7 | **Sub-pestañas en Frontend (Historial de Avances)** | En `App.tsx`, agregar barra de sub-navegación dentro de "Historial de Avances": `Bitácora Diaria`, `Instrumentación`, `Válvulas`, `Motor`. Renderizar tablas con diseño industrial moderno y colores distintivos de encabezados (negro/naranja). | 17/10/2026 | ✅ Completado | La interfaz permite alternar fluidamente entre las 4 sub-pestañas respetando el diseño responsivo. |
| 10.8 | **Modo de Reporte de Avance, Edición y Visualización de Auditoría** | Celdas en modo solo-lectura por defecto. Botón "Reportar avance" habilita edición exclusivamente en celdas naranjas con barra de guardado por lote. Para Administradores, toggle "Ver auditoría" para inspeccionar autor y fecha de cada celda. | 17/10/2026 | ✅ Completado | Supervisor puede reportar avance de manera intuitiva y segura; Administrador audita cada modificación en tiempo real. |

---

## Fase 11 — Control de Jornada Laboral, Tiempos Muertos en Campo y Optimización de Checklists y KPIs Especializados

**Fecha de Planificación y Realización:** 26 de Octubre de 2026  
**Objetivo:** Implementar el sistema integral de control de jornadas y cronómetro de tiempos muertos para supervisores en campo, incorporar KPIs de avance técnico para Instrumentación, Válvulas y Motores en el Dashboard General, y optimizar la usabilidad de las columnas de avance convirtiendo selectores a casillas de verificación de estado rápido (Listo/Pendiente).

| # | Tarea | Detalle | Fecha | Estado | Criterio de Aceptación |
|---|---|---|---|---|---|
| 11.1 | **Checkbox en Comisioning de Válvulas** | En la pestaña de Válvulas, transformar la columna `Comisioning` de dropdown a checkbox interactivo de alternancia rápida (`Listo (1)` / `Pendiente (0)`). Asegurar retrocompatibilidad con valores históricos. | 26/10/2026 | ✅ Completado | La celda se edita con un solo clic mostrando visualmente su estado y se guarda como `'1'` o `'0'`. |
| 11.2 | **Checkboxes en Conexión Planta y Tablero de Instrumentación** | En la pestaña de Instrumentación, transformar las columnas `Conexión Planta` y `Conexión Tablero` de dropdowns a checkboxes (`Listo (1)` / `Pendiente (0)`). Preservar compatibilidad con registros existentes. | 26/10/2026 | ✅ Completado | Ambas columnas se editan con botones de verificación rápida idénticos al resto de la tabla. |
| 11.3 | **Cálculo de KPIs de Avance Especializado en Backend** | En `projects.service.ts` (`getDashboardData`), calcular métricas de avance de obra para Instrumentación, Válvulas y Motores: porcentaje global de avance, equipos totales y equipos completados. | 26/10/2026 | ✅ Completado | La respuesta HTTP `/dashboard` incluye los objetos `avanceInstrumentacion`, `avanceValvulas` y `avanceMotores`. |
| 11.4 | **Visualización de Nuevos KPIs en Dashboard Frontend** | En `App.tsx` (`activeTab === 'kpis'`), integrar las tarjetas de KPIs para Instrumentación, Válvulas y Motores con barras de progreso y conteo de equipos, conviviendo con los 4 KPIs existentes. | 26/10/2026 | ✅ Completado | Las 7 tarjetas de KPIs se visualizan armónicamente en el Dashboard con diseño responsivo. |
| 11.5 | **Modelado de Jornada Laboral y Eventos de Tiempo en Prisma** | Definir modelos `JornadaLaboral` y `JornadaEvento` con enum `EstadoJornada` (`TRABAJANDO`, `TIEMPO_MUERTO`, `COMIDA`, `FINALIZADA`), acumuladores de horas trabajadas, tiempo muerto y comida, y marca de último cambio de estado. | 26/10/2026 | ✅ Completado | Esquema de Prisma ampliado de forma estrictamente aditiva sin afectar datos previos. |
| 11.6 | **Módulo y Endpoints Backend para Jornada y Tiempos Muertos** | Implementar `JornadasModule`, `JornadasService` y `JornadasController`: endpoints para iniciar jornada, conmutar estados (trabajo/tiempo muerto/comida), finalizar jornada y consultar la jornada activa del día. | 26/10/2026 | ✅ Completado | Endpoints protegidos con `JwtAuthGuard` y `ProjectGuard` con validaciones de transiciones de estado. |
| 11.7 | **Sincronización Automática con Bitácora de Tiempos Muertos** | Al acumularse tiempo muerto durante la jornada, sincronizar automáticamente el acumulado con la tabla `tiempos_muertos` del proyecto para reflejarse en los reportes y KPI global de horas perdidas. | 26/10/2026 | ✅ Completado | Las horas de tiempo muerto del supervisor se reflejan automáticamente en el Dashboard general. |
| 11.8 | **Widget Interactivo de Jornada y Cronómetro en Vivo** | En Frontend Web, crear panel de control con reloj en tiempo real que calcule y muestre segundos/minutos/horas trabajadas y tiempo muerto, ocultando el tiempo de comida para privacidad. | 26/10/2026 | ✅ Completado | El supervisor observa su cronómetro en vivo y puede alternar entre trabajar, pausar y comer sin recargar la página. |
| 11.9 | **Botones de Control y Estados Excluyentes de Jornada** | Integrar botones: *"Iniciar Jornada"*, *"Pausar Trabajo (Tiempo Muerto)"*, *"Hora de Comida"* (no suma a trabajo ni a tiempo muerto), *"Reanudar Trabajo"* y *"Finalizar Jornada"*. | 26/10/2026 | ✅ Completado | Cada botón transiciona al estado correspondiente y calcula con exactitud los deltas temporales. |
| 11.10 | **Historial y Bitácora Diaria de Jornadas por Proyecto** | Mostrar historial de jornadas pasadas clasificadas por supervisor, fecha, total de horas trabajadas y horas de tiempo muerto, accesible para administradores y supervisores. | 26/10/2026 | ✅ Completado | Administradores y supervisores pueden auditar los tiempos invertidos y paros de cada jornada. |

---

## Fase 12 — Aplicación Móvil para Supervisores: Control de Jornada en Campo, Avances Técnicos y Configuración de Conexión

**Fecha de Planificación y Realización:** 26 de Octubre de 2026  
**Objetivo:** Extender todas las funcionalidades recientes a la aplicación móvil Flutter para supervisores: control ergonómico de jornada y tiempos muertos con cronómetros en tiempo real, captura de avances especializados (Instrumentación, Válvulas y Motores) con casillas de verificación rápida (1 toque), configuración dinámica de la URL del servidor backend (Render en la nube / localhost / red local) y suite completa de pruebas unitarias y de widgets.

| # | Tarea | Detalle | Fecha | Estado | Criterio de Aceptación |
|---|---|---|---|---|---|
| 12.1 | **Configuración Dinámica de Servidor en Móvil** | Crear `ApiConfig` y selector de servidor en `LoginScreen` (Render producción, localhost Android o IP de red local) almacenado en `SharedPreferences`. | 26/10/2026 | ✅ Completado | El usuario puede alternar de servidor sin recompilar la app. |
| 12.2 | **Módulo de Control de Jornada Móvil** | Crear `ControlJornadaScreen` y servicio `JornadaService`: cronómetro en tiempo real (segundo a segundo) de tiempo trabajado y tiempo muerto, omitiendo tiempo de comida en pantalla. Botonera de campo con botones táctiles grandes. | 26/10/2026 | ✅ Completado | Los supervisores inician turno, pausan por tiempo muerto, van a comer y finalizan jornada en tiempo real. |
| 12.3 | **Pantalla de Avance Especializado Móvil** | Crear `CaptureAvanceEspecializadoScreen`: navegación por módulos (Instrumentación, Válvulas, Motor), visualización de tags y checkboxes táctiles (Listo/Pendiente) para todas las etapas de obra con guardado y sincronización. | 26/10/2026 | ✅ Completado | Los supervisores marcan avance con un solo toque y los datos se actualizan en el backend. |
| 12.4 | **Renovación del Dashboard Móvil** | Integrar en `DashboardScreen` tarjeta de estado en vivo de jornada de hoy y accesos directos intuitivos hacia Control de Jornada y Avances Especializados. | 26/10/2026 | ✅ Completado | La pantalla principal presenta de forma clara los tiempos de jornada y las opciones de captura en campo. |
| 12.5 | **Pruebas Unitarias y de Widgets Móviles** | Crear pruebas exhaustivas en `apps/mobile/test/` para lógica de jornada, formato de horas, cálculo de deltas, alternancia de checkboxes de avance y renderizado de widgets. | 26/10/2026 | ✅ Completado | `flutter test` y `flutter analyze` pasan al 100% con 0 incidencias. |

---

## Fase 13 — Habilitación Móvil de Avances Especializados, Rediseño UX de Campo y Nuevos Módulos (Trayectorias y Luminarias)

**Fecha de Planificación y Realización:** 2 de Diciembre de 2026  
**Objetivo:** Corregir la carga y guardado de Avances Especializados en la aplicación móvil Flutter, rediseñar su interfaz para operación cómoda y ergonómica en campo (toggles grandes en 2 columnas, selectores tri-estado de un toque, filtros de estado y hoja modal para captura de metros/notas), e incorporar las nuevas tablas especializadas de **Trayectorias** y **Luminarias, Contactos y Apagadores** en base de datos, Backend, Web y Móvil.

| # | Tarea | Detalle | Fecha | Estado | Criterio de Aceptación |
|---|---|---|---|---|---|
| 13.1 | **Modelado Prisma de Trayectorias y Luminarias** | Agregar modelos `AvanceTrayectoria` (10 etapas de ruta/cableado/campo/tablero + notas) y `AvanceLuminaria` (3 etapas tri-estado `Pendiente/Listo/No Aplica` + montaje/conexión/prueba + notas) vinculados en cascada a `Proyecto`. | 02/12/2026 | ✅ Completado | Esquema sincronizado en Neon PostgreSQL mediante `prisma db push`. |
| 13.2 | **Extensión CRUD, CSV, Excel y KPIs Backend** | Habilitar endpoints `/avances-especializados/trayectorias` y `/luminarias` (CRUD admin, importación y plantilla CSV, exportación Excel con auditoría admin y sembrado de ejemplo). Integrar métricas en `/dashboard`. | 02/12/2026 | ✅ Completado | Supervisores actualizan solo columnas naranjas; Admin conserva CRUD completo y métricas se reflejan en Dashboard. |
| 13.3 | **Integración Web (Sub-pestañas, KPIs y Checklist)** | Incorporar sub-pestañas *Trayectorias* y *Luminarias, Contactos y Apagadores* en `SpecializedAvanceTab.tsx` y `App.tsx`, con tarjetas de KPI y tarjetas de checklist de pre-arranque. | 02/12/2026 | ✅ Completado | Web compila limpio sin errores y soporta captura en línea, modal e importación/exportación. |
| 13.4 | **Corrección Crítica y Rediseño Móvil de Campo** | Corregir parseo `{ modulo, rows }` en `SpecializedAvanceService`, añadir captura de metros de cable y notas vía modal *BottomSheet*, selector horizontal de 5 módulos, filtros (`Todos`/`Pendientes`/`Completos`) y manejo de errores con reintento. | 02/12/2026 | ✅ Completado | Supervisores visualizan y reportan los 5 módulos desde Android cómodamente y sin pérdida de datos. |
| 13.5 | **Ampliación de Pruebas Unitarias** | Agregar pruebas unitarias en Jest (backend) y `flutter_test` (móvil) para parseo de respuesta, columnas y reglas RBAC de Trayectorias y Luminarias. | 02/12/2026 | ✅ Completado | Suites Jest y `flutter test` pasan al 100%. |

---

**Duración total estimada:** 32 a 38 semanas (incluyendo Fases 11 a 13). Ajustable según tamaño del equipo y despliegues a producción.

# AGENTS.md — Portal del paciente (Flutter web)

Guía obligatoria para cualquier agente o persona que modifique este repo. Este front es **el portal público del
paciente**; el sistema del personal vive en `../frontend-angular`. Ambos deben verse y comportarse como un solo producto.

## Reglas de oro

1. **No se toca el backend** (`../MedicalBooking-AD-Backend`). El contrato es `docs/api/openapi.json`. Si falta algo, se documenta como brecha (ver abajo), no se inventa.
2. **Idioma**: la interfaz en español; código, identificadores, comentarios y commits en inglés.
3. **Mismas guías de estilo que Angular**: paleta naranja, tipografía, componentes y arquitectura equivalentes. Si cambias un token aquí, cámbialo también en `../frontend-angular/src/styles.scss` (y viceversa). Tokens en `lib/core/design/tokens.dart`.
4. **Paridad de comportamiento**: mismos tipos de error, mismo manejo de 401, mismos textos para el mismo caso (ver "Errores").
5. No guardes secretos ni tokens en URLs, logs ni código. Las credenciales de demo viven solo en `infrastructure/demo`.
6. **Contraste AA**: todo texto debe cumplir WCAG AA (4.5:1). Los tokens naranja, verde y ámbar ya están calibrados (`test/core/design/contrast_test.dart`); no los aclares ni uses `slate400` o menos para texto.

## Diseño y experiencia (heurísticas de Nielsen)

- Paleta: naranja de marca + **azul** (`Tokens.blue`, `blueDeep`, `blueText`, `blueSoft`, `blueTint`, ya con contraste AA fijado en `contrast_test.dart`). El azul es para información, acciones secundarias y paneles tranquilos; el naranja, para la acción principal.
- **Listas y tablas**: paginación controlable, por defecto de **5** filas (`PaginationBar`, `pageOf`; opciones 5, 10 y 20). Se oculta si todo cabe en 5.
- **Mensajes**: amigables y accionables; **nunca códigos de soporte ni ids técnicos** (viven en los logs). Todo fallo de una lista ofrece "Reintentar"; todo estado vacío dice qué hacer después.
- Control y prevención: confirmación antes de cancelar, quitar una tarjeta o pagar; botones desactivados mientras algo está en curso; filtros por estado en las citas.

## Arquitectura

Feature-first (screaming) con Clean Architecture dentro de cada feature. La dependencia apunta hacia adentro:
`presentation -> domain <- data`.

```
lib/app/            raíz de composición (dependencies.dart), router, scope, shell
lib/core/           tokens, theme, http (ApiClient), errores, tiempo (sucursal UTC-5), formato
lib/shared/         atoms / molecules / organisms reutilizables
lib/infrastructure/ base de datos demo en memoria
lib/features/<f>/{domain,data,presentation}
```

- `domain`: entidades, puertos (repositorios abstractos), casos de uso. Dart puro: sin Flutter, sin `http`.
- `data`: implementaciones `demo_*` y `http_*` de los puertos. Aquí se traducen los DTOs del backend (español, snake_case) a entidades en inglés.
- `presentation`: páginas = contenedores (obtienen datos vía controladores/casos de uso); widgets = presentacionales (solo reciben datos y callbacks).
- **Única raíz de composición**: `lib/app/dependencies.dart` (`AppDependencies.demo()` y `.api()`). Nadie más instancia repositorios concretos.
- Estado con `ChangeNotifier` (controladores). Acceso por `AppScope`.

## Modos demo y API

- Demo (por defecto): datos en memoria, sin red.
- API: `--dart-define=API_BASE_URL=/api/v1`; los servicios reservables se leen de `GET /public/services` (público, sin sesión; solo servicios activos). Se sirve con `node tools/serve_web.mjs` (proxy `/api` → backend, sin CORS).
- En Windows con Git Bash compila con `MSYS_NO_PATHCONV=1`; si no, `/api/v1` se convierte en una ruta de Windows y todo falla con "No se pudo conectar".
- Una funcionalidad nueva se implementa **en ambos modos** (repositorio `demo_*` y `http_*`) detrás del mismo puerto.

## Contrato con el backend

- Errores `application/problem+json` con `correlation_id`: se mapean a `ErrorKind` (`lib/core/domain/app_error.dart`). Muestra el `correlation_id` como código de soporte.
- JWT HS256 de 15 min, sin refresh ni revocación: al vencer o recibir 401 con token, la sesión termina como "expirada": el portal vuelve a la página de inicio y abre el modal "Tu sesión se cerró" (`/sesion-expirada`, `SessionExpiredDialog`) con "Iniciar sesión" e "Ir al inicio".
- `POST /appointments` lleva `Idempotency-Key` (`newIdempotencyKey()`). 409 → horario tomado.
- Fechas en UTC en la API; la sucursal está en UTC-5 (helpers en `core/time`).
- Roles y permisos solo mejoran la UX; la autorización real es del backend. Cuenta que no sea `PACIENTE` → `ErrorKind.notPatient`.

### Brechas conocidas del backend (no inventar datos)

| Falta | Qué hace el portal |
| --- | --- |
| `GET /appointments` no trae servicio, precio ni motivo | Las citas de visitas anteriores se muestran como "Cita de laboratorio" sin precio; las reservadas en esta sesión conservan sus datos |
| Catálogo público | Sucursales y pruebas de laboratorio son contenido estático; los servicios vienen de `GET /public/services` (público; la landing los muestra también a visitantes) |
| El listado de facturas/pagos no existe: `factura_id` y `pago_id` solo se conocen si el pago se abrió en esta pestaña | El portal los recuerda en `sessionStorage` (`PaymentTrailStore`): sobreviven a recargar pero no a cerrar la pestaña; "Verificar pago" y "Pedir reembolso" solo aparecen para pagos iniciados en esa pestaña |
| Pagar (webhook o reconciliación) deja el pago `CONFIRMADO`, la factura `PAGADA` y la cita `CONFIRMADA`. Si el pago llega después de que el hold venció, la cita se reactiva si el horario sigue libre; si no, el pago se reembolsa solo (motivo `ERROR_DE_COBRO`) | El paciente no ve ese reembolso automático: ver la brecha siguiente |
| Una cita `EXPIRADA` con pago reembolsado automáticamente no muestra "Pedir reembolso" (solo aplica a canceladas) y el JSON de la cita no trae el resultado (`reembolso_automatico`) | Sin estado de reembolso en la tarjeta de la cita expirada. Pendiente un campo en la API de citas |
| Guardar una tarjeta sin pagar (`POST /me/payment-methods/setup-intents`) | Sin implementar: la tarjeta se guarda desde el formulario de pago de Stripe (el backend pide `setup_future_usage`). Falta montar un SetupIntent con Stripe Elements |
| Ninguna ruta devuelve el id del PDF de una orden | No hay botón de descarga (`GET /documents/{id}/download` existe, pero el paciente no puede conocer el id) |
| No hay `GET` de factura ni de pago (solo `checkout-status` por `factura_id`) | Al volver de Stripe se dice "estamos confirmando"; la lista de citas pasa a "Confirmada" cuando el webhook confirma; no se retoma una factura tras recargar |
| `/me` solo trae id, roles y permisos | Se muestra el correo |
| Comprar un servicio de laboratorio no crea orden ni resultados | **Decisión de producto (opción C):** la compra reserva solo la toma de muestra. Los resultados existen únicamente para exámenes que ordena un médico, que es quien interpreta y diagnostica. `POST /lab/patient-orders` existe en el backend y el portal no lo usa: sus órdenes no tienen médico, y sin médico no hay quien interprete los resultados. El catálogo lo dice así. |
| Orden sin fechas/médico/nombre de pruebas | Campos opcionales; pruebas como "Prueba N" |
| Informe de resultados retenido hasta la revisión: el laboratorio y el médico deben revisar antes de liberar el PDF | Si falta una revisión, el backend responde 409 con `code` `LAB_REVIEW_PENDING` o `MEDICAL_REVIEW_PENDING` y el portal dice que el informe está en revisión (`features/lab_results/presentation/report_failure_message.dart`) |
| Reenvío del correo de activación | El enlace vence a las 24 h y no hay forma de pedir otro |

Si el backend cierra una brecha, actualiza el repositorio `http_*`, quita la limitación de esta tabla y del README.

## Modales y registro

- Iniciar sesión, crear cuenta y reservar cita son **modales** sobre la página de origen (`shared/presentation/layout/modal_route.dart` + `organisms/two_panel_modal.dart`): panel de marca a la izquierda y la tarea a la derecha; en móvil (< 760 px) es una hoja a pantalla completa. Siguen siendo rutas con nombre (`/login`, `/registro`, `/book`), así que el botón atrás funciona. Una pantalla de tarea nueva se hace como modal igual.
- Registro (`POST /api/v1/auth/register`, ya implementado en el backend): se envían `email`, `password` (mínimo 12), `first_name`, `last_name`, `tipo_documento` y `numero_documento` (obligatorios), y `telefono`, `sexo` (`M`/`F`) y `fecha_nacimiento` (opcionales, solo si el formulario los tiene). El servidor rechaza cualquier campo que no conozca con 422 y fija el rol a paciente; no se envía rol. Responde siempre 202, exista o no el correo, así que la app nunca dice "ese correo ya existe". La cuenta queda **inactiva** hasta abrir el enlace del correo (24 h, un solo uso): tras registrarse se muestra "Revisa tu correo", sin iniciar sesión.
- Activación: el enlace llega como `#/verificar?token=…`; la app abre el modal de verificación sobre la página de inicio y llama a `GET /auth/verify-email`. La ruta se lee al arrancar (`AppRouter.initialRoutes`). Hoy el correo del backend enlaza al API (devuelve JSON); para que abra el portal debe apuntar a `FLUTTER_FRONT_URL/#/verificar?token=…`. En modo demo el token válido es `demo`.
- Perfil clínico (`GET` y `PUT /me/perfil-clinico`, modal `/perfil` y aviso en el portal): altitud de residencia (0 a 4999 m, el último tramo de la tabla OMS 2024; el backend acepta hasta 8848, pero por encima de 4999 la interpretación queda no evaluable) y si fuma, más los cigarrillos por día si fuma. El backend exige altitud y `fumador` siempre, rechaza un conteo de cigarrillos si no es fumador (se envía `null`) y rechaza campos desconocidos. Al entrar al portal se lee con `GET /me/perfil-clinico` (`ClinicalProfileController.load`): altitud o `fumador` en `null` significa "aún no declarado" y el aviso sigue visible; si la lectura falla, el aviso también se queda. Lo documentado en el OpenAPI ("null significa desconocido") no coincide con la validación real del `PUT`.
- Pago (`POST /invoices` + `POST /payments/checkout`, botón "Pagar ahora" en cada cita pendiente): se factura la cita una vez y se abre el checkout con `Idempotency-Key`; la factura y la clave se recuerdan en memoria para que un reintento reutilice el pago pendiente. El puerto devuelve `CheckoutStart`: `Embedded` si la respuesta trae `client_secret` y `publishable_key` (así responde el backend actual), o `RedirectTo` si trae `checkout_url` (solo `https` de `stripe.com`). Con `Embedded` el portal abre `PaymentDialog`, y el formulario lo dibuja `AppDependencies.embeddedCheckout`. **En modo API en el navegador es `stripeEmbeddedCheckout`** (`stripe_embedded_checkout_web.dart`): carga Stripe.js desde `js.stripe.com` y monta `createEmbeddedCheckoutPage` con el `client_secret` (el backend crea la sesión con `ui_mode: embedded_page`). Stripe recoge la tarjeta en su propio marco, así que `PaymentSource`/`payWithCard` solo se usan en la demo; al terminar, Stripe redirige a `/pago/retorno?session_id=…` (el `return_url` del backend), que muestra "estamos confirmando". **Fuera del navegador (tests) es `unavailableEmbeddedCheckout`**: dice que no está disponible y no cobra. **No se ha probado contra Stripe real** (solo compila y los tests usan el stub). **En demo** es `mockEmbeddedCheckout` (rotulado como simulación: se elige una tarjeta de prueba de Stripe, nunca se escribe un número) y pagar confirma la cita como lo haría el webhook. Volver de Stripe (`/pago/exito`, `/pago/cancelado`, rutas con path leídas por `AppRouter.initialRoutes`) **nunca** confirma el pago, solo el webhook firmado; por eso el texto dice "estamos confirmando". Sin claves de Stripe el backend responde 503 y el portal lo dice en español. Reglas puras de pago en `payments/domain`: fuente única (`PaymentSource`), tarjeta guardada vigente preseleccionada y vencida solo informativa, casilla de guardar desmarcada con texto de consentimiento, y errores traducidos con `paymentFailureMessage` (3D Secure antes que el rechazo genérico).
- Tarjetas guardadas (`GET` y `DELETE /me/payment-methods`, pestaña **Pagos**): el servidor las lee de Stripe en cada llamada y no guarda datos de tarjeta; el portal muestra la predeterminada enmascarada (`PaymentCardView`), una vencida como "VENCIDA", y "Quitar tarjeta" pide confirmación. Guardar una tarjeta sin pagar (`POST /me/payment-methods/setup-intents`) no está implementado. En demo la tarjeta es de ejemplo y dura la sesión.
- Citas y órdenes: el portal lista con `GET /appointments` (el servidor ordena por inicio) y `GET /lab/orders?limit=20`; como el listado de órdenes no trae resultados, cada orden se abre con `GET /lab/orders/{id}` y `/results` (una que no se pueda leer no oculta las demás).
- "Verificar pago" (una cita con un pago ya iniciado en esta pestaña no ofrece "Pagar ahora", para no pagar dos veces): llama a `POST /invoices/{id}/checkout-status/reconcile`: el backend le pregunta a Stripe por el último intento y, si el cobro ya entró, lo confirma aunque el webhook no haya llegado (se muestra "Pago confirmado"); si sigue en proceso se muestra cómo va (`GET /invoices/{id}/checkout-status`, solo lectura). El reenvío de `POST /payments/checkout` con la misma clave también consulta a Stripe antes de reabrir la sesión: nunca devuelve una sesión ya pagada. Sin webhook (por ejemplo en `localhost` sin Stripe CLI) este es el único camino para ver el pago confirmado. Estado del pago (`GET /invoices/{id}/checkout-status`) y reembolsos (`POST /payments/{pago_id}/refunds`, botón "Pedir reembolso" en una cita cancelada): `HttpPaymentRepository` recuerda `factura_id` y `pago_id` en memoria (solo lo conoce si el pago se abrió en esta carga de la página; ver brechas). El reembolso lleva `Idempotency-Key` (una por pago y motivo; se conserva si falla, se descarta si funciona), el monto lo decide el servidor, y se dice siempre "pedimos tu reembolso", nunca "reembolsado": solo el webhook lo procesa. Los códigos 409 del backend (`CITA_NO_CANCELADA`, `REEMBOLSO_EXISTENTE`, …) se traducen en `refund_failure.dart`.
- Un login fallido muestra el recordatorio de activar la cuenta: el backend responde igual a "contraseña mal" y "cuenta sin activar".
- Cambiar contraseña (`POST /me/password`, pestaña del encabezado "Cambiar contraseña", ruta `/cuenta/contrasena`, modal de dos paneles): el portal valida en cliente (mínimo 12, distinta de la actual, confirmación igual) y el servidor exige la contraseña actual. Una contraseña actual incorrecta responde **403** y se muestra "La contraseña actual no es correcta"; el portal solo cierra sesión con 401, así que la sesión sigue abierta. **Limitación:** el JWT emitido antes del cambio sigue válido hasta sus 15 min (no hay revocación); el cambio surte efecto en el siguiente inicio de sesión. En demo, el cambio dura lo que la página.
- Historia clínica (`/historia`, botón "Mi historia clínica" del portal; `GET /me/historia`, `GET /me/historia/eventos`, `POST /patients/{id}/historia/{alergias|antecedentes|medicacion|vacunas}`, `GET /catalogos/{cie11|vacunas|sustancias-alergia}`): el paciente ve su historia por rango de fechas (presets y fechas `año-mes-día`, máximo 366 días), declara alergias, antecedentes, medicación y vacunas, y lee su bitácora sin ver quién hizo cada cambio. Una declaración queda **pendiente de confirmar** hasta que el médico la verifique. Los diagnósticos y los signos vitales son solo lectura. **Brechas:** el catálogo CIE-11 es semilla (no el catálogo completo) y el selector de alergias/vacunas muestra solo los primeros 20 resultados de la búsqueda; el modo demo usa datos en memoria; **no se ha probado contra el backend real** (solo contra el mock del contrato en `test/features/clinical_history`).
- Falta en el backend: reenviar el correo de activación (si el enlace vence la cuenta queda bloqueada).
- Los textos de campos, errores y botones del formulario están en `features/auth/presentation/widgets/`; las reglas de qué es válido en `features/auth/domain/policies/registration_policy.dart`.

## Validaciones de campos (paridad con Angular)

Todo campo de texto del portal tiene las mismas reglas que el sistema del personal (`AD-Medical-front-angular/src/app/core/domain/text.ts`). Las reglas viven en `lib/core/domain/input_rules.dart` con los mismos nombres. **Cambia una regla en las dos apps a la vez.**

- **Filtro mientras se escribe** (`RuleFormatter`, `shared/presentation/atoms/rule_formatter.dart`): se aplica a cada edición, también al pegar, y conserva el cursor. Los emojis se quitan en todo texto.
- **Límites:** cada campo tiene el máximo que acepta el backend, y el campo no deja escribir más. El contador se oculta en los campos cortos (`hiddenCounter`); en las notas largas se muestra.
- **Por tipo de campo:**
  - Nombres y apellidos: solo letras y espacios sencillos, máximo 100 (`sanitizePersonName`, `isValidPersonName`).
  - Correo: sin espacios ni emojis, máximo 255; dominio de dos letras o más (`sanitizeEmail`, `isValidEmail`).
  - Documento: cédula de **10** dígitos; pasaporte de **hasta 13** letras y dígitos. El límite sigue al tipo elegido y cambiar el tipo recorta el número (`sanitizeDocumentNumber`, `cedulaLength`, `passportMaxLength`).
  - Teléfono: **solo dígitos, máximo 10** (`sanitizePhone`, `phoneMaxLength`); la política acepta de 7 a 10.
  - Contraseñas: sin emojis, máximo 256. Lo aplica `PasswordField` a todas las pantallas.
  - Declaración de historia clínica: límites de `history/domain/policies.py` en una tabla (`_fieldRules`); un campo sin fila falla en depuración.
  - Códigos CIE-11: letras, dígitos, puntos y guiones, máximo 20 (`sanitizeCie11`). Cantidades y dosis: solo dígitos (`sanitizeDigits`).
  - Motivos de cita, consulta y reembolso: sin emojis, con el límite que ya tenían.
- **Diferencia consciente:** Dart no admite todas las propiedades Unicode que usa Angular. Los emojis se quitan con rangos de bloques (`_emoji` en `input_rules.dart`), que cubren el uso de los formularios.
- Las reglas se prueban en `test/core/input_rules_test.dart`, el formateador en `test/shared/rule_formatter_test.dart` y la contraseña en `test/shared/password_field_test.dart`.

## Errores (paridad con Angular)

`invalidCredentials, unauthenticated, forbidden, notFound, conflict, validation, rateLimited, network, unavailable (502/503/504), readOnly (503 con `code: READ_ONLY_MODE`), notPatient, unknown`.
Los textos en español salen de `describeError` (`shared/presentation/error_message.dart`); no escribas mensajes sueltos en las páginas.

## Mensajes de error

- **Mensajes de error**: nunca muestres `AppError.message` (es interno y está en inglés). Todo texto visible sale de `describeError` en español; del mensaje solo se traducen los campos rechazados por el servidor. Valida los formularios en el cliente, con el error debajo de cada campo, antes de llamar a la API.

## Seguridad

- Sesión en `sessionStorage` (clave `medilo.patient.session`), nunca `localStorage`.
- Redirecciones post-login solo a rutas internas (`safeNext`); jamás a URLs externas.
- Hay un hook que bloquea escribir contraseñas literales: usa valores aleatorios o variables en mocks y tests.

## Definición de terminado

1. `flutter analyze` sin issues.
2. `flutter test` en verde (incluye `test/app/api_mode_flow_test.dart` con `MockClient`).
3. `flutter build web` (y con `--dart-define=API_BASE_URL=/api/v1`) compila.
4. Para cambios visuales o de flujo: revisar en navegador, también en ancho móvil.
5. **Sé honesto**: si solo verificaste contra un mock del contrato, dilo; no afirmes que funciona contra el backend real.
6. Pruebas nuevas: una por regla; pasan por la interfaz pública. Los overflows de la fuente Ahem en tests se filtran como en `app_flow_test.dart`.

## Git

- Ramas `feat/…`, `fix/…`; commits Conventional Commits en inglés, **sin** atribución a IA.
- PR hacia `develop` con descripción en español. No hagas push ni abras PR sin que te lo pidan.

## Checklist de paridad con Angular

- [ ] Tokens de diseño idénticos
- [ ] Mismos `ErrorKind` y textos
- [ ] Mismo manejo de 401/expiración
- [ ] Mismas capas y nombres de feature
- [ ] Mismas brechas documentadas en ambos README

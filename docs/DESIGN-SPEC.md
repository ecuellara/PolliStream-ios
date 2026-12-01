# DESIGN-SPEC · PolliStream iOS

Sistema visual para iPhone e iPad (iOS 17+), port de la app Android. Referencia de atmósfera: streaming oscuro tipo StreamVerse. Se copia jerarquía, aire y contraste; **no** marca, copy ni datos de la maqueta.

Reglas:
- Ningún color, tamaño, radio o sombra fuera de tokens. Si falta un valor, se añade aquí primero.
- Nombres semánticos estables: las 5 paletas existentes se mapean a estos roles. Esta spec fija la paleta **MINT** como objetivo visual; RED sigue siendo la default hasta que se decida el cambio.
- Contenido en español y datos reales de Xtream. Lo que el panel no devuelve, no se muestra.

## 1. Tokens

### 1.1 Color

| Token | Hex | Uso | Contraste (surface / elevada) |
|---|---|---|---|
| `bg.canvas` | `#070F15` | Fondo de app y player | — |
| `bg.surface` | `#0E1A22` | Tarjetas, filas, sheets | — |
| `bg.elevated` | `#16262F` | Skeleton, placeholder, superficie elevada | — |
| `bg.raised` | `#1E323C` | Menús, chip presionado, badges | — |
| `accent` | `#A7E8DA` | CTA, activo, progreso, foco | 12.78 / 11.24 |
| `accent.pressed` | `#8FD6C6` | CTA presionado | 9.95 con `on.accent` |
| `on.accent` | `#06231D` | Texto/icono sobre menta | 12.01 |
| `text.primary` | `#F1F7F8` | Títulos y body | 16.31 / 14.34 |
| `text.secondary` | `#93A9B1` | Subtítulos, meta, labels | 7.19 / 6.32 |
| `text.tertiary` | `#7F949C` | Caption no esencial | 5.56 / 4.89 |
| `border.subtle` | `#2A414B` | Divisores; nunca único indicador | 1.48 (decorativo) |
| `border.strong` | `#4A6B78` | Inputs y botón ghost | 3.08 |
| `state.error` | `#FF8A80` | Error: icono, título, borde | 7.73 |
| `state.success` | `#8BE0AE` | Confirmación | 11.24 |
| `state.warning` | `#F2C46B` | Aviso | 10.83 |
| `progress.track` | `#6E797F` | Track de progreso | 3.48 vs `bg.elevated` |
| `focus` | `#A7E8DA` | Anillo de foco | ≥9.6 |
| `scrim` | `#070F15` | Degradados sobre imagen | — |

Ratios calculados con WCAG 2.1, no estimados. Degradados y opacidades:
- `scrim.card`: 0 % al 40 %, 55 % al 72 %, 92 % al 100 % (abajo).
- `scrim.hero`: 35 % arriba (solo bajo la status bar), 0 % al 28 %, 55 % al 72 %, 92 % al 100 %.
- Título grande (≥24 pt bold) sobre scrim ≥55 %; meta/caption solo sobre ≥85 %. Si no, el texto va fuera de la imagen.
- Presionado: overlay blanco 8 % (120 ms). Placeholder sin imagen: `bg.elevated` + overlay negro 24 %.
- Deshabilitado: opacidad 38 % en texto/icono, 24 % en superficie. Nunca es el único estado.

### 1.2 Tipografía

Familia: **SF Pro del sistema**. La referencia es geométrica; se aproxima con pesos semibold y tracking cerrado. No se añade fuente externa en v1 (peso, licencia y Dynamic Type).

| Rol | Tamaño / interlineado | Peso | Tracking | Regla |
|---|---|---|---|---|
| Título hero | 34 / 40 | Bold | −0.5 | Máx. 2 líneas (3 en XXL) |
| H2 de sección | 22 / 28 | Semibold | −0.2 | 1 línea; puede envolver en vacío |
| Título de tarjeta | 16 / 21 | Semibold | −0.1 | 2 líneas (3 en XXL) |
| Subtítulo / meta | 13 / 18 | Regular | 0 | 1 línea (2 en XXL) |
| Caption / badge | 11 / 14 | Medium | +0.3 | Solo dato no esencial |
| Etiqueta de botón | 15 / 20 | Semibold | 0 | 1 línea |
| Título de player | 17 / 22 | Semibold | 0 | 2 líneas |
| Controles de player | 12 / 16 | Medium | 0 | Bajo el icono |

- Estilos base: `.largeTitle`, `.title2`, `.headline`, `.subheadline`, `.caption1`. No se usan tamaños fijos que ignoren Dynamic Type.
- Nada por debajo de 11 pt; controles de player nunca por debajo de 12 pt.
- Tab bar usa el tamaño nativo de iOS; no se redefine.

### 1.3 Espaciado, radio, sombra y motion

| Grupo | Valores |
|---|---|
| Espaciado 4/8 | 4, 8, 12, 16, 20, 24, 32, 40, 48, 64 |
| Radio | 8 badge · 12 control · 16 tarjeta/póster · 20 hero/sheet · full píldora/avatar |
| Sombra | Tarjetas: ninguna. Elevada: `0 8 24 rgba(0,0,0,.45)` (sheets/menús). Foco: `0 0 0 2 bg.canvas, 0 0 0 4 accent` |
| Motion | 120 ms rápido · 200 ms base · 320 ms lento · easing `cubic-bezier(.2,0,0,1)` |
| Press | Escala 0.97 (tarjeta), 0.98 (fila), 0.99 (hero); 120 ms |
| Skeleton | Shimmer 1.2 s; con Reduce Motion queda estático |
| Capas | Contenido 0 · header sticky 10 · tab/sidebar 20 · controles player 30 · sheet 40 · toast 50 · alert 60 |

Uso del espaciado: 4 icono-texto · 8 título-meta · 12 gutter · 16 margen iPhone · 20–24 padding interno · 28–32 entre secciones · 48 vacío.

## 2. Layout

### 2.1 Reglas comunes
- Compacto `< 700 pt`; regular `≥ 700 pt`. iPhone siempre compacto (también en horizontal); iPad regular; ventana iPad `< 700` usa compacto (Slide Over).
- Márgenes: 16 iPhone, 32 iPad (24 si la ventana mide < 900). Contenido máximo 1280 centrado en Stage Manager.
- Sin scroll horizontal accidental. Solo los carruseles desbordan, con margen inicial 16/32 y final 16.
- Safe areas respetadas. El hero puede extender su fondo bajo la status bar; su texto empieza 16 pt por debajo.
- Orden de Inicio: hero (máx. 5) → Continuar viendo → Recomendado para ti → filas por categoría.
- Películas/Series: chips de categoría + grid y búsqueda en toolbar (`.searchable`), no un icono suelto. En vivo: chips + lista/grid con EPG corto.

### 2.2 iPhone (compacto)

| Elemento | Medida |
|---|---|
| Márgenes / gutter / sección | 16 / 12 / 28 |
| Navegación | Tab bar nativa, 4: Inicio, En vivo, Películas, Series. Sin píldoras centrales |
| Cabecera | Título de sección largeTitle nativo (34) + avatar 32 visual / 44 táctil a la derecha; sin logo ni píldoras repetidas |
| Inset inferior | 16 sobre la tab bar; el contenido no queda tapado |
| Hero | Ancho `W − 48` (peek 16), 16:10, radio 20; dots 6/4; sin autoplay |
| Grid de pósters | 2 columnas vertical / 4 horizontal; ancho `(W − 32 − 12·(n−1)) / n`; 2:3; bloque de texto 64 |
| Continuar viendo | Ancho `min(0.78·W, 340)`; media 16:9; bloque de texto 60; peek ≥ 40 |
| Chips | Visual 34, área táctil 44; gap 8; inicio de fila 16 |
| Player | Pantalla completa; controles a 16 + safe area; timeline visual 4, táctil 44 |

Ejemplos: 390 pt → póster 173 × 260; 844 horizontal → 4 pósters de 194. El hero mide 342 × 214 en 390.

### 2.3 iPad (regular)
- `NavigationSplitView` con barra lateral de 220–260 (default 240) y marca arriba. Secciones: Inicio, En vivo, Películas, Series, Perfil. Mismo `Route` en el detalle.
- Márgenes 32, gutter 16, sección 32. Hero `min(720, 62 % del contenido)`, 16:10, alto máx. 450, peek 48.
- Grid por ancho del detalle con barra lateral visible: `< 600 → 3` · `600–779 → 4` · `780–999 → 5` · `≥ 1000 → 6`. Póster 2:3, ancho resultante 150–200.
- Referencia con sidebar: iPad 13" vertical 4 columnas; horizontal 6. iPad 11" vertical 3; horizontal 5. Al colapsar la sidebar se recalcula por ancho.
- Continuar viendo: 340 fijo, media 16:9, texto 64. Chips iguales, inicio de fila 32.
- Sin hover como única affordance. Trackpad/teclado usan foco visible.

### 2.4 Composición y densidades
- Hero: 1 tarjeta completa + peek de la siguiente; páginas manuales, sin rotación automática.
- Carrusel horizontal: 1 fila, sin wrap, con indicador de posición solo en el hero.
- Grid: scroll vertical; carga incremental sin mover el contenido ya visible.
- iPad ancho: mismo orden y jerarquía; solo cambian columnas, márgenes y peek.

## 3. Componentes y estados

### PosterCard
- Anatomía: media 2:3 radio 16, badge opcional arriba-izquierda; título 16/21 (2 líneas); meta 13 opcional. Ancho 150–200; bloque de texto 64. Variante horizontal 16:9 para "Recomendado para ti": 280 iPhone / 340 iPad, mismo texto, sin X ni progreso.
- Estados: normal · presionada (0.97 + overlay 8 %) · focus (anillo 2+2) · cargando (skeleton con la misma geometría) · sin imagen (`bg.elevated` + icono centrado + título visible) · error de imagen (placeholder tras 1 reintento). No tiene disabled.
- A11y: un solo elemento; imagen decorativa; label combinado con título, año y duración si existen.

### HeroCard
- Anatomía: media 16:10 radio 20, scrim, categoría 11 en menta, título 34 (2 líneas), meta 13, CTA 48. Máximo 2 acciones.
- Estados: normal · presionada (0.99) · focus · cargando (skeleton 16:10) · error (superficie sólida + título + "Reintentar"). Sin autoplay ni sonido automático.
- A11y: label "Destacado: {título}. {meta}"; el CTA es un elemento aparte.

### ContinueWatchingCard
- Anatomía: media 16:9 radio 16; barra de progreso 4 pt con inset 12 (track `progress.track`, fill menta); X de 32 visual / 44 táctil arriba-derecha con fondo `bg.canvas` al 72 %; título 16; subtítulo 13 con datos reales ("T1 E4 · quedan 12 min").
- Estados: 1–94 % muestra barra · ≥ 95 % se excluye de la fila · 0 % sin barra · presionada (0.98) · focus · cargando (skeleton) · sin imagen (placeholder) · eliminar con "Deshacer" 5 s.
- A11y: "Continuar viendo: {título}. {temporada} {episodio}. {n} % reproducido."; progreso con `accessibilityValue`; la X tiene label propio y no queda dentro del elemento combinado.

### Chip de categoría
- Anatomía: píldora, visual 34 / táctil 44, padding horizontal 14, texto 13 medium, gap 8, radio full.
- Estados: normal (`bg.surface`, `border.subtle`, texto secundario) · seleccionado (menta, `on.accent`, semibold, check) · presionado (`bg.raised`) · focus · deshabilitado (38 %).
- A11y: trait button + selected; el estado no depende solo del color (check + peso).

### SectionHeader
- Anatomía: H2 22 semibold + acción "Ver todo" 15 semibold en menta con chevron; alineados por baseline; área táctil 44; gap 8.
- Estados: sin acción si no hay más contenido · cargando más (spinner 16 y acción deshabilitada) · presionado (`accent.pressed`) · focus.
- A11y: trait header; acción "Ver todo {sección}".

### Botón de reproducción
- Anatomía: primario 48 (52 en hero), radio full, ancho mínimo 120, icono 20 + label 15 semibold. Secundario ghost con `border.strong` y texto primario.
- Estados: normal · presionado (`accent.pressed` o overlay 8 %) · deshabilitado (38 %) · cargando (spinner + "Cargando…", sin cambiar ancho) · focus · error de reproducción (texto bajo el botón; el botón pasa a "Reintentar").
- A11y: label contextual "Reproducir {título}" o "Continuar {título} desde 12:30"; el estado de carga se anuncia.

### Vacío, error y skeleton
- Vacío: icono 48 secundario, título 22, body 15 secundario (2 líneas), una acción; centrado, máx. 320. Ejemplos: "No hay canales en esta categoría", "No hay resultados para «…»". Nunca skeleton después de resolver vacío.
- Error inicial: icono + título 22 + body que distingue red, credenciales caducadas o sin conexiones (sin permiso) y servidor + "Reintentar"; si es sesión, acción secundaria "Cambiar de cuenta". Error de fila: banner de 56, una línea y reintento, conservando lo ya cargado.
- Skeleton: misma geometría que el contenido final; base `bg.elevated`, brillo blanco 6 %, 1.2 s; máx. 8 tarjetas; sin salto de layout; oculto a VoiceOver con un único anuncio "Cargando". Con Reduce Motion, estático.

### Controles de player
- Área táctil 44; auto-ocultan a los 3 s solo en reproducción (nunca en pausa). Scrim inferior.
- Labels: Reproducir/Pausar · Retroceder 10 s · Avanzar 10 s · Silenciar/Activar sonido · Subtítulos · Pista de audio · Calidad · PiP · AirPlay · Pantalla completa · Cerrar.
- En directo: badge "En directo" en menta y sin scrubber; el timeline solo aplica a VOD.

## 4. Accesibilidad AA
- **Contraste:** secundario 7.19:1 sobre surface y 6.32:1 sobre elevada; terciario 4.89:1 en elevada, solo para captions no esenciales. Menta 12.78:1; `on.accent` 12.01:1; error 7.73:1. `border.subtle` es decorativo: no puede ser la única señal de un control.
- **Dynamic Type:** todo el contenido escala hasta **XXL**; captions hasta XXXL. El hero admite 3 líneas y las tarjetas 3; nunca se recorta un título antes de 2 líneas. En XXL, Continuar viendo pasa a `0.88·W`, el grid puede perder una columna y las alturas fijas solo se mantienen en la media.
- **Áreas táctiles:** mínimo 44 × 44 en chips, X, "Ver todo", tabs, botones y controles de player; separación ≥ 8. El visual puede ser menor (chip 34, X 32).
- **VoiceOver:** tarjeta = "Película: {título}. {año} · {duración}. Doble toque para abrir la ficha."; serie = "Serie: {título}. {temporadas} temporadas."; continuar = plantilla del componente; hero = "Destacado: {título}".
- Imágenes decorativas con `accessibilityHidden`; el texto visible no se duplica. Botones anidados (X de una tarjeta) son elementos hermanos, no hijos del elemento combinado.
- **Player:** slider ajustable con valor "12 minutos 30 de 45"; en directo se anuncia "En directo" y no se permite scrub. Los errores y la carga se anuncian sin mover el foco.
- **Foco:** anillo menta de 2 pt con separación de 2 pt, nunca recortado por el scroll; orden igual al visual. Soporte de Full Keyboard Access en iPad.
- **Motion y preferencias:** Reduce Motion desactiva escala, shimmer y autoplay; solo fades de 120 ms. Aumentar contraste cambia `border.subtle` por `border.strong` y sube superficies; Bold Text no rompe la layout. Ningún estado se comunica solo por color.

## 5. Modo claro
**No se soporta en v1: la app es solo oscura.** Se fuerza `UIUserInterfaceStyle = Dark` para que teclados, alerts, share sheet y `AVPlayerViewController` no aparezcan en claro sobre una UI oscura.

Motivos: el vídeo a pantalla completa reduce deslumbramiento con fondo oscuro; 5 paletas × 2 esquemas multiplican QA sin aportar valor; la identidad es oscura y no se invierte a ciegas.

Si en el futuro se pide claro: se define una paleta semántica completa (superficies, bordes, scrim y textos propios), se valida AA y se prueba en dispositivo. No se reutiliza la oscura con colores invertidos. Mientras tanto, los ajustes del sistema (brillo, Reduce Motion, Aumentar contraste) sí se respetan.

## 6. Qué NO copiar de la referencia
- **"Sign in" y avatar de invitado:** aquí siempre hay sesión. Mostrar avatar, cuenta activa y selector de hasta 3 cuentas; "Añadir cuenta" va en Perfil.
- **Marca StreamVerse, logo de tres barras y nombre:** son de otra marca. PolliStream usa su propia identidad.
- **Copy en inglés, textos rotos o de relleno:** todo en español y sin placeholders visibles.
- **Métricas inventadas** ("4K", notas, "Nuevo"): solo badges con datos reales de Xtream; si faltan, se ocultan.
- **X en todas las tarjetas:** solo Continuar viendo es eliminable. Un póster se abre, no se cierra.
- **Navegación central en píldoras dentro de iPhone:** la navegación es la tab bar nativa; las píldoras se reservan para filtros de categoría.
- **Carrusel autorrotativo o autoplay con sonido:** movimiento manual, sin sorpresas ni datos gastados.
- **Texto sobre imagen sin scrim**, con degradado insuficiente o tipografía micro: el texto solo va donde el scrim llega al 85 %.
- **Acciones solo en hover o estado solo por color:** todo tiene focus, pressed y una señal no cromática.
- **Densidad de escritorio en móvil**, pósters 16:10 o medidas de TV: póster 2:3, hero 16:10, 2 columnas en iPhone vertical.

## 7. Verificación

Checklist visual (capturas a tamaño real, no solo CSS):
- [ ] iPhone SE 375 × 667 y iPhone 15 393 × 852, vertical y horizontal.
- [ ] iPad 11" vertical y iPad 13" horizontal, con sidebar visible y colapsada; Slide Over ~320.
- [ ] Dynamic Type Large y XXL; títulos sin corte ni solapamiento.
- [ ] Reduce Motion, Aumentar contraste, Bold Text activos.
- [ ] VoiceOver en Inicio, una ficha y el player; foco y orden correctos.
- [ ] Estados: carga, vacío, error de red, credenciales caducadas, sin imagen y datos reales.
- [ ] Sin scroll horizontal accidental; foco nunca recortado; targets ≥ 44.

**Hecho:** tokens de color, tipografía, espaciado, radio, sombra, motion y capas; layout iPhone/iPad; contrato de 8 componentes con estados; reglas AA; decisión de modo oscuro; lista de no copiar.
**Verificado:** ratios WCAG calculados (secundario 7.19:1, menta 12.78:1, `on.accent` 12.01:1, error 7.73:1); matemática de columnas y pósters a 390/844/720/1062; coherencia con docs 02–04 (iOS 17, 4 pestañas, `NavigationSplitView`, Dynamic Type XXL).
**Pendiente:** capturas en dispositivo real; probar títulos largos y logos faltantes del panel real; mapear las 5 paletas a estos roles y validar sus contrastes; decidir si MINT sustituye a RED como default; identidad/logo definitivos.
**Siguiente paso:** el orquestador implementa estos tokens en `Design/Theme.swift` y los componentes en `Design/Components/`; después, capturas de los tamaños del checklist antes de cerrar M5.

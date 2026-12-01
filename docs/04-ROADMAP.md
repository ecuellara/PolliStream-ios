# 04 · Roadmap con criterios de aceptación

> **Actualización (entrega del 30/11/2026):** M0–M5 están implementados en
> código. Los criterios de aceptación siguen siendo la definición de
> "terminado": hay que comprobarlos en el primer build real (GitHub Actions o
> Mac). M6 (TestFlight) depende de la cuenta de desarrollador y de los
> secretos descritos en `07-CI-SIN-MAC.md`.

Estimaciones para **una persona, a tiempo parcial**, asumiendo que ya tiene Mac
y Xcode funcionando. Si es tu primera app en SwiftUI, suma un 30–40 % a M1.

Regla del proyecto: **no se abre un hito si el anterior no tiene su criterio de
aceptación cumplido y comprobado en dispositivo real** (no solo simulador).

---

## M0 · Entorno y proyecto (1–2 días)

Entregable: proyecto creado, target iPhone+iPad, Info.plist con ATS, app vacía
corriendo en un iPhone real.

Aceptación:
- [ ] `⌘B` sin errores.
- [ ] Instalada en iPhone físico (no solo simulador).
- [ ] Instalada en un iPad (físico o simulador iPad Pro).
- [ ] Repo git con `.gitignore` y primer commit.

---

## M1 · Núcleo: sesión + login + en vivo + player HLS (1–2 semanas)

Entregable: la app sirve para ver TV en directo con una cuenta real.

Aceptación:
- [ ] Login contra tu panel real devuelve la cuenta activa y persiste en Keychain.
- [ ] Al reabrir la app, entra directo sin pedir credenciales.
- [ ] Se listan las categorías de `get_live_categories`.
- [ ] Se listan canales de `get_live_streams` con logo (`AsyncImage`).
- [ ] Un canal `.m3u8` reproduce con audio y vídeo, en horizontal y vertical.
- [ ] Un canal `.ts` muestra un mensaje claro, no un spinner infinito.
- [ ] Error de red y error de credenciales tienen mensajes distintos.
- [ ] PiP funciona saliendo de la app (requiere `UIBackgroundModes: audio`).
- [ ] AirPlay lista dispositivos.

Riesgo principal: el formato `.ts`. Si aquí te atascas, decide VLCKit **ya**
(doc 05) antes de seguir.

---

## M2 · Películas (1 semana)

Aceptación:
- [ ] Grid de `get_vod_streams` con `LazyVGrid` y carga incremental.
- [ ] Filtro por categoría.
- [ ] Detalle con `get_vod_info` (sinopsis, duración, carátula).
- [ ] Reproducción con `container_extension` correcta.
- [ ] Búsqueda con `.searchable` sobre `get_vod_streams&search=`.
- [ ] En iPad, el grid pasa de 2–3 a 5–6 columnas sin código duplicado.

---

## M3 · Series y continuidad (1–2 semanas)

Aceptación:
- [ ] Grid de series y detalle agrupado por temporada.
- [ ] Reproducción de episodio con `{server}/series/{user}/{pass}/{id}.{ext}`.
- [ ] Al terminar un episodio, aparece "Siguiente episodio" y arranca solo a
      los 3 s (mismo comportamiento que `PlayerViewModel.onPlaybackEnded`).
- [ ] Favoritos de canales persisten tras cerrar la app.
- [ ] "Continuar viendo" reanuda en el segundo guardado (tolerancia ±5 s).
- [ ] Un contenido visto al 95 % se marca como visto y no aparece en continuar.

Aquí entra **SwiftData**. Si el modelo se complica, GRDB es la salida.

---

## M4 · Perfil, ajustes y sincronización (1 semana)

Aceptación:
- [ ] Cambio entre 3 cuentas sin cerrar sesión global.
- [ ] Eliminar cuenta borra también sus favoritos e historial.
- [ ] Selector de formato de directo (Auto / HLS / TS) persistente por cuenta.
- [ ] 5 paletas de tema, aplicadas en caliente.
- [ ] Sincronización manual de catálogo con barra de progreso y cancelación.
- [ ] Créditos de cuenta: estado, fecha de caducidad, conexiones (de
      `user_info`), útil para soporte.

---

## M5 · Calidad y iPad (1–2 semanas)

Aceptación:
- [ ] `NavigationSplitView` en iPad; misma lógica, distinta presentación.
- [ ] Multitarea: la app no se rompe en Slide Over ni en 50/50.
- [ ] Dynamic Type hasta XXL sin cortes de texto.
- [ ] VoiceOver: login, lista de canales y controles del player etiquetados.
- [ ] Contraste AA en texto secundario de las 5 paletas.
- [ ] Sin celdas que salten al hacer scroll (imágenes con tamaño fijo).
- [ ] Estado vacío, estado de error y estado de carga en cada lista.

---

## M6 · Distribución (1 semana + espera de revisión)

Aceptación:
- [ ] `PrivacyInfo.xcprivacy` con los motivos de API requeridos.
- [ ] Política de privacidad publicada con URL pública.
- [ ] Iconos 1024×1024 sin transparencia, capturas de 6.9" y 13".
- [ ] TestFlight interno funcionando con 2–3 usuarios.
- [ ] Build de release sin warnings de firma.
- [ ] Plan de rollback: la versión anterior de TestFlight sigue disponible.

Antes de enviar a App Store, lee `05-RIESGOS-Y-APPSTORE.md`. El punto 1 puede
cambiar tu estrategia de distribución por completo.

---

## Después (backlog, sin fecha)

- Google Cast (Chromecast) con el SDK de iOS.
- Control de Roku / DLNA (reutiliza protocolo del Android).
- Descargas offline (solo si el panel lo permite; ojo con los términos).
- Recordatorios de EPG con notificaciones locales.
- Widget de "continuar viendo".
- Apple TV (tvOS): target nuevo, foco con `UIFocusEngine`.

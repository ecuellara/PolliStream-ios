# 05 · Riesgos reales (leer antes de escribir código)

Aquí no hay teoría: son los puntos donde este proyecto se atasca o se cae.

---

## 1. App Store y contenido IPTV — el riesgo que puede parar todo

Apple exige, para apps que dan acceso a contenido de terceros, que puedas
demostrar que tienes derecho a distribuirlo (guía 5.2.3 y la sección de
propiedad intelectual). En la práctica, un cliente IPTV genérico suele recibir
rechazo o una petición de documentación.

Qué implica para ti:

| Vía | Revisión | Límite | Realismo |
|---|---|---|---|
| **TestFlight interno** | No pasa revisión de contenido | 100 usuarios internos | La opción sensata si es para ti y tu círculo |
| **TestFlight externo** | Sí, revisión Beta App Review | 10.000 usuarios | Suele pedir justificación de contenido |
| **Ad Hoc** | No | 100 dispositivos/año, UDID | Sirve para instalar sin tienda |
| **App Store público** | Sí, revisión estricta | — | Solo con derechos demostrables del contenido |
| **Apple Developer Enterprise** | — | Requiere empresa y uso interno | No aplica a un particular |

Consecuencias de diseño:

- La app **no incluye ni aloja contenido**: es un reproductor que se conecta al
  servidor que el usuario configura. Deja eso explícito en la descripción, en
  la pantalla de login y en la política de privacidad.
- Si vas a App Store, necesitarás **credenciales de demo para el revisor**. Eso
  significa dar acceso a una cuenta real. Decídelo antes de la fase M6.
- Clasificación por edad: contenido sin clasificar suele ir a **17+**.
- **No** prometas en la ficha "canales gratis", "todo el fútbol" ni marcas de
  terceros: es motivo de rechazo inmediato.

Recomendación: planifica **TestFlight interno** como entrega principal y trata
la App Store como un objetivo aparte, no como el camino natural.

---

## 2. MPEG-TS (`.ts`): el problema técnico número uno

Tu Android reproduce `.ts` con ExoPlayer y además hace fallback HLS→TS en modo
`AUTO`. **AVPlayer no reproduce MPEG-TS progresivo.** No es un bug de
configuración: no hay demuxer.

| Camino | Coste | Qué ganas | Qué pierdes |
|---|---|---|---|
| **Solo HLS** (recomendado para empezar) | 0 | Cero dependencias, PiP y AirPlay nativos, App Store limpio | Canales que el panel solo sirve en `.ts` |
| **MobileVLCKit** | +40–70 MB, integración de vista propia | Todo lo que reproduce VLC (TS, MKV, AVI, HEVC) | PiP y AirPlay no vienen gratis, subtítulos propios, licencia LGPL |
| **FFmpeg propio** | Semanas | Control total | Complejidad y riesgo legal; no lo hagas |

Decisión que debes tomar en M1, no en M6:

1. Prueba 10–15 canales de tu panel cambiando `.m3u8` por `.ts` en la URL.
2. Si ≥90 % funcionan en `.m3u8`, **quédate en HLS** y elimina `TS` del
   selector (o muéstralo como "no disponible en iOS").
3. Si falla una parte importante, integra **MobileVLCKit** y envuelve el player
   en un protocolo propio (`PlaybackEngine`) con dos implementaciones:
   `AVPlaybackEngine` y `VLCPlaybackEngine`. Así el resto de la app no sabe
   cuál está activo.

Si integras VLCKit: es LGPL, debes enlazarlo dinámicamente y publicar los
cambios que hagas a la librería. No es incompatible con App Store, pero hay que
hacerlo bien.

---

## 3. Códecs de audio

AVPlayer reproduce AAC, MP3, AC-3, E-AC-3 y ALAC dentro de HLS. **No**
reproduce MP2 (MPEG-1 Layer II), habitual en flujos TS de proveedores antiguos.
Síntoma: vídeo sin audio, sin error visible. Se resuelve con VLCKit o pidiendo
al proveedor HLS con AAC.

Ventaja respecto a Android: **HEVC/H.265 se decodifica por hardware** en todos
los iPhone desde el 6s y en iPad desde el Air 2. Todo el drama de tu
`DecoderMode`/`isUnsupportedFormatError` desaparece en iOS. No portes esa
lógica.

---

## 4. App Transport Security (ATS)

Tus paneles son `http://` y con puertos no estándar. Sin la excepción del
Info.plist, iOS bloquea y el error es opaco (`-1022`). Ya está documentado en
`01-ARRANQUE-XCODE.md`. Consecuencia: en la revisión de App Store hay que
justificar la excepción; es habitual en apps de reproductor y se acepta con
explicación.

Además, si el panel está en `192.168.x.x`, iOS 14+ pide permiso de **red
local**. Sin `NSLocalNetworkUsageDescription` la conexión falla de forma
intermitente y difícil de diagnosticar.

---

## 5. Privacidad y `PrivacyInfo.xcprivacy`

Obligatorio desde mayo de 2024. Necesitas un `PrivacyInfo.xcprivacy` en el
bundle con:

- `NSPrivacyTracking = false` (si no haces tracking; no lo hagas).
- `NSPrivacyCollectedDataTypes`: si no envías nada a tus servidores, va vacío.
  Si añades analítica o crash reporting, decláralo.
- `NSPrivacyAccessedAPITypes` con los motivos: `UserDefaults` (`CA92.1`),
  timestamps de ficheros si los usas (`C617.1`), etc.

Y una **política de privacidad con URL pública** en App Store Connect, aunque
la app no recoja nada. Apple la exige igualmente.

---

## 6. Distribución y cuentas

- Con Apple ID gratuito, el perfil caduca a los **7 días**: reinstalar cada
  semana. Es viable para probar, no para usar.
- El Programa de Desarrollador (99 $/año) es necesario para TestFlight, Ad Hoc
  y App Store. Se renueva; si no pagas, tus builds dejan de estar disponibles
  para testers.
- Un build subido a TestFlight caduca a los **90 días**.
- El `bundle id` es para siempre: elige `com.pollistv.ios` ahora.

---

## 7. Sincronización en segundo plano

WorkManager no existe. `BGTaskScheduler` es oportunista: iOS decide cuándo
ejecutarte y puede no hacerlo en días. No prometas "catálogo siempre
actualizado". Diseño honesto:

1. Sincronizar al abrir la app si el catálogo tiene más de X días.
2. Botón "Actualizar catálogo" manual con progreso.
3. `BGTaskScheduler` como extra, nunca como garantía.

---

## 8. Rendimiento y memoria en listas grandes

Tu catálogo VOD puede tener decenas de miles de entradas. En iOS:

- `LazyVGrid` con `AsyncImage` sin caché de disco provoca descargas repetidas.
  Si el scroll se nota, pasa a **Kingfisher** con caché en disco y límite de
  memoria.
- No cargues `get_vod_streams` completo en memoria si el panel soporta
  `limit` + `category_id`: pagina.
- El player no debe crearse dentro de una celda: una sola instancia de
  `AVPlayer` reutilizada, como tu `PollisTvPlayer` singleton.

---

## 9. Cosas que NO debes portar

- `DecoderMode`, `CodecSupport.deviceHevcReport()`, `isUnsupportedFormatError`:
  eran soluciones a hardware Android roto.
- `LivePlaylistRefreshInterceptor` (refresco de token de playlist): depende del
  comportamiento del panel con ExoPlayer. En AVPlayer, si la playlist caduca,
  recarga el `AVPlayerItem`.
- La UI de TV (`ui/tv/*`).
- Hilt. La inyección manual es suficiente y más legible en Swift.

---

## 10. Checklist de "no me van a rechazar por esto"

- [ ] La app arranca sin cuenta y explica qué es.
- [ ] Credenciales solo en Keychain.
- [ ] Sin contenido precargado ni enlaces a listas IPTV.
- [ ] Política de privacidad accesible desde la app y desde App Store.
- [ ] Botón de eliminar cuenta y datos.
- [ ] `PrivacyInfo.xcprivacy` presente en el bundle.
- [ ] Permiso de red local con texto explicativo.
- [ ] Sin uso de marcas de terceros en el nombre ni en las capturas.

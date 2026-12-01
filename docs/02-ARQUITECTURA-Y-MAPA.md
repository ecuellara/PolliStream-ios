# 02 · Arquitectura y mapa Android → iOS

La app Android es Clean Architecture con tres capas (`data`, `domain`, `ui`),
Hilt, Room, Retrofit y Media3. En iOS **mantén las mismas capas**: el valor de
tu proyecto Android es el diseño, no el framework. Lo que cambia es el pegamento.

---

## 1. Tabla de equivalencias

| Android (tu proyecto) | iOS / Swift | Nota |
|---|---|---|
| Jetpack Compose | **SwiftUI** | Misma idea declarativa; el estado se comparte con `@State`/`@Observable` |
| `ViewModel` + `StateFlow` | `@Observable @MainActor final class` | Sin librería. El objeto vive en la vista con `@State` o en el entorno |
| Hilt / `@Inject` | **Inyección manual por constructor** + un `AppEnvironment` | Con 6 dependencias no necesitas contenedor. No metas Swinject |
| Navigation Compose | `NavigationStack` + `enum Route: Hashable` | `navigationDestination(for:)` |
| Room | **SwiftData** (o GRDB si necesitas SQL fino) | SwiftData para favoritos/historial; GRDB si el catálogo crece mucho |
| DataStore Preferences | `UserDefaults` (no secreto) + **Keychain** (credenciales) | El Keychain sobrevive a la desinstalación: tenlo en cuenta |
| Retrofit + kotlinx.serialization | `URLSession` + `Codable` + `async/await` | Sin dependencias externas |
| OkHttp interceptors | `APIClient` que construye la URL / `URLProtocol` | Un interceptor de auth aquí es solo un helper |
| Media3 ExoPlayer | **AVPlayer / AVPlayerItem** | HLS y MP4 nativos; **MPEG-TS progresivo NO** (ver doc 05) |
| Coil | `AsyncImage` (nativo) o Kingfisher | `AsyncImage` no cachea en disco: si hace falta, Kingfisher |
| WorkManager | `BGTaskScheduler` (muy limitado) | Mejor: sincronización al abrir la app y botón manual |
| MediaSession + foreground service | `AVAudioSession` + `MPNowPlayingInfoCenter` | Se activa al reproducir; no hay servicio permanente |
| PiP de Android | `AVPictureInPictureController` (viene con `AVPlayerViewController`) | Gratis si activas el modo background `audio` |
| Google Cast Android | **Google Cast SDK para iOS** | Mismo protocolo, distinto SDK. Fase tardía |
| Control de Roku / DLNA propio | Reutiliza **tal cual** el protocolo HTTP del Android | Es código de red puro: puertos, endpoints y payloads no cambian |
| Tema Compose (`ColorScheme`) | `Theme` + `EnvironmentValues` | Tus 5 paletas se portan 1:1, son valores hex |
| `SavedStateHandle` (args de navegación) | `Route` con parámetros `Hashable` | Tipado, mejor que un mapa de strings |
| `Result<T>` de Kotlin | `async throws` | Los errores se propagan; no envuelvas en `Result` salvo en repositorios |

---

## 2. Estructura de carpetas recomendada

```
PolliStream/
├─ App/
│  ├─ PolliStreamApp.swift
│  ├─ RootView.swift
│  └─ AppEnvironment.swift        // composición de dependencias
├─ Core/
│  ├─ Models.swift                // DTOs de Xtream
│  ├─ XtreamAPI.swift             // red
│  ├─ StreamURLBuilder.swift      // /live /movie /series
│  ├─ SessionStore.swift          // cuentas + Keychain
│  └─ Keychain.swift
├─ Data/
│  ├─ LiveRepository.swift
│  ├─ VodRepository.swift
│  ├─ SeriesRepository.swift
│  └─ WatchHistoryStore.swift     // SwiftData
├─ Features/
│  ├─ Login/
│  ├─ Home/
│  ├─ Live/
│  ├─ Movies/
│  ├─ Series/
│  ├─ Player/
│  └─ Profile/
└─ Design/
   ├─ Theme.swift
   └─ Components/
```

Regla: `Features/` no habla HTTP. Las vistas llaman a repositorios, los
repositorios llaman a `XtreamAPI`. Igual que en Android.

---

## 3. Concurrencia: la única regla que importa

- Toda la UI y los objetos `@Observable` que la alimentan van anotados
  **`@MainActor`**.
- `XtreamAPI` es un **`actor`**: serializa el acceso y evita condiciones de
  carrera sin locks.
- Las llamadas de red se hacen con `async/await`; nunca `DispatchQueue`.
- Un `Task` por evento de usuario. Cancela las tareas de búsqueda cuando el
  texto cambie (`Task` guardado en el modelo + `.cancel()`).

Equivalente a `viewModelScope.launch`: no existe. Usa `Task { }` dentro de
métodos `@MainActor`; el ciclo de vida lo controla la vista con `.task { }`
(cancela al desaparecer).

---

## 4. Red: lo que ya sabes de tu panel

Endpoints reales de tu Android (`XtreamApi.kt`), que se portan tal cual:

```
GET {server}/player_api.php?username=&password=
GET ...&action=get_live_categories
GET ...&action=get_live_streams&category_id=&limit=
GET ...&action=get_short_epg&stream_id=&limit=3
GET ...&action=get_vod_categories
GET ...&action=get_vod_streams&category_id=&limit=
GET ...&action=get_vod_info&vod_id=
GET ...&action=get_series_categories
GET ...&action=get_series&category_id=&limit=
GET ...&action=get_series_info&series_id=
```

URLs de reproducción (`StreamURLBuilder.swift`):

```
{server}/live/{user}/{pass}/{streamId}.m3u8   ← HLS (iOS nativo)
{server}/live/{user}/{pass}/{streamId}.ts     ← MPEG-TS (iOS NO nativo)
{server}/movie/{user}/{pass}/{streamId}.{ext}
{server}/series/{user}/{pass}/{episodeId}.{ext}
```

**Trampa 1 — IDs.** Xtream devuelve `stream_id`, `category_id` o `vod_id`
como número o como texto según el panel. En Kotlin lo resolviste con
`FlexibleSerializers`. En Swift está resuelto en `Models.swift` con
`looseString` / `looseInt` / `looseBool`. No lo cambies por `Decodable` puro.

**Trampa 2 — listas vacías.** Muchos paneles devuelven `{}` en lugar de `[]`
cuando una categoría no tiene contenido. `XtreamAPI.fetchArray` ya lo maneja.

**Trampa 3 — timeouts.** Tus paneles tardan en `get_vod_streams` con catálogos
grandes. `timeoutIntervalForRequest = 25` y `waitsForConnectivity = true` en
`XtreamAPI.swift`.

---

## 5. Persistencia: qué guardar y dónde

| Dato | Dónde | Motivo |
|---|---|---|
| Servidor, usuario, contraseña | **Keychain** (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`) | Es una credencial; `UserDefaults` es un plist legible |
| Cuenta activa, orden de cuentas | `UserDefaults` | No es secreto; solo referencia |
| Favoritos de canales | SwiftData | Consultas y orden por fecha |
| Historial / continuar viendo | SwiftData | Igual que tu `WatchHistoryEntity` |
| Catálogo sincronizado | SwiftData o JSON en Application Support | Tu app sincroniza VOD/series completos |
| Formato de stream, frecuencia de sync | `UserDefaults` | Preferencia por cuenta |

Tu `SessionDataStore` limita a **3 cuentas** y usa `id = "{user}@{server}"`.
Mantén esa regla: ya está implementada en `SessionStore.swift`.

> Ojo: en iOS el Keychain **persiste tras desinstalar la app**. Si quieres
> "borrado limpio", guarda un flag en `UserDefaults` y purga el Keychain al
> arrancar si el flag no existe.

---

## 6. Player: lo que cambia de verdad

| Necesidad Android (Media3) | iOS (AVPlayer) |
|---|---|
| HLS (`.m3u8`) | Nativo, sin configuración |
| MP4 / MOV | Nativo |
| MKV, AVI, WebM | **No nativo** → `MobileVLCKit` |
| MPEG-TS progresivo (`.ts`) | **No nativo** → `MobileVLCKit` o exigir HLS |
| Selección de calidad | `AVPlayerItem.preferredMaximumResolution` y `preferredPeakBitRate` (no hay selector de pistas como `DefaultTrackSelector`) |
| Pistas de audio | `AVMediaSelectionGroup` (`asset.mediaSelectionGroup(for: .audible)`) |
| Subtítulos | `AVMediaSelectionGroup` (`.legible`) o `AVPlayerItem.textStyleRules` |
| Reintentos / reconexión de directo | Tu watchdog de 15 s **sí hace falta**: `AVPlayerItem.status` + observación de `isPlaybackLikelyToKeepUp` |
| `resizeMode` | `AVPlayerLayer.videoGravity` (`.resizeAspect`, `.resizeAspectFill`, `.resize`) |
| PiP | `AVPlayerViewController.allowsPictureInPicturePlayback = true` |
| AirPlay | `AVRoutePickerView`, gratis con AVPlayer |
| Velocidad | `player.rate` |
| Buffer de directo | `AVPlayerItem.preferredForwardBufferDuration` |

Decisión pendiente (importante, ver doc 05): si tu panel entrega bien HLS,
**no metas VLCKit**. Si la mitad de tus canales solo existen en `.ts`, lo
necesitarás y cambia el diseño del player: VLCKit no se integra con
`AVPlayerViewController`, tiene su propio `VLCMediaPlayer` + vista UIView.

Adaptación concreta de tu `LiveStreamFormat`:

```swift
enum LiveStreamFormat: String, Codable, CaseIterable {
    case auto, ts, m3u8
    var fileExtension: String { self == .ts ? "ts" : "m3u8" }
}
```

- `auto` → intenta `.m3u8`; si `AVPlayerItem` pasa a `.failed`, reintenta `.ts`
  **solo si has integrado VLCKit**. Sin VLCKit, `auto` == `m3u8`.
- `ts` sin VLCKit debe mostrar un aviso honesto: "Este canal no está
  disponible en esta versión".

---

## 7. Navegación

Tu app Android tiene dos navegaciones (móvil y TV). En iOS hay una sola, con
dos presentaciones:

```swift
enum Route: Hashable {
    case movie(id: String)
    case series(id: String)
    case liveList(categoryID: String?)
    case player(PlaybackRequest)
}
```

iPad no necesita un árbol distinto: usa `NavigationSplitView` con la barra
lateral de secciones y el mismo `Route` en el detalle. Eso te da gratis la
experiencia de tablet sin duplicar pantallas.

---

## 8. Temas

Tus 5 paletas (`Color.kt`) son valores hex puros: se copian tal cual a
`Theme.swift`. Ya está portada la paleta **RED** (la de por defecto). Para las
otras cuatro, crea un `Theme` por paleta y guárdala en `UserDefaults`.

No uses `Color("nombre")` con assets a mano: los tokens en código son más
fáciles de revisar y de comparar con el Android.

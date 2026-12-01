# 03 · Paridad funcional Android → iOS

> **Actualización (entrega del 30/11/2026):** todas las pantallas y funciones
> marcadas `P` en esta tabla están implementadas en el código de
> `PolliStream/`. La columna de estado se conserva como registro del mapeo
> Android → iOS. Lo que sigue pendiente es la **verificación de compilación**,
> no la escritura del código.

Estados: `—` no empezado · `→` portado en el esqueleto · `P` pendiente de portar.

## Pantallas

| Android | iOS | Estado | Notas de port |
|---|---|---|---|
| `LoginScreen` + `LoginViewModel` | `LoginView` | → | Mismo `player_api.php`; validar `user_info.status == "Active"` |
| `MainScreen` (Scaffold + bottom bar) | `RootView` + `TabView` | → | 4 pestañas: Inicio, En vivo, Películas, Series |
| `HomeScreen` | `HomeView` | → | Carruseles horizontales; en iPad, más columnas |
| `LiveTvScreen` (categorías) | `LiveView` (chips) | → | Chips horizontales arriba, lista/grid debajo |
| `LiveChannelListScreen` | `LiveView` | → | Añadir favoritos y EPG corto en M3 |
| `MovieGridScreen` | `MoviesView` | P | `LazyVGrid`; en iPad `adaptive(minimum: 160)` |
| `MovieDetailScreen` | `MovieDetailView` | P | Hero + sinopsis + botón reproducir |
| `VodCategoryDetailScreen` | `MoviesView(categoryID:)` | P | Filtro por categoría, misma vista |
| `SeriesScreen` | `SeriesView` | P | Grid con carátula |
| `SeriesCategoryDetailScreen` | `SeriesView(categoryID:)` | P | Igual que películas |
| `SeriesDetailScreen` | `SeriesDetailView` | P | Temporadas en `DisclosureGroup` o picker |
| `PlayerScreen` | `PlayerScreen` | → | AVPlayerViewController + PiP + AirPlay |
| `ProfileScreen` | `ProfileView` | P | Cuentas, formato de stream, tema, sync |
| `SyncScreen` + `SyncViewModel` | `SyncView` | P | Progreso por fases; `BGTaskScheduler` opcional |
| `TvMainScreen`, `ui/tv/*` | **no se porta** | — | Es la UI de Android TV; en iOS no aplica |

## Funciones transversales

| Función | Android | iOS | Estado |
|---|---|---|---|
| Multi-cuenta (máx. 3) | `SessionDataStore.saveSession` | `SessionStore.add` | → |
| Credenciales cifradas | DataStore + Security Crypto | Keychain | → |
| Cuenta activa persistente | `active_account_id` | `UserDefaults` `active.v1` | → |
| Formato de directo AUTO/TS/M3U8 | `LiveStreamFormat` | `LiveStreamFormat` | P (decidir VLCKit) |
| Fallback automático HLS→TS | `PlayerViewModel.observeLiveFallback` | mismo patrón en `PlayerViewModel` | P |
| Reconexión de directo (watchdog 15 s) | `PollisTvPlayer.startLiveWatchdog` | Necesario: `AVPlayerItem.status` + timers | P |
| Reintento de decoder por software | `DecoderMode` | **no aplica**: iOS decodifica HEVC en hardware | — |
| Selección de calidad | `DefaultTrackSelector` | `preferredMaximumResolution` | P |
| Pistas de audio / subtítulos | `TrackSelectionOverride` | `AVMediaSelectionGroup` | P |
| Favoritos de canales | Room `FavoriteLiveChannelDao` | SwiftData | P |
| Historial + continuar viendo | Room `WatchHistoryDao` | SwiftData | P |
| Autoplay siguiente episodio | `NextEpisodeResolver` | mismo resolver en dominio | P |
| EPG corto (3 programas) | `get_short_epg` | mismo endpoint | P |
| Búsqueda de VOD | `searchVodStreams` | mismo endpoint + `.searchable` | P |
| Filtro de calidad en URL (`?q=`) | `VodRepository.getStreamUrl` | `StreamURLBuilder` | P |
| Sync de catálogo (frecuencia) | WorkManager + `SyncFrequency` | al abrir app + botón; `BGTaskScheduler` opcional | P |
| Temas (5 paletas) | `ColorPalette` | `Theme` + `UserDefaults` | RED portada; resto P |
| PiP | `PipUtils` | `AVPlayerViewController` | → |
| Chromecast | `CastController` (Cast SDK) | Google Cast SDK iOS | P (fase 5) |
| Roku / DLNA | `RokuController`, `DlnaController` | mismo protocolo HTTP | P (fase 5, reutilizable) |
| Abrir en app externa (VLC) | `openCurrentStreamExternally` | `UIApplication.shared.open(url)` | P |
| Ajuste de volumen interno | `VolumeController` | `player.volume` (no tocar el volumen del sistema) | P |
| Audio focus | `AudioFocusRequest` | `AVAudioSession` `.playback` + interrupciones | P |
| Orientación libre en player | `requestedOrientation` | `.supportedInterfaceOrientations` / `AppDelegate` | P |

## Lo que **no** tiene equivalente y hay que decidir

1. **`.ts` en directo.** No hay decoder nativo. Opciones en doc 05.
2. **Sincronización en segundo plano real.** iOS no permite workers libres.
   Lo honesto es sincronizar al abrir y ofrecer "Actualizar catálogo" manual.
3. **Instalación por APK.** En iOS la distribución es TestFlight o App Store
   (o Ad Hoc con 100 dispositivos/año). No hay sideload libre.
4. **Código de TV.** El proyecto Android TV no se reutiliza; si algún día
   quieres tvOS sería un target nuevo con foco/D-pad.

## Orden recomendado (no portes pantalla por pantalla "en diagonal")

1. Red + modelos + sesión (lo compartido) → 2. Login → 3. En vivo + player
HLS → 4. Películas → 5. Series + siguiente episodio → 6. Persistencia
(favoritos/historial) → 7. Perfil/ajustes/sync → 8. iPad y pulido → 9. Cast,
Roku, temas restantes.

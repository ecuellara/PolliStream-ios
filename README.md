# PolliStream iOS (iPhone + iPad)

Cliente IPTV para servidores Xtream Codes. Port del proyecto Android de
`E:\Pollistv-android` a Swift + SwiftUI, con la interfaz oscura tipo
"StreamVerse" de la referencia.

> **Estado real:** implementación completa escrita en este equipo Windows.
> **No se ha compilado todavía**: aquí no existen Xcode ni el SDK de iOS. La
> primera verificación de compilación la hace el workflow de GitHub Actions
> (`.github/workflows/ios.yml`) en un runner macOS, o tú en un Mac alquilado.
> Nada de lo que sigue debe considerarse "verificado" hasta ver ese build en
> verde.

## Qué está implementado

| Área | Detalle |
|---|---|
| Login | Validación real contra `player_api.php`, sesión en Keychain, hasta 3 cuentas, acceso rápido a cuentas guardadas |
| Inicio | Hero de pósters 2:3, "Continuar viendo" con progreso, recomendados, series y canales |
| Películas | Categorías + grid + búsqueda local + detalle con sinopsis y reproducción |
| Series | Categorías + grid + detalle con temporadas y episodios; siguiente episodio automático |
| En vivo | Categorías + grid de canales + detalle con EPG (cuando el panel lo publica) |
| Reproductor | AVPlayer (HLS/MP4) con PiP y AirPlay; VLCKit opcional para `.ts`/MKV/AVI |
| Perfil | Cuentas, tema (6 paletas), formato en vivo, calidad, filtro de adultos, autoplay, borrado de datos |
| Persistencia | Historial + favoritos en JSON atómico en Application Support |
| iPad | Barra superior con navegación en píldoras (como la referencia); iPhone con tab bar nativa |
| Accesibilidad | Etiquetas en controles, Dynamic Type, objetivos táctiles de 44 pt |

## Cómo compilar sin Mac (recomendado)

1. Crea un repositorio privado y sube esta carpeta.
2. Ve a **Actions › iOS › Run workflow** (o haz push a `main`).
3. El job `build` ejecuta `xcodegen generate` y compila con
   `CODE_SIGNING_ALLOWED=NO` en un runner `macos-15`. **No necesita cuenta de
   Apple**: sirve para descubrir errores de compilación.
4. Cuando esté verde y quieras instalar en tu iPhone/iPad, configura los
   secretos y lanza el job `testflight` (ver `docs/07-CI-SIN-MAC.md`).

Detalle completo del flujo y de los secretos en `docs/07-CI-SIN-MAC.md`.

### Instalar en tu iPhone hoy, sin Mac ni cuenta de pago

El job **`IPA sin firmar (Sideloadly)`** (manual, `package_ipa = true`) genera un
`.ipa` arm64 listo para firmar en Windows con Sideloadly y un Apple ID gratuito
(válido 7 días). Pasos exactos, límites y errores típicos en
`docs/08-PROBAR-EN-IPHONE.md`.

## Cómo compilar en un Mac

```bash
brew install xcodegen
xcodegen generate
open PolliStream.xcodeproj
```

Para activar MPEG-TS (`.ts`), MKV y AVI:

```bash
# descomenta pod 'MobileVLCKit' en el Podfile
pod install
open PolliStream.xcworkspace
```

El código usa `#if canImport(MobileVLCKit)`, así que compila con o sin el pod;
sin él, los canales `.ts` muestran un aviso y el botón "Abrir en VLC".

## Estructura

```
PolliStream/
  App/            entrada, shell adaptativo (iPhone tab bar / iPad top bar), rutas
  Core/           modelos, API Xtream, URLs, Keychain, sesión, ajustes, factoría de reproducción
  Data/           CatalogStore (por categoría) y LibraryStore (historial/favoritos)
  Design/         tokens de tema + componentes
  Features/       Login, Home, Browse, Live, Detail, Search, Player, Profile
  Resources/      Info.plist, PrivacyInfo.xcprivacy, Assets.xcassets
PolliStreamTests/ pruebas de decodificación, URLs y motor de reproducción
docs/             guía de arranque, arquitectura, paridad, roadmap, riesgos, CI
```

## Decisiones basadas en el panel real (`tuplay.online`)

Verificado contra la cuenta demo:

- `get_vod_streams` completo supera **5 MB** y el panel **ignora `limit` y
  `search`**; `get_series` sin categoría **agota el tiempo**. Por eso todo se
  carga **por categoría** y se cachea en memoria.
- Los IDs llegan como número o texto según el endpoint; los decodificadores son
  tolerantes (`category_id: "905"` con `stream_id: 767519`).
- HLS responde `application/vnd.apple.mpegurl` (AVPlayer) y TS responde
  `video/mp2t` (necesita VLCKit).
- Las categorías incluyen separadores con emojis y contenido para adultos: se
  ocultan por defecto.

## Limitaciones conocidas

- **Búsqueda**: solo sobre las categorías ya abiertas en la sesión; el panel no
  ofrece búsqueda global sin descargar el catálogo completo.
- **EPG**: muchos canales devuelven `epg_listings` vacío; la UI lo indica.
- **`.ts` sin VLCKit**: no reproducible con AVPlayer. El pod es una decisión de
  producto pendiente.
- **Chromecast / Roku / DLNA**: no portados en esta entrega.
- **App Store**: no se ha preparado ficha ni revisión; el objetivo acordado es
  TestFlight interno.

## Credenciales

La cuenta demo usada para validar la API **no está escrita en el código**. Se
introduce en la pantalla de login y se guarda en el Keychain del dispositivo.

# PolliStream iOS (iPhone + iPad)

Cliente IPTV para servidores Xtream Codes. Port del proyecto Android de
`E:\Pollistv-android` a Swift + SwiftUI, con la interfaz oscura tipo
"StreamVerse" de la referencia.

> **Estado real:** el proyecto **compila y pasa los tests** en GitHub Actions
> (runner `macos-15`): `** BUILD SUCCEEDED **` y 10/10 tests, tanto sin pods como
> con `MobileVLCKit` enlazado. No hay Mac en este equipo; toda la verificación de
> compilación la hace el workflow `.github/workflows/ios.yml`. Lo que **no** está
> verificado es la ejecución en un dispositivo real ni el layout final: eso se
> cierra con la primera instalación.

## Qué está implementado

| Área | Detalle |
|---|---|
| Login | Validación real contra `player_api.php`, sesión en Keychain, hasta 3 cuentas, acceso rápido a cuentas guardadas |
| Inicio | Hero de pósters 2:3, "Continuar viendo" con progreso, recomendados, series y canales |
| Películas | Categorías + grid + búsqueda local + detalle con sinopsis y reproducción |
| Series | Categorías + grid + detalle con temporadas y episodios; siguiente episodio automático |
| En vivo | Categorías + grid de canales + detalle con EPG (cuando el panel lo publica) |
| Reproductor | AVPlayer primero (HLS/MP4/TS) con PiP y AirPlay; VLCKit como respaldo automático y para MKV/AVI/WebM/FLV |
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
4. Para instalar en tu iPhone/iPad sin pagar nada, usa el modelo Velora:
   descarga el `.ipa` sin firmar y fírmalo en tu PC con tu Apple ID
   (`docs/08-PROBAR-EN-IPHONE.md`).

Detalle completo del flujo y de los secretos en `docs/07-CI-SIN-MAC.md`.

### Instalar en tu iPhone hoy, sin Mac ni cuenta de pago

El mismo modelo que usa Velora: **el `.ipa` se distribuye sin firmar y cada
persona lo firma con su Apple ID**. Apple ID gratuito = 7 días por firma;
cuenta de 99 €/año = 12 meses.

| Job (manual, `package_ipa = true`) | Artefacto | Peso | Qué reproduce |
|---|---|---|---|
| `IPA sin firmar (Sideloadly)` | `PolliStream-unsigned-ipa-<n>` | ~0,4 MB | HLS/MP4 con AVPlayer; `.ts` si AVPlayer lo demuxa |
| `IPA sin firmar con VLCKit` | `PolliStream-vlc-ipa-<n>` | ~16,4 MB | Todo lo anterior + MKV/AVI/WebM/FLV y respaldo VLC |

Pasos, límites y errores típicos en `docs/08-PROBAR-EN-IPHONE.md`.

## Cómo compilar en un Mac

```bash
brew install xcodegen
xcodegen generate
pod install          # MobileVLCKit 3.7.5
open PolliStream.xcworkspace
```

El `Podfile` ya trae `MobileVLCKit` activo. El código usa
`#if canImport(MobileVLCKit)`, así que también compila sin el pod (job `build` y
tests del CI, que no instala pods): en ese caso solo hay AVPlayer.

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
  `video/mp2t` (AVPlayer lo intenta; VLCKit como respaldo).
- Las categorías incluyen separadores con emojis y contenido para adultos: se
  ocultan por defecto.

## Limitaciones conocidas

- **Búsqueda**: solo sobre las categorías ya abiertas en la sesión; el panel no
  ofrece búsqueda global sin descargar el catálogo completo.
- **EPG**: muchos canales devuelven `epg_listings` vacío; la UI lo indica.
- **PiP/AirPlay**: funcionan con AVPlayer. Si el contenido cae al motor VLC
  (MKV/AVI o `.ts` que AVPlayer no demuxa), no hay PiP ni AirPlay.
- **Chromecast / Roku / DLNA**: no portados en esta entrega.
- **Distribución**: `.ipa` sin firmar, modelo Velora. Apple ID gratuito = 7 días
  por firma; 99 €/año = 12 meses. Nunca se publica en la App Store.

## Credenciales

La cuenta demo usada para validar la API **no está escrita en el código**. Se
introduce en la pantalla de login y se guarda en el Keychain del dispositivo.

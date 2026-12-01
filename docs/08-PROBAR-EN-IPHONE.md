# 08 · Instalar PolliStream en un iPhone/iPad real (sin Mac)

El repositorio ya produce un **`.ipa` sin firmar** desde GitHub Actions:

- Workflow: `iOS` → job **`IPA sin firmar (Sideloadly)`**.
- Se lanza a mano: **Actions › iOS › Run workflow** con
  `package_ipa = true`.
- Artefacto descargable: **`PolliStream-unsigned-ipa-<n>`** (30 días).

Ese `.ipa` **no se puede instalar tal cual**: iOS exige firma. Hay dos caminos
reales desde Windows.

| | Sideloadly + Apple ID gratis | TestFlight (Apple Developer) |
|---|---|---|
| Coste | 0 € | 99 €/año |
| Duración de la app instalada | **7 días** (re-firmar cada semana) | 90 días por build |
| Cable USB | Sí, cada vez | No |
| Límite | 3 apps, 10 App IDs/semana | 100 testers internos |
| Requiere | Windows + Apple ID | Solo los 6 secretos del repo |
| Recomendado para | Probar hoy, sin gastar | Uso continuado y familia |

---

## Opción A · Sideloadly con Apple ID gratuito

### 1. Requisitos en el PC

1. **Apple Devices** (Microsoft Store) o iTunes: instala los drivers del
   dispositivo. Sin esto, Sideloadly no ve el iPhone.
2. **Sideloadly** (sideloadly.io) — versión Windows.
3. Un **Apple ID** normal. No hace falta cuenta de desarrollador; Apple te
   emite un certificado de desarrollo gratuito válido 7 días.

### 2. Preparar el iPhone

1. Conecta por USB y pulsa **Confiar** en el aviso del teléfono.
2. **Ajustes › Privacidad y seguridad › Modo de desarrollador › Activar** y
   reinicia. Sin esto, iOS 16+ rechaza apps firmadas con perfil gratuito.
3. Comprueba que el dispositivo aparece en Sideloadly.

### 3. Descargar el `.ipa`

En GitHub: **Actions › iOS › última ejecución con `package_ipa` › Artifacts ›
`PolliStream-unsigned-ipa-<n>`**. Se descarga un `.zip`; dentro está
`PolliStream-unsigned.ipa`.

O por consola, con `gh` autenticado:

```powershell
gh run download <run-id> -n PolliStream-unsigned-ipa-<n> -D .
```

### 4. Firmar e instalar

1. Abre Sideloadly, arrastra el `.ipa` y escribe tu Apple ID.
2. Si aparece **"The App ID cannot be registered"** (el identificador
   `com.pollistv.ios` ya existe en otra cuenta), activa la opción de cambiar el
   bundle ID en Sideloadly y usa algo único, p. ej. `com.tunombre.pollistv`.
3. Pulsa **Start** e introduce la contraseña de tu Apple ID (o el código de
   app-specific password si lo pide).
4. En el iPhone: **Ajustes › General › VPN y gestión de dispositivos ›
   Desarrollador › Confiar**.

### 5. Mantenerla viva

A los 7 días la app deja de abrir. Vuelve a lanzar el job `ipa` (o reutiliza el
mismo `.ipa` del artefacto) y repite el paso 4. Sideloadly reutiliza el
certificado mientras no expire.

> **Aviso:** con perfil gratuito el sistema puede revocar el certificado si se
> reinstala muchas veces. Para uso diario, la opción B es mucho más cómoda.

---

## Opción B · TestFlight (recomendada si vas a usarla de verdad)

Necesitas **Apple Developer Program** (99 €/año). Con eso:

1. Crea el App ID `com.pollistv.ios` en developer.apple.com.
2. Crea una **App Store Connect API Key** y un certificado de distribución.
3. Guarda los 6 secretos en **Settings › Secrets and variables › Actions**
   (lista exacta y cómo generarlos en `docs/07-CI-SIN-MAC.md`).
4. **Actions › iOS › Run workflow** con `deploy_testflight = true`.

El build aparece en TestFlight en ~10–20 minutos y se instala sin cable. Caduca
a los 90 días; basta con volver a lanzar el job.

---

## Qué incluye y qué no incluye este `.ipa`

Verificado sobre el artefacto real (run `46548666165`):

| Comprobación | Resultado |
|---|---|
| Binario | Mach-O `0xFEEDFACF`, `cputype = 16777228` (arm64) |
| `CFBundleIdentifier` | `com.pollistv.ios` |
| `MinimumOSVersion` | `17.0` |
| `UIDeviceFamily` | `[1, 2]` (iPhone + iPad) |
| ATS | `NSAllowsArbitraryLoads = true` (necesario para paneles IPTV por `http`) |
| Fondo | `UIBackgroundModes = ["audio"]` |
| Icono | `Assets.car` + `AppIcon60x60@2x` / `AppIcon76x76@2x~ipad` |

**No incluye VLCKit.** El `Podfile` lo trae comentado: el `.ipa` pesa 0,43 MB.
Consecuencia: los canales que solo existen en `.ts` **no se reproducen dentro
de la app**; el reproductor ofrece "Abrir en VLC". Para reproducirlos dentro
hay que descomentar `pod 'MobileVLCKit'` y añadir `pod install` al CI, lo que
sube el `.ipa` a ~50–60 MB y desactiva PiP/AirPlay en esos canales.

> Nota importante: la cuenta demo `demo02` caduca el **1 de diciembre de
> 2026**. Consigue una cuenta duradera antes de instalar, o la app abrirá pero
> el catálogo no cargará.

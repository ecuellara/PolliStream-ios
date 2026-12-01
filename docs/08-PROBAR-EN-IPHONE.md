# 08 · Instalar PolliStream en un iPhone/iPad real (sin Mac)

Este proyecto usa **el mismo modelo que Velora**: se distribuye un `.ipa` **sin
firmar** y cada persona lo firma con **su** Apple ID. No hay App Store, no hay
revisión, no hay cuenta de desarrollador obligatoria.

Consecuencia directa, y conviene que no te sorprenda:

| Apple ID | Duración de cada firma | Coste |
|---|---|---|
| Gratuito (*personal team*) | **7 días** | 0 € |
| Apple Developer Program | **12 meses** (perfiles Development/Ad Hoc) | 99 €/año |
| Enterprise | 12 meses, dispositivos ilimitados | 299 €/año |

Los 7 días no son una limitación del archivo: son el tope que Apple impone al
perfil que emite un Apple ID gratuito. Al séptimo día la app deja de abrir, la
vuelves a firmar y listo. No pierdes datos ni configuración.

## 1. Qué `.ipa` descargar

El workflow **iOS** tiene dos jobs manuales (`Actions › iOS › Run workflow` con
`package_ipa = true`). Producen artefactos distintos:

| Artefacto | Peso real | Motor | Cuándo usarlo |
|---|---|---|---|
| `PolliStream-vlc-ipa-<n>` | **16,49 MB** | AVPlayer + VLCKit 3.7.5 | **Recomendado.** Reproduce todo, incluido MKV/AVI/WebM/FLV |
| `PolliStream-unsigned-ipa-<n>` | **0,43 MB** | Solo AVPlayer | Prueba rápida o si el grande falla al instalar |

El grande incluye `Frameworks/MobileVLCKit.framework` (38,6 MB sin comprimir).
El binario de la app es idéntico en ambos: AVPlayer se intenta **primero** y VLC
entra solo si falla o si el contenedor es de los que AVPlayer no abre.

Descarga desde la página del run (Artifacts) o por consola:

```powershell
gh run download <run-id> -n PolliStream-vlc-ipa-<n> -D .
```

## 2. Requisitos en el PC

1. **Apple Devices** (Microsoft Store) o iTunes: instala los drivers del
   dispositivo. Sin esto, Sideloadly no ve el iPhone.
2. **Sideloadly** (sideloadly.io), versión Windows.
3. Un **Apple ID** normal. No hace falta cuenta de pago.

## 3. Preparar el iPhone

1. Conecta por USB y pulsa **Confiar** en el aviso del teléfono.
2. **Ajustes › Privacidad y seguridad › Modo de desarrollador › Activar** y
   reinicia. Sin esto, iOS 16+ rechaza las apps firmadas con perfil gratuito.
3. Comprueba que el dispositivo aparece en Sideloadly.

## 4. Firmar e instalar

1. Abre Sideloadly, arrastra el `.ipa` y escribe tu Apple ID.
2. Pulsa **Start** e introduce la contraseña (o un app-specific password si lo
   pide).
3. Espera: con VLCKit dentro, la firma tarda más porque Sideloadly también
   firma el framework incrustado.
4. En el iPhone: **Ajustes › General › VPN y gestión de dispositivos ›
   Desarrollador › Confiar**.

### Errores típicos

| Mensaje | Causa | Solución |
|---|---|---|
| *The App ID cannot be registered* | `com.pollistv.ios` ya existe en otra cuenta | Cambia el bundle ID en Sideloadly, p. ej. `com.tunombre.pollistv` |
| *Unable to install … invalid signature* | El framework incrustado no se firmó | Actualiza Sideloadly; si persiste, usa el `.ipa` pequeño |
| *Unable to install … device not eligible* | Falta el Modo de desarrollador | Paso 2 de la sección 3 |
| *Untrusted Developer* | Perfil sin confiar | Paso 4.4 |
| La app abre y se cierra sola | Perfil caducado | Vuelve a firmar (sección 5) |

## 5. Renovar cada 7 días

Antes de que caduque, abre Sideloadly y vuelve a instalar el **mismo** `.ipa`
con el mismo Apple ID. No hay que recompilar ni volver a descargar nada; el
artefacto dura 30 días en GitHub.

Los datos de la app (cuentas en Keychain, historial, ajustes) se conservan
mientras no desinstales.

## 6. Qué está verificado en este `.ipa`

Sobre el artefacto real del run `46555590265`:

| Comprobación | Resultado |
|---|---|
| Binario principal | Mach-O `0xFEEDFACF`, `cputype = 16777228` (arm64) |
| `CFBundleIdentifier` | `com.pollistv.ios` |
| `MinimumOSVersion` | `17.0` |
| `UIDeviceFamily` | `[1, 2]` (iPhone + iPad) |
| ATS | `NSAllowsArbitraryLoads = true` (paneles IPTV por `http`) |
| Fondo | `UIBackgroundModes = ["audio"]` |
| VLCKit | `MobileVLCKit.framework` incrustado, pod 3.7.5, `canImport` activo |
| Firma | **Ninguna**, a propósito |

## 7. Lo que no cubre

- **No hay distribución oficial**: cualquiera que instale esto lo firma con su
  cuenta. Apple puede revocar un certificado gratuito si se abusa.
- **No hay actualizaciones automáticas**: para una versión nueva hay que
  descargar otro `.ipa` y volver a firmar.
- **PiP y AirPlay no están disponibles** en los contenidos que caen a VLC; sí en
  los que reproduce AVPlayer.
- **La cuenta demo del panel caduca** el 1 de diciembre de 2026. Usa una cuenta
  duradera antes de probar el catálogo.

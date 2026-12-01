# 01 · Arranque en Xcode

Objetivo de este documento: pasar de "carpeta vacía en Windows" a "app que
arranca en simulador de iPhone y iPad con tu panel real".

---

## 0. La decisión que no se puede esquivar

`xcodebuild`, el simulador de iOS y la firma de apps **solo existen en macOS**.
Windows no puede compilar un `.ipa`, punto. Esto define tu primera compra o
alquiler, no una preferencia.

| Opción | Coste orientativo | Cuándo tiene sentido |
|---|---|---|
| **Mac mini M4** (16 GB) | ~700 € una vez | Desarrollo continuo, es la opción que recomiendo si el proyecto va en serio |
| **MacBook Air M2/M3** | ~1.000 € | Si además quieres movilidad |
| **Mac en la nube** (MacinCloud, MacStadium, Scaleway) | 20–60 €/mes | Probar el flujo antes de comprar; sesiones cortas |
| **Mac prestado / familiar** | 0 € | Solo si puedes usarlo varias horas por semana |

Requisitos de software:

- macOS **14.5 o superior** para Xcode 16 (Xcode 15 pide macOS 13.5).
- **Xcode 16.x** desde la Mac App Store (~10 GB, reserva 30 GB libres).
- Cuenta Apple. **Gratuita** = probar en tu propio iPhone 7 días por firma.
  **Apple Developer Program (99 $/año)** = TestFlight + App Store + firma de 1 año.

> Sin los 99 $/año puedes desarrollar y probar en tu dispositivo, pero no
> distribuir de forma cómoda. TestFlight es la vía realista para tus usuarios
> mientras la app no esté en la App Store.

---

## 1. Crear el proyecto (clic a clic)

1. Xcode → **File › New › Project…**
2. Pestaña **iOS** → **App** → Next.
3. Rellena:

| Campo | Valor |
|---|---|
| Product Name | `PolliStream` |
| Team | tu equipo (o *None* y luego lo pones) |
| Organization Identifier | `com.pollistv` |
| Bundle Identifier | `com.pollistv.ios` (se autocompleta) |
| Interface | **SwiftUI** |
| Language | **Swift** |
| Storage | **None** (la persistencia la decides tú en M3) |
| Include Tests | ✅ marcado |

4. Guarda el proyecto **dentro de `E:\PolliStream-ios`** (en el Mac será la
   misma carpeta del repo). Xcode crea `PolliStream.xcodeproj`.

> El bundle id **no puede ser** `com.pollistv.android`: son tiendas distintas y
> no hay relación entre ambas apps. Usa `com.pollistv.ios`.

---

## 2. Configurar el target (esto es donde se rompe el 80 % de los ports)

Selecciona el proyecto → target **PolliStream** → pestaña **General**:

| Ajuste | Valor | Por qué |
|---|---|---|
| **Minimum Deployments** | **iOS 17.0** | Te da `@Observable`, `NavigationStack` y `SwiftData` sin dolores |
| **Supported Destinations** | **iPhone** + **iPad** | Deja **NO** marcados Mac, Mac Catalyst, Apple Vision |
| **Targeted Device Family** | `1,2` (iPhone, iPad) | Ver pestaña Build Settings |
| Orientation (iPhone) | Portrait + Landscape | El player en horizontal es obligatorio en la práctica |
| Orientation (iPad) | las 4 | iPad multitarea |

En **Build Settings** verifica:

- `TARGETED_DEVICE_FAMILY = 1,2`
- `SUPPORTS_MACCATALYST = NO`
- `SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO` (si lo dejas en YES, la app
  aparecerá en la Mac App Store y no es lo que quieres; para Mac harás otro
  proyecto, como dijiste)

---

## 3. Info.plist: las claves que tu app necesita

Tu panel Xtream casi con seguridad es `http://` y con puerto no estándar. iOS
bloquea eso por defecto (App Transport Security), y el síntoma es un error
`-1022` sin más explicación. Abre el `Info.plist` (o la pestaña **Info** del
target) y añade:

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>

<!-- Solo si el panel está en la red local (192.168.x.x) -->
<key>NSLocalNetworkUsageDescription</key>
<string>PolliStream se conecta a tu servidor de TV en la red local.</string>

<!-- Reproducción en segundo plano y Picture in Picture -->
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>

<!-- Evita la pregunta de exportación de cifrado en cada subida -->
<key>ITSAppUsesNonExemptEncryption</key>
<false/>
```

Notas:

- `NSAllowsArbitraryLoads` es lo que hace funcionar a VLC, Infuse y casi
  cualquier cliente IPTV. En la revisión de Apple hay que justificarlo
  (contenido servido por el usuario en HTTP). Está explicado en
  `05-RIESGOS-Y-APPSTORE.md`.
- Si más adelante exiges HTTPS, puedes endurecerlo con
  `NSExceptionDomains` en vez de `NSAllowsArbitraryLoads`.
- La carpeta `PolliStream/Resources/` está pensada para `Info.plist` y
  `PrivacyInfo.xcprivacy` cuando los crees en Xcode.

---

## 4. Firma y primer dispositivo

1. Target → **Signing & Capabilities** → ✅ *Automatically manage signing*.
2. Team = tu Apple ID.
3. Conecta el iPhone por cable, actívalo en **Window › Devices and
   Simulators**, y selecciónalo como destino.
4. La primera vez el iPhone pide **Ajustes › General › VPN y gestión de
   dispositivos** → confiar en el desarrollador.
5. Con cuenta gratuita el perfil caduca a los **7 días**: hay que reinstalar.

**iPad**: mismo procedimiento, mismo build. Si el target incluye iPad, Xcode te
deja elegirlo como destino en cuanto esté conectado o en el simulador.

---

## 5. Arrastrar el código de arranque

En el Finder, arrastra la carpeta `PolliStream/` (la de dentro de este repo,
no la raíz) sobre el grupo del proyecto en Xcode. Marca:

- ✅ **Create groups** (no "Create folder references")
- ✅ **Add to targets: PolliStream**

Comprueba que no se haya duplicado `PolliStreamApp.swift` (Xcode ya creó uno).
Si existe duplicado, borra el que generó la plantilla y deja el del repo.

---

## 6. Criterio de aceptación del arranque

No avances a la fase 2 hasta que se cumpla **todo** esto:

- [ ] `⌘B` compila sin errores ni warnings nuevos.
- [ ] La app arranca en simulador **iPhone 15** y en **iPad Pro 13"**.
- [ ] Con la app vacía, aparece la pantalla de login.
- [ ] Metiendo servidor/usuario/clave reales, el login entra y ves la lista de
      categorías en vivo (aunque el diseño sea feo todavía).
- [ ] Matas la app y al reabrir sigues dentro (sesión en Keychain).
- [ ] Reproduces **un** canal HLS (`.m3u8`) con audio y vídeo.

Si el canal no arranca pero el login sí: es el problema `.ts` descrito en
`docs/05-RIESGOS-Y-APPSTORE.md`, no un bug tuyo.

---

## 7. Git

`E:\PolliStream-ios` todavía no es un repositorio. En el Mac:

```bash
cd PolliStream-ios
git init
git add .
git commit -m "Esqueleto iOS + documentación de port"
```

El `.gitignore` de la raíz ya excluye `xcuserdata`, `DerivedData`, `.ipa` y
cualquier `.xcconfig` con secretos.

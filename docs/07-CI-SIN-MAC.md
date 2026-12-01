# 07 — CI sin Mac: de Windows a TestFlight

Estado: **workflow y documento escritos, sin ejecutar**. La primera prueba real
es el primer push. Hasta que Actions no pinte verde, no hay garantía de compilar.

`.github/workflows/ios.yml` corre en `macos-15` con dos jobs:

| Job | Cuándo | Qué hace |
|---|---|---|
| `build` | push/PR a `main` | XcodeGen → build Debug en simulador → tests en iPhone 16 |
| `testflight` | solo manual | Archiva Release, exporta `.ipa` `app-store-connect` y lo sube con `altool` |

El job de TestFlight **no funciona sin firma**: exige certificado de
distribución y API key. Si falta un secreto, falla antes de subir nada.

## 1. Git y repo

Instala Git for Windows (`git-scm.com`); incluye `openssl` para el paso 5.
Crea el repo **vacío** en GitHub y sube:

```powershell
cd E:\PolliStream-ios
git init
git add .
git commit -m "Esqueleto iOS + CI sin Mac"
git branch -M main
git remote add origin https://github.com/<TU_USUARIO>/PolliStream-ios.git
git push -u origin main
```

> Repo privado: minutos macOS ×10 (2.000 gratis/mes ≈ 200). Público: gratis.

## 2. Ver el build
GitHub → **Actions** → workflow **iOS** → job `build`. Debe pasar XcodeGen,
generación, compilación y tests. Los fallos de test van en su propio paso, así
que no ocultan un error de compilación. Si algo falla, el log dice dónde.

## 3. App ID y registro en App Store Connect
1. `developer.apple.com` → Certificates, Identifiers & Profiles → **Identifiers**
   → **+** → App IDs → App. Bundle ID: `com.pollistv.ios`.
2. `appstoreconnect.apple.com` → **My Apps** → **+** → New App: platform iOS,
   name `PolliStream`, idioma español, bundle ID anterior, SKU `pollistream-ios`.
3. Copia tu **Team ID** (10 caracteres) desde Membership. No lo inventes.

## 4. API key de App Store Connect

Users and Access → **Integrations** → App Store Connect API → **Team Keys** →
**+**. Rol **App Manager** (o Admin). Descarga el `.p8` **una sola vez** y apunta:

- Key ID: `<APP_STORE_CONNECT_KEY_ID>`
- Issuer ID: `<APP_STORE_CONNECT_ISSUER_ID>` (UUID de la cabecera)
- Contenido del `.p8`, con las líneas `BEGIN/END PRIVATE KEY`.

## 5. Certificado de distribución sin Mac

Necesitas un certificado **Apple Distribution** con su clave privada. En Windows:

```powershell
openssl req -new -newkey rsa:2048 -nodes -keyout dist.key -out dist.csr `
  -subj "/CN=PolliStream Distribution"
```

Sube `dist.csr` en Certificates → **+** → Apple Distribution. Descarga el
`.cer`, conviértelo a `.p12` y a base64 (apunta la contraseña elegida):

```powershell
openssl x509 -inform DER -in distribution.cer -out distribution.pem
openssl pkcs12 -export -inkey dist.key -in distribution.pem -out dist.p12 `
  -passout pass:<PASSWORD>
[Convert]::ToBase64String([IO.File]::ReadAllBytes("dist.p12")) | Set-Content dist.p12.b64
```

Guarda `dist.key`/`dist.p12` fuera del repo y borra la clave privada al cargar
el secreto. El workflow importa el `.p12` a un llavero temporal del runner: no
hay rutas de certificado hardcodeadas.

## 6. Secretos en GitHub

Settings → Secrets and variables → Actions → **New repository secret**:

| Secreto | Valor |
|---|---|
| `APP_STORE_CONNECT_API_KEY_ID` | Key ID del paso 4 |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID del paso 4 |
| `APP_STORE_CONNECT_PRIVATE_KEY` | Contenido completo del `.p8` |
| `APPLE_TEAM_ID` | Team ID real de tu cuenta |
| `DISTRIBUTION_CERT_P12_BASE64` | Contenido de `dist.p12.b64` |
| `DISTRIBUTION_CERT_PASSWORD` | Contraseña del `.p12` |

Nunca pegues estos valores en un commit, issue o `project.yml`.

## 7. Lanzar TestFlight
Actions → **iOS** → **Run workflow** → `main` → marca `deploy_testflight` → Run.
Archiva con build number = número de ejecución, exporta el `.ipa` y lo sube.
Apple tarda unos minutos en procesarlo. Si falla en "Comprobar secretos", revisa
nombres y saltos de línea del `.p8`; si falla la firma, el certificado no es de
distribución o no pertenece a ese Team ID.

## 8. Testers internos y caducidad

TestFlight → **Internal Testing** → grupo y testers: hasta **100** usuarios
internos, sin revisión de Apple. Cada build **caduca a los 90 días**: relanza el
job antes para que nadie se quede sin versión. Un build caducado no se reactiva,
solo se sustituye.

## Límites y rollback

- **Rollback**: expira el build en TestFlight y vuelve a subir el commit
  anterior. No borres repo ni App ID: el bundle id es permanente.
- **Sin firma no hay `.ipa`**: el job lo dice en vez de fingir que funciona.
- **No se saltan tests** para desbloquear: `continue-on-error` está comentado.
- Antes de invitar testers, revisa `05-RIESGOS-Y-APPSTORE.md` (ATS, red local,
  `PrivacyInfo.xcprivacy`); el Info.plist debe declarar `ITSAppUsesNonExemptEncryption = false`.

## fastlane (alternativa)

`Gemfile` + `fastlane/`: `bundle install`, `bundle exec fastlane build`
(simulador, sin firma) o `APPLE_TEAM_ID=<TEAM_ID> bundle exec fastlane beta`
(TestFlight). Exige las mismas variables de entorno y el certificado en el
llavero. No se ha ejecutado todavía.

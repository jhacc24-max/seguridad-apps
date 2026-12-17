# 11 · Android nativo o Capacitor, iOS, Windows y Excel con macros

## Android (StockZap, Floristería, Desayunos tienen carpeta android con Java y Gradle)
1. **Llave de firma (keystore):** fuera del repo, respaldada en dos lugares, con contraseña fuerte. Activar **Play App Signing** para que Google guarde la llave final: si se pierde la suya, se puede cambiar.
2. **AndroidManifest:** `android:debuggable` ausente o `false` en release; `android:usesCleartextTraffic="false"`; `android:allowBackup="false"` si guarda datos de clientes; `exported` solo en lo necesario.
3. **network_security_config.xml:** sin `cleartextTrafficPermitted="true"` y sin `<certificates src="user"/>` en release.
4. **Capacitor:** `server.url` solo en desarrollo (nunca en release); `allowNavigation` con dominios propios; WebView con `androidScheme: "https"`.
5. **Nada secreto en el APK** (se descompila en minutos): solo la clave publishable de Supabase.
6. **Gradle:** dependencias bloqueadas (`04-dependencias.md`), `minifyEnabled true` en release.
7. **Escaneo del APK (opcional):** MobSF (GPL-3.0, activo) en Docker, solo con sus propios APK.

## iOS (albrisa tiene Swift/Capacitor)
- Datos sensibles en Keychain; ATS (App Transport Security) sin excepciones globales; sin claves en el bundle.

## Windows
- Programas propios: firmar el instalador si se reparte a clientes; si no, avisar que SmartScreen mostrará advertencia.
- PowerShell: nada de `Invoke-Expression` con texto de afuera; scripts con `Set-StrictMode`. El hook de calidad corre PSScriptAnalyzer.
- Archivos de configuración con claves: permiso solo para su usuario, nunca en el repo.

## Excel con macros (.xlsm de reportes-excel)
1. **Nunca** claves, tokens ni contraseñas en el VBA: la contraseña del proyecto VBA se quita en segundos.
2. Si el Excel lee Supabase, que use un usuario **de solo lectura** (como `supabase_read_only_user`) y solo las vistas que necesita.
3. **Firmar** las macros propias: para uso propio, certificado de `SelfCert.exe` (Office); para clientes, certificado de firma de código. Así Windows no obliga a "Desbloquear" a ciegas.
4. Un `.xlsm` **recibido** de afuera: revisarlo antes con `olevba archivo.xlsm` (oletools, BSD) y abrirlo con macros desactivadas.
5. El hook de calidad corre `xlflow lint` (MIT, activo) sobre `.bas`/`.cls`: avisa `Option Explicit` faltante, `On Error Resume Next` amplio y otros.

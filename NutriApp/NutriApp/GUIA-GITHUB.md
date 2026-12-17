# Instalar NutriApp en tu iPhone sin Mac (GitHub + Sideloadly)

Necesitas: un computador con Windows 10/11, tu iPhone, un cable USB y un Apple ID.
Con Apple ID gratuito la app dura 7 días y hay que reinstalarla.

## PARTE 1 – Compilar en GitHub

1. Crea una cuenta gratis en github.com.
2. Abre el archivo `.github/workflows/build.yml` con el Bloc de notas y cambia
   `com.cambiame.nutriapp` por algo único tuyo (minúsculas, sin espacios), ej: `com.juanperez.nutriapp`. Guarda.
3. En GitHub: botón "+" arriba a la derecha → New repository → nombre `nutriapp` → elige **Public** → Create repository.
   (Los repositorios públicos usan los Mac de GitHub gratis y sin límite.)
4. En la página del repositorio: "uploading an existing file" (o Add file → Upload files).
   Arrastra las carpetas `App`, `Compartido`, `Widget`, `.github` y el archivo `project.yml`. Espera a que terminen de cargar → Commit changes.
   - Si `.github` no se sube, haz Add file → Create new file, escribe como nombre `.github/workflows/build.yml` y pega el contenido del archivo.
   - Si ya subiste una versión anterior, vuelve a subir todo: GitHub reemplaza los archivos con el mismo nombre.
5. Pestaña **Actions** → "Compilar IPA" (si pide, acepta "I understand my workflows, go ahead and enable them") → **Run workflow** → Run workflow.
6. Espera ~10–15 min. Cuando salga el check verde ✅, entra a esa ejecución y baja a **Artifacts**. Descarga `NutriApp-ipa` y descomprime el .zip: dentro está `NutriApp.ipa`.
   - Si sale una cruz roja ❌: entra a la ejecución, abre el paso que falló, copia las líneas rojas de error y pásaselas a Claude.

## PARTE 2 – Preparar el computador

7. Desinstala iTunes e iCloud si los tienes de la Microsoft Store.
8. Instala iTunes (versión de apple.com, NO la de Microsoft Store) y iCloud desde apple.com. Reinicia el PC.
9. Instala Sideloadly desde sideloadly.io (versión más reciente).

## PARTE 3 – Preparar el iPhone

10. Conéctalo con el cable, desbloquéalo y toca "Confiar en este computador".
11. Activa el Modo desarrollador: Ajustes → Privacidad y seguridad → Modo desarrollador → activar → el iPhone se reinicia → confirma al volver a encender.
    (Si la opción no aparece, intenta instalar la app primero con Sideloadly y vuelve a buscarla.)

## PARTE 4 – Firmar e instalar con Sideloadly

12. Abre Sideloadly. Arriba debe aparecer tu iPhone (si no aparece: otro cable/puerto, iPhone desbloqueado, iTunes de apple.com).
13. Arrastra `NutriApp.ipa` a la ventana.
14. Escribe tu Apple ID (conviene uno secundario solo para esto) y presiona **Start**. Pon la contraseña y el código de verificación si lo pide.
15. Espera a que diga "Done".
16. En el iPhone: Ajustes → General → VPN y gestión de dispositivos → toca tu Apple ID → Confiar.
17. Abre NutriApp. Acepta permisos de cámara, Salud y notificaciones cuando los pida.
18. Agrega el widget: mantén presionada la pantalla de inicio → "+" → "Mis macros". Pega tu clave de API en Perfil para el análisis de fotos.

## Cada 7 días
Repite desde el paso 12 (mismo Apple ID). Con Apple ID gratuito no puedes tener más de 3 apps instaladas así a la vez.
Si Sideloadly avisa de un límite de Apple, espera unos días o usa otro Apple ID.

## Problemas frecuentes
- "Device not detected": cable, desbloquear, iTunes/iCloud de apple.com.
- Error con permisos o "entitlements" (Salud / datos compartidos): copia el mensaje exacto y pásaselo a Claude.
- Error de que el identificador ya existe o no está disponible: cambia el BUNDLE_ID en build.yml y vuelve a compilar.

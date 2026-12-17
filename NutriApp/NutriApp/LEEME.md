# NutriApp – cómo abrirla en Xcode (≈15 min)

Requisitos: Mac con Xcode 15+ (iOS 17+), tu iPhone y un cable.

## 1. Crear el proyecto
1. Xcode → File → New → Project → iOS → **App**.
   - Product Name: `NutriApp` · Interface: SwiftUI · Storage: **None** (usamos SwiftData a mano).
   - Organization Identifier: algo tuyo, ej. `com.tunombre`.
2. Borra `ContentView.swift` y el archivo `NutriAppApp.swift` que Xcode creó.
3. Arrastra a tu proyecto los archivos de la carpeta **App/** (marca "Copy items if needed" y el target NutriApp).

## 2. Agregar el widget
1. File → New → Target → **Widget Extension**. Nombre: `NutriWidget`. Desmarca "Include Live Activity" y "Include Configuration App Intent".
2. Borra los archivos que Xcode genera dentro del widget y arrastra **Widget/NutriWidget.swift** a ese target.
3. Arrastra **Compartido/SharedStore.swift** y, en el panel derecho (Target Membership), marca **ambos** targets: `NutriApp` y `NutriWidget`. (`RingView.swift` solo necesita el target `NutriApp`.)

## 3. Capacidades (Signing & Capabilities)
En **ambos** targets (app y widget): + Capability → **App Groups** → crea `group.com.tunombre.nutri`.
En el target de la app: + Capability → **HealthKit**.
Luego abre `SharedStore.swift` y cambia `groupID` por tu grupo exacto.

## 4. Permisos (Info de la app → Custom iOS Target Properties)
- `Privacy - Camera Usage Description`: "Para escanear códigos de barras"
- `Privacy - Health Share Usage Description`: "Para leer tu peso, estatura y actividad"
- `Privacy - Health Update Usage Description`: "Para guardar tus comidas en Salud"

## 4b. Enlace del widget (para que al tocarlo abra la cámara)
En el target de la app → pestaña **Info** → **URL Types** → botón **+**:
- Identifier: `com.tunombre.nutriapp`
- URL Schemes: `nutriapp`

Así, al tocar el widget el iPhone abre la app directo en la cámara.

## 5. Ejecutar
Conecta el iPhone, selecciónalo arriba y presiona ▶. La primera vez: Ajustes → General → VPN y gestión de dispositivos → confiar en tu cuenta.
Para el widget: mantén presionada la pantalla de inicio → + → "Mis macros" (tamaño pequeño, el de 2×2 íconos).

## 6. Foto con IA
En la pestaña Perfil pega tu clave de API de Anthropic (console.anthropic.com). El modelo se cambia en `PhotoAnalysisService.swift`.

## Botón de cámara
En la barra de abajo hay un botón **Cámara** entre Hoy y Perfil. Al tocarlo se abre la cámara: si apuntas a un código de barras lo lee solo; si no, tomas la foto del plato con el botón blanco. Luego escribes la descripción ("200 g de arroz y un tomate" o "dos porciones de esto"), tocas Calcular, revisas los valores y guardas.

## Vitaminas y minerales
Al final de la pantalla **Hoy** hay un registro con 11 vitaminas, 8 minerales y omega-3 (EPA + DHA): cuánto llevas, la meta diaria OMS/FAO (según tu edad y sexo) y cuánto te falta. El sodio se muestra como tope máximo. No aparece en el widget ni en otras pantallas. Los valores salen de los productos con código de barras (Open Food Facts) y de las fotos analizadas por la IA; las comidas ingresadas a mano no los incluyen.

## Ejercicios y medicamentos
- Pestaña **Ejercicios**: hasta 7 rutinas (puedes renombrarlas). Cada ejercicio tiene peso con botones de ±2,5 kg, tipo de agarre (pronado 🫳, supino 🫴 o neutro 🫱, que puedes cambiar tocando el dibujo en cada ejercicio), series y repeticiones por serie, y una casilla de "hecho". Al marcar un ejercicio no se borra nada: las rutinas quedan guardadas con sus pesos, series y repeticiones, y solo la marca de "hecho" se reinicia sola al día siguiente. Hay una lista de 87 ejercicios en español con buscador (pecho, espalda, hombros, bíceps, tríceps, piernas, glúteos y abdomen), además de poleas y cardio (escaladora, trotadora, caminadora, elíptica, bicicleta estática, ruta en bicicleta, trote en calle) con tiempo y distancia.
- Pantalla **Hoy**: sección **Medicamentos de hoy**, también desde el botón "+" de arriba. Cada medicamento puede tener varios horarios; a cada hora llega una notificación diaria y marcas la casilla cuando lo tomas. La primera vez el iPhone pide permiso para notificaciones. Es solo un recordatorio.

Al marcar un ejercicio o un medicamento, la fila se pone verde con una marca ✔ y la etiqueta "Hecho" o "Tomado" (no se tacha el texto). En la lista de ejercicios, la primera opción es **Crear ejercicio nuevo**.

## Notas
- Si te sale un error al compilar, pégamelo y lo corrijo.
- Los productos chilenos salen de Open Food Facts; si falta uno, lo ingresas una vez y queda guardado en tu teléfono.
- Una cuenta gratuita de Apple Developer basta para instalarla en tu iPhone, pero la app caduca a los 7 días y hay que reinstalarla desde Xcode. Con la cuenta de pago (USD 99/año) dura un año.

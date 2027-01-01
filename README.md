# Poleana 3D (Android)

Juego tradicional mexicano: 4 fichas por jugador, 2 dados y de 2 a 4 jugadores. Usa un tablero 3D interactivo (cámara giratoria, fichas de ajedrez y dados con física) y cuenta con un tablero 2D nativo en Jetpack Compose como respaldo automático.

## Arquitectura

- **Android nativo (Kotlin + Jetpack Compose):** `PoleanaEngine.kt` + `PoleanaRouteGraph.kt` (reglamento canónico compartido 2026-12-31) y `CpuAi.kt` deciden tiradas, jugadas legales y turnos desde `GameViewModel.kt`.
- **Tablero 3D embebido:** El módulo web `assets/board3d/` (Three.js) se empaqueta dentro del APK y se ejecuta sin conexión en un `WebView` (`Board3DView.kt`) mediante `PoleanaBridge`.
- **Protocolo (`BoardProtocol.kt`):**
  - Android → 3D: `setup`, `state`, `roll`, `move`, `options`.
  - 3D → Android: `ready`, `error`, `pieceTap`, `chooseMove`, `animDone`.
  - Con tiempo máximo de animación de 6 s para que la partida nunca se bloquee.
- **Respaldo 2D:** Si el dispositivo no soporta WebGL, falla la carga o no responde en 12 s, la app cambia automáticamente a `Board2DWidget.kt` (Canvas nativo en Compose). También se puede alternar entre 2D y 3D desde el menú de la partida.

## Reglamento canónico (2026-12-31)

Disponible en la pantalla **"Cómo se juega"** (`RulesText.kt` / `RulesScreen.kt`) y
sincronizado con AI-Studio- y Poleana-2.5D contra la misma fuente:

- Perímetro de 60 casillas, patrón X,1,…,14 por lado. Azul a la izquierda, Rojo
  abajo, Amarillo a la derecha, Verde arriba. Coordenadas (fila, columna) 1–16.
- META = zigzag 1–7 de cada esquina, sin casilla extra; se entra desde el 9 propio
  y se termina en el zigzag 7 con número exacto.
- CASA / ZONA SEGURA = casillas 1–7 desplazadas de cada color. En cada 14 ajena
  se elige Ruta Recta o Ruta Segura (nunca la propia); la segura converge en el 4.
  De la X al zigzag 7: 61 movimientos por la recta, 70 por las tres casas ajenas.
- PATIO = 76 casillas dentro del enrejado; al capturar, el reo regresa al patio.
  CÁRCEL = toda la interfaz. Las posiciones antes moradas no son nada.
- Salir del patio: suma 6 a la X; 6 y 3 directo a la casilla 3; par de 6, torre
  en la X o una ficha a la casilla 6.
- Bono +10 al capturar consumiendo los dos dados; si ese avance captura otra
  vez, desencadena otro +10, repetible mientras cada captura sea legal.
- Torres: no entran a la casa/zona segura; ahí solo reos individuales/solos,
  uno por casilla. La torre debe separarse para usar la Ruta Segura.
- Policías Corruptos: desactivados por defecto salvo activación expresa; en
  esta app no hay modo jugable de Policías Corruptos.
- Pendientes sin decisión de Daniel (no canónicos, conservados):
  dobles/penalización y prioridades obligatorias.

## Tests

```sh
./gradlew :app:testDebugUnitTest
```

Incluye pruebas unitarias del motor de reglas (`PoleanaEngineTest.kt`), del protocolo 3D (`BoardProtocolTest.kt`) y prueba de interfaz con Robolectric + Compose UI (`PoleanaUiRobolectricTest.kt`).

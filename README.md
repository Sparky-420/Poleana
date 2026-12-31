# Poleana 3D (Android)

Juego tradicional mexicano: 4 fichas por jugador, 2 dados y de 2 a 4 jugadores. Usa un tablero 3D interactivo (cámara giratoria, fichas de ajedrez y dados con física) y cuenta con un tablero 2D nativo en Jetpack Compose como respaldo automático.

## Arquitectura

- **Android nativo (Kotlin + Jetpack Compose):** `PoleanaEngine.kt` (reglas de la casa v1) y `CpuAi.kt` deciden tiradas, jugadas legales y turnos desde `GameViewModel.kt`.
- **Tablero 3D embebido:** El módulo web `assets/board3d/` (Three.js) se empaqueta dentro del APK y se ejecuta sin conexión en un `WebView` (`Board3DView.kt`) mediante `PoleanaBridge`.
- **Protocolo (`BoardProtocol.kt`):**
  - Android → 3D: `setup`, `state`, `roll`, `move`, `options`.
  - 3D → Android: `ready`, `error`, `pieceTap`, `chooseMove`, `animDone`.
  - Con tiempo máximo de animación de 6 s para que la partida nunca se bloquee.
- **Respaldo 2D:** Si el dispositivo no soporta WebGL, falla la carga o no responde en 12 s, la app cambia automáticamente a `Board2DWidget.kt` (Canvas nativo en Compose). También se puede alternar entre 2D y 3D desde el menú de la partida.

## Reglas de la casa v1

Disponibles en la pantalla **"Cómo se juega"** (`RulesText.kt` / `RulesScreen.kt`):

- Circuito de 60 casillas (15 por lado) con salida en Rojo, Azul, Verde y Amarillo, escalera en zigzag de 7 y zona segura blanca de 7 hasta la meta.
- Salir de la cárcel: suma 6 a la casilla 0; 6 y 3 directo a la 3; doble 6 saca 1 ficha a la 6 o 2 fichas en torre a la 0.
- Los dobles otorgan turno extra.
- Comer exacto en casilla no segura devuelve la ficha rival a la cárcel y da +10 si el golpe consumió ambos dados.
- Una torre (2 fichas propias en la misma casilla) no se puede comer y bloquea el paso rival.
- Gana quien mete primero sus 4 fichas en la meta con número exacto.

## Tests

```sh
./gradlew :app:testDebugUnitTest
```

Incluye pruebas unitarias del motor de reglas (`PoleanaEngineTest.kt`), del protocolo 3D (`BoardProtocolTest.kt`) y prueba de interfaz con Robolectric + Compose UI (`PoleanaUiRobolectricTest.kt`).


## Godot 4 — prototipo jugable independiente

La primera integración Godot 4 se encuentra en [godot/](godot/README.md), en la rama [godot4-prototype](https://github.com/Sparky-420/Poleana/tree/godot4-prototype/godot). Es un proyecto separado del cliente Android Kotlin y del tablero Three.js; no reemplaza esos módulos.

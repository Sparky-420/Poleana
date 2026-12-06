# Poleana 3D (Flutter)

Juego tradicional mexicano: 4 fichas por jugador, 2 dados y de 2 a 4
jugadores. Usa un tablero 3D real (cámara giratoria, fichas de
ajedrez y dados con física) y tiene un tablero 2D de respaldo. No usa
código, imágenes ni marcas de otras apps.

## Arquitectura

- **Flutter manda.** `lib/game/poleana_engine.dart` (reglas de la casa
  v1) y `lib/game/cpu_ai.dart` deciden tiradas, jugadas legales y turnos.
- **El tablero 3D solo muestra y escucha.** Es un módulo web
  (`assets/board3d/`) que va dentro del APK y funciona sin internet. Se
  carga en un WebView (`webview_flutter`).
- **Protocolo** (`lib/board3d/board_protocol.dart`):
  - De Flutter al 3D: `setup`, `state` (fichas, dados, fichas que se
    pueden mover, destinos), `roll`, `move`, `options` y `camera`.
  - Del 3D a Flutter: `ready`, `error`, `pieceTap`, `chooseMove` y
    `animDone`.
  - Flutter espera `animDone` como máximo 6 s, así que la partida nunca
    se queda colgada.
- **Respaldo:** si no hay WebGL, falla la carga o el tablero no responde
  en 12 s, la app pasa sola al tablero 2D (`lib/widgets/board_widget.dart`).
  En el menú de la partida también se puede cambiar entre 2D y 3D.

## Módulo 3D (`board3d/`)

- Código fuente en `board3d/src/` (three.js r170):
  - `geometry.js`: cuadrícula v1 de 15x15, 56 casillas y escaleras de 7.
  - `board.js`: tablero de madera con relieve.
  - `pieces.js`: piezas torneadas. Rojo es Peón, Azul es Torre, Verde es
    Alfil y Amarillo es Caballo.
  - `dice.js`: dados con física simple.
  - `main.js`: escena, cámara, toques y puente con Flutter.
  - `sound.js`: sonidos.
  - `demo.js`: partida de demostración.
- El paquete ya compilado (`assets/board3d/board3d.js`) está en el
  repositorio. Para recompilarlo:

```sh
cd board3d && npm install && npm run build
```

- **Ver el tablero solo, en el navegador:**
  `cd assets/board3d && python3 -m http.server 8099` y abrir
  http://localhost:8099. Sin la app se activa la partida de
  demostración, que usa reglas simplificadas solo para mostrar el
  tablero.

## Reglamento de Lecumberri

La guía completa está integrada en la aplicación en **Reglamento ilustrado · 100 situaciones** y se sirve desde `assets/guide/lecumberri.html` sin requerir conexión a internet.

Principios documentados:
- Orden obligatorio: **SACAR → PEGAR → MOVER**.
- Capturar con un solo dado no genera +10.
- El +10 solo se obtiene cuando la captura consume la suma total de ambos dados en una sola jugada.
- Doble seis: sacar dos fichas a cero formando torre, o sacar una ficha directamente al seis.
- Las torres son de exactamente dos fichas propias, no se capturan ni se brincan.
- No pueden convivir fichas rivales en una misma casilla.
- La ruta superior es de seguridad; la inferior es el recorrido normal.

Los diagramas del manual son explicativos. La geometría exacta, conexiones y casillas deben validarse contra el tablero canónico. El manual documenta la modalidad, pero no certifica por sí mismo que todas las reglas ya estén implementadas en el motor.
 
## Tests

`flutter test` corre 21 tests:

- 11 del motor de reglas.
- 9 del protocolo entre Flutter y el tablero 3D.
- 1 de pantallas.

## APK

GitHub Actions (`.github/workflows/android-apk.yml`) compila el APK con
cada push a `main` o a `feat/muse-3d-prototype`, o cuando se lanza a
mano. En cada ejecución se puede descargar el archivo **poleana-apk**
desde la pestaña *Actions*.

Para compilarlo en una máquina x86_64 con el SDK de Android:

```sh
flutter pub get && flutter test && flutter build apk --release
# build/app/outputs/flutter-apk/app-release.apk
```

Este entorno de desarrollo es ARM64 y las herramientas de Android
(aapt2) no funcionan en Linux ARM. Por eso el APK se genera en GitHub
Actions.

# Poleana — versión propia desde cero (Flutter)

Juego tradicional mexicano. 4 fichas por jugador, 2 dados, 2 a 4
jugadores. Sin código, imágenes ni marcas de otras apps.

## Reglas de la casa v1

Ver la pantalla **"Cómo se juega"** dentro de la app
(`lib/game/rules_text.dart`). Resumen:

- Circuito de 56 casillas. Inicios: Rojo 0, Azul 14, Verde 28,
  Amarillo 42. Escalera de meta de 7 casillas, salida libre solo
  con número exacto (progreso 58).
- Salir de la cárcel: suma 6 → casilla 0; 6 y 3 → casilla 3;
  doble 6 → 1 ficha a la 6 o 2 fichas en torre a la 0.
- Dobles: turno extra. Mover: una ficha la suma o dos fichas
  un dado cada una.
- Comer exacto en casilla no segura: la ficha rival vuelve a la
  cárcel y el atacante gana +10 con una sola ficha.
- Seguras: casilla 0 y 3 de cada jugador y estrellas 7, 21, 35, 49.
- Torre (2 fichas propias en la misma casilla): no se come y
  ningún rival puede pasar por ella.
- Gana quien saca primero sus 4 fichas.
- Simplificaciones v1: sin policías en partidas de 2-3 jugadores
  y sin puente.

## Estructura

- `lib/game/poleana_engine.dart` — lógica pura (sin Flutter):
  `PoleanaGame`, `Player`, `Piece`, `Move`.
- `lib/game/cpu_ai.dart` — IA de la CPU (comer > salir >
  avanzar, prefiere seguras y torres).
- `lib/screens/` — inicio, partida y reglas.
- `lib/widgets/` — tablero (circuito 15x15, cárceles, escaleras)
  y dados.
- `test/poleana_engine_test.dart` — 11 tests del motor.

## Toolchain (ya instalado en esta VM)

- Flutter 3.35.7 / Dart 3.9.2 en `~/tools/flutter`
- JDK Temurin 17 en `~/tools/jdk-17.0.21.1+2`
- Android SDK en `~/Android/sdk` (cmdline-tools, platform-tools,
  platforms android-34 y android-35, build-tools 35.0.0)
- Gradle 8.12 en `~/tools/gradle-8.12` y zip en
  `~/tools/gradle-8.12-all.zip` (el wrapper apunta a ese archivo
  local con `distributionUrl=file:///...`).

## Cómo compilar el APK

```sh
export PATH=$HOME/tools/flutter/bin:$HOME/tools/jdk-17.0.21.1+2/bin:$PATH
export JAVA_HOME=$HOME/tools/jdk-17.0.21.1+2
export ANDROID_HOME=$HOME/Android/sdk
export GRADLE_USER_HOME=$HOME/.gradle   # importante: /root es efímero
cd ~/workspace/poleana-app
flutter pub get
flutter analyze   # limpio
flutter test      # 11/11
flutter build apk --release
# APK en: build/app/outputs/flutter-apk/app-release.apk
```

## ⚠️ Bloqueo conocido (2026-11-22): el APK no se pudo generar en esta VM

`flutter build apk` falla siempre en la fase de Gradle:

```
FAILURE: Build failed with an exception.
* What went wrong: Could not receive a message from the daemon.
Caused by: java.lang.IllegalArgumentException: Unexpected type tag 109 found.
```

Causa raíz verificada: **el runtime bloquea las conexiones TCP
directas de los procesos Java** (permiso `other_tcp` en Deny).
Una prueba de socket Java→localhost recibe literalmente:

> "muse: Other TCP connections is turned off for this assistant.
> To allow it, ask the user to open Muse settings -> Permissions
> -> Direct network protocols and switch other_tcp from Deny to Ask."

El byte 109 es la 'm' de "muse: ...". Esto rompe:
1. la comunicación cliente↔daemon de Gradle (socket localhost),
   incluso con `--no-daemon` (Gradle 8.12 siempre usa un daemon);
2. las descargas HTTPS de Java (sdkmanager, Maven) por el proxy.

`curl`, Python y Dart (`flutter pub get`, `flutter analyze`,
`flutter test`) sí tienen red y funcionan. Por eso el código
y los tests están completos y verificados, pero el APK no.

**Para desbloquearlo:** el usuario debe abrir Muse →
Settings → Permissions → Direct network protocols y cambiar
`other_tcp` de Deny a Ask (o Allow). Después, repetir el
`flutter build apk --release` de arriba tal cual; no hace
falta reinstalar nada.

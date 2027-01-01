# PRD — Poleana 3D

> **Actualización 2026-12-31:** el reglamento vigente es el canónico compartido
> (perímetro 60 X,1..14; Azul izquierda/Rojo abajo/Amarillo derecha/Verde arriba;
> meta = zigzag 1–7 sin extra; casa = zona segura desplazada con Ruta Recta/Segura
> en cada 14 ajena; patio de 76; cárcel = toda la interfaz; 61/70 movimientos).
> Lo de abajo es historial del frente y ya no manda donde contradiga eso.
> Decisiones de Daniel (2026-12-31): el bono +10 puede encadenar otra captura
> y dar otro +10 si las condiciones lo permiten; las torres no entran a la
> casa/zona segura (solo reos solos, uno por casilla); Policías Corruptos
> desactivados por defecto salvo activación expresa (sin modo en esta app).


## Problema original
Planificar e integrar, a partir de https://juegopoleana.com/ como referencia de calidad, una app de Poleana con interfaz profesional, distintas fichas de jugadores, torneos, ranking, juego local, salas, diseños de tablero e implementación 3D. Plan aprobado: el tablero 3D del prototipo Muse se integra en la app Flutter existente, y el motor de reglas v1 de Flutter es el que manda.

## Arquitectura
- App Flutter (`lib/`) con motor v1 y CPU propia.
- Módulo web 3D (`board3d/src`, three.js) empaquetado en `assets/board3d/` y cargado con un WebView (`webview_flutter`).
- Protocolo JSON Flutter↔3D (`lib/board3d/board_protocol.dart`). Si no hay WebGL o falla la carga, la app usa el tablero 2D.
- El APK se compila con GitHub Actions (`.github/workflows/android-apk.yml`).

## Usuarios
- Jugadores Android contra la CPU o en modo local con 2 a 4 jugadores.
- Fase 2: grupos de amigos que juegan online.

## Implementado (2026-12-01) — Fase 1 MVP
- Tablero 3D de madera con relieve y la geometría v1: 56 casillas, salidas, casillas 3, estrellas, cárceles, escaleras de 7, bandejas de meta y marco de nogal.
- Fichas de ajedrez 3D: Rojo Peón, Azul Torre, Verde Alfil y Amarillo Caballo. Las torres de 2 fichas se ven apiladas.
- Dados 3D con física simple que caen mostrando el valor que decidió el motor.
- Cámara: se gira con un dedo y se acerca con dos. Botones "Mi lado" y "Vista desde arriba". En modo local sigue el turno (se puede desactivar).
- Fichas que se pueden mover iluminadas, marcadores de destino que se pueden tocar, animación casilla por casilla, ficha comida que vuelve a la cárcel con destello, sonidos y celebración al ganar.
- App Flutter con tema madera (inicio, partida y reglas). Panel de dados con fichas de "por jugar" y bono, botones de opciones ("Mover N · dado", "Suma N", "Bonus +10", "Salir a la casilla 3", "Torre a la 0"), historial, sonido, cambio 2D/3D y pantalla de victoria.
- Corregido un error de la versión anterior: si el jugador humano no tenía jugada, el turno no pasaba.
- 21 tests: 11 del motor, 9 del protocolo y 1 de pantallas. Análisis sin avisos.
- Partida de demostración del módulo 3D en el navegador.

## No incluido / decisiones
- El usuario canceló la integración de IA (ChatGPT).
- Las reglas del prototipo (60 casillas, policías, etc.) no se usan.

## Backlog
- P0: Descargar e instalar el APK de GitHub Actions y probarlo en un teléfono real (rendimiento del WebGL).
- P1 (Fase 2): Firebase con inicio de sesión con Google, perfiles y salas privadas con código en tiempo real. Necesita `google-services.json` para `com.daniel.poleana`.
- P2 (Fase 3): Ranking, historial de partidas y torneos por eliminación. Más tableros (mármol, fieltro de cantina), juegos de fichas para elegir y reglas opcionales (policías, puente).

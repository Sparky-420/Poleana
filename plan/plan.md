# Poleana 3D — tablero 3D del prototipo Muse dentro de la app Flutter

> **Actualización 2026-12-31:** el reglamento vigente es el canónico compartido
> (perímetro 60 X,1..14; Azul izquierda/Rojo abajo/Amarillo derecha/Verde arriba;
> meta = zigzag 1–7 sin extra; casa = zona segura desplazada con Ruta Recta/Segura
> en cada 14 ajena; patio de 76; cárcel = toda la interfaz; 61/70 movimientos).
> Lo de abajo es historial del frente y ya no manda donde contradiga eso.
> Decisiones de Daniel (2026-12-31): el bono +10 puede encadenar otra captura
> y dar otro +10 si las condiciones lo permiten; las torres no entran a la
> casa/zona segura (solo reos solos, uno por casilla); Policías Corruptos
> desactivados por defecto salvo activación expresa (sin modo en esta app).


La app Flutter actual sigue siendo la app principal. Su motor de reglas v1 y su CPU deciden cada jugada, y el tablero pasa a ser una escena 3D real (cámara giratoria, fichas y dados en volumen) hecha a partir del prototipo `muse-poleana-3d.html`.
El tablero 3D funciona como un módulo web independiente: se puede abrir solo en el navegador y también va dentro de la app mediante un WebView conectado a Flutter. El resultado final es un APK de Android instalable.

## Qué hay hoy (revisión del repositorio)

**App Flutter (rama `feat/muse-3d-prototype`)**
- Motor puro `poleana_engine.dart` con las reglas de la casa v1: circuito de 56 casillas, escalera de 7, salidas 6 / 6+3 / doble 6 (a la 6 o torre a la 0), +10 al comer, torres, seguras 0 y 3 de cada jugador y estrellas. Tiene 11 tests.
- CPU (`cpu_ai.dart`), pantalla de inicio (CPU o local, 2 a 4 jugadores, elección de color), partida con tablero 2D en cuadrícula de 15×15 y pantalla "Cómo se juega".
- **En esta rama no hay Firebase, ni inicio de sesión, ni salas online.** El proyecto solo depende de Flutter. Si están en otra rama, hay que indicarla; si no, se crean desde cero en la fase 2.
- El README dice que el APK no se pudo compilar en la máquina anterior por un bloqueo de red de Java/Gradle. El código y los tests sí funcionan.

**Prototipo Muse (`/app/prototypes/muse-poleana-3d.html`, 1.352 líneas, un solo archivo sin librerías externas)**
- *Lo que sirve:* el estilo visual (madera oscura, paleta ámbar y dorado, grano, viñeta), el concepto de fichas como piezas de ajedrez talladas, la pantalla de configuración, la barra de turno con marcador, el panel de dados con "por jugar" y bono, los botones de opciones de jugada, el resaltado de fichas que se pueden mover, el marcador de destino, el historial de jugadas, los sonidos, la animación casilla por casilla y la pantalla de victoria.
- *Lo que no es 3D:* el tablero es un dibujo plano (SVG) y las fichas son círculos con sombras que imitan relieve. No hay escena 3D, ni cámara, ni giro, ni dados 3D (los dados son cuadrados con puntos que tiemblan).
- *Lo que choca con las reglas v1:* el prototipo trae su **propio motor de reglas distinto**: circuito de 60 casillas, escalera en zigzag más fila segura (14 casillas protegidas), única casilla segura la salida propia, 6+6 saca una ficha por dado (sin "salida a la 6" ni "torre a la 0"), comer y salir obligatorios, dobles con tirada extra solo si se juega la tirada completa y policías opcionales. Además cada jugador es un tipo de pieza (Peones, Torres, Alfiles, Caballos) con 2 fichas blancas y 2 negras, en lugar de los colores Rojo, Azul, Verde y Amarillo.

**Conclusión:** se aprovecha el diseño, la interfaz y la lógica de presentación del prototipo. Su motor de reglas y su CPU **se desactivan** (no se mezclan reglas) y el tablero se rehace en 3D real con la geometría de v1. Todas las jugadas salen del motor Flutter.

## Para quién
- Jugadores de Poleana con Android que quieren jugar contra la CPU o con amigos en el mismo teléfono, con un tablero que se ve como uno de madera de verdad.
- Más adelante (fase 2), grupos de amigos que juegan online en salas privadas.

## Funciones principales y experiencia
- **Tablero 3D real:** tablero de madera con relieve y circuito de 56 casillas, casillas de salida, casillas seguras y estrellas marcadas, 4 cárceles, 4 escaleras de meta de 7 casillas y la meta al centro. Todo con luz y sombras.
- **Cámara giratoria:** se gira con un dedo, se acerca con dos dedos y hay un botón para volver a la vista desde tu lado. En modo local, la cámara gira sola hacia el jugador que tiene el turno (se puede desactivar).
- **Fichas 3D:** piezas de ajedrez torneadas (peón, torre, alfil, caballo) con la base y los detalles del color del jugador. Las torres de 2 fichas se ven apiladas.
- **Dados 3D:** se tiran con física sobre la bandeja del centro y caen mostrando el resultado que decidió el motor.
- **Jugar:** al tocar una ficha que se puede mover, se ilumina y aparecen sus destinos posibles. Las opciones se ven como botones ("Mover 5 · dado", "Suma 9", "Bonus +10", "Salir a la casilla 3", "Torre a la 0"). La ficha avanza casilla por casilla, salta al comer y la ficha comida vuelve a su cárcel.
- **Modos:** contra la CPU (la CPU actual de Flutter) y local en el mismo teléfono, de 2 a 4 jugadores, igual que hoy.
- **Interfaz con el estilo del prototipo:** pantalla de inicio, barra de turno, marcador "libres x/4", historial de jugadas, sonido sí/no, reglas v1 dentro de la app y pantalla de victoria. Toda la app Flutter usa el mismo tema de madera.
- **Por si el 3D falla:** si el teléfono no puede mostrar 3D, se usa automáticamente el tablero 2D actual de Flutter y la partida sigue igual.

## Flujo del usuario
1. Se abre la app, que muestra la pantalla de inicio con estilo madera.
2. Se elige el modo (CPU o local), el número de jugadores y el color o pieza propia, y se toca "Jugar".
3. El tablero 3D carga dentro de la app y la cámara se coloca del lado del jugador.
4. Se toca "Tirar los dados" y los dados 3D ruedan y caen.
5. Se toca una ficha iluminada, se elige el destino o la opción y la ficha se mueve. Si come, se juega el bono +10.
6. La CPU juega sola con animaciones. En modo local, la cámara gira hacia el siguiente jugador.
7. Cuando un jugador mete sus 4 fichas, sale la pantalla de victoria con "Jugar otra vez" o "Volver al inicio".

## Cómo se integra (en palabras simples)
- **Flutter manda.** El motor v1 tira los dados, calcula las jugadas legales, las aplica y decide los turnos. La CPU también vive en Flutter.
- **El tablero 3D solo muestra y escucha.** Flutter le envía el estado de la partida (posición de cada ficha, dados, jugadas posibles y turno). El tablero le devuelve lo que toca el jugador ("tiraron los dados", "eligió esta jugada") y avisa cuando termina cada animación, para que Flutter siga.
- **Funciona sin internet.** El tablero 3D y su librería van dentro del APK.
- **Se puede ver aparte.** El mismo módulo 3D se abre en el navegador con una partida de demostración, para revisarlo sin instalar el APK.

## Estilo UI/UX
- Mesa de madera oscura con luz cálida y acentos ámbar y dorado, sacada del prototipo. Tablero de madera clara con números negros grabados y fichas con brillo de laca.
- Movimientos suaves: fichas que saltan y se deslizan, dados que ruedan, un pulso en las fichas que se pueden mover y un destello al comer.
- Controles grandes para el pulgar en la parte de abajo (dados, opciones). El tablero ocupa casi toda la pantalla, en vertical.

## Fases
**Fase 1 — MVP (lo que se construye ahora)**
- Módulo web del tablero 3D: tablero de 56 casillas con la geometría v1, fichas de ajedrez 3D, dados 3D, cámara giratoria y acercamiento, animaciones, sonidos y el estilo del prototipo.
- Conexión con Flutter: pantalla de partida 3D dentro de la app usando el motor v1 y la CPU actuales, sin cambiar las reglas. El tablero 2D queda como respaldo.
- La app Flutter con el tema madera (inicio, partida y reglas).
- Los 11 tests del motor siguen pasando y se agregan pruebas de la conexión Flutter ↔ tablero.
- APK de Android para descargar. Además se deja una compilación automática en GitHub que genera el APK en cada cambio, por si esta máquina no puede compilarlo.

**Fase 2 — Online**
- Proyecto Firebase con inicio de sesión con Google, perfiles con nombre y foto, y salas privadas con código para jugar en tiempo real (2 a 4 jugadores, reconexión).
- Necesita que el usuario cree el proyecto en Firebase y entregue el archivo `google-services.json` con el identificador de paquete de la app.

**Fase 3 — Competencia y personalización**
- Ranking por victorias y puntos, historial de partidas, torneos por eliminación entre amigos.
- Más diseños de tablero (madera clara, mármol, fieltro de cantina), juegos de fichas para elegir y opciones de reglas extra (policías y puente) como interruptores opcionales.

## Supuestos
- Las reglas de la casa v1 del motor Flutter son las únicas que valen. Las reglas del prototipo (60 casillas, policías, zona segura de 14, comer obligatorio, etc.) no se usan, y el texto de reglas del prototipo se reemplaza por el texto v1.
- El tablero 3D sigue la geometría actual de v1 (cuadrícula de 15×15 con circuito de 56 y escalera de 7), no el tablero de 60 casillas del prototipo.
- Los jugadores siguen siendo Rojo, Azul, Verde y Amarillo. Cada color usa un tipo de pieza de ajedrez (Rojo-Peón, Azul-Torre, Verde-Alfil, Amarillo-Caballo) teñida de su color, en vez de 2 fichas blancas y 2 negras.
- El inicio de sesión con Google y las salas online pasan a la fase 2. Aunque se pidieron para la primera versión, no existen en este repositorio y en Flutter dependen de un proyecto Firebase del usuario. El inicio de sesión "administrado por Emergent" solo sirve para apps Expo, así que en Flutter se usa Google mediante Firebase.
- No se crea una app Expo ni una segunda app: todo queda dentro del proyecto Flutter actual, y el módulo web forma parte de él.
- El 3D se hace con una librería 3D web incluida dentro del APK, sin depender de internet.
- La CPU es la actual de Flutter. No se usa la CPU del prototipo.
- Si en este entorno no se puede instalar o ejecutar la compilación de Android, el APK se genera con la compilación automática de GitHub (usando "Save to GitHub") y se entrega el enlace de descarga.
- El identificador de paquete de Android y el nombre "Poleana" se mantienen como están.
- No se copia código, imágenes ni marcas de juegopoleana.com ni de otras apps. Solo se toma como referencia de nivel de acabado.

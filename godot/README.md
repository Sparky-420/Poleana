# Poleana — integración Godot 4

Proyecto Godot 4 independiente dentro del repositorio principal `Sparky-420/Poleana`. No reemplaza la aplicación Android/Kotlin ni los módulos Three.js existentes.

## Motor y fuente de reglas

El motor de esta integración se porta desde el repositorio **[Sparky-420/AI-Studio-](https://github.com/Sparky-420/AI-Studio-)**, rama `main`, commit fuente `5a5951363857b057aa53b2049b0bd7a6c44211ef`.

Archivos canónicos consultados:
- `src/game/rulesEngine.ts`
- `src/game/boardGeometry.ts`
- `src/game/turnSystem.ts`
- `src/game/types.ts`

La geometría y el motor Godot usan la misma convención estricta **(Y, X)**, una matriz lógica de 16×16 y perímetro de 60 posiciones en sentido antihorario.

## Reglas integradas

- Orden fijo Azul → Rojo → Amarillo → Verde, sin tirada preliminar.
- Salidas de prisión mediante tabla explícita: suma 6, combinación 6+3, doble 6 con un reo a casilla 6 o dos reos en torre a X.
- Prioridad obligatoria de jugadas: SACAR → PEGAR → MOVER.
- Dos dados: movimiento individual o suma de ambos; se consumen los dados usados.
- Torres de dos reos como máximo; movimiento conjunto y separación mediante movimiento individual.
- Capturas en casillas no seguras; una torre rival bloquea y no puede capturarse.
- Captura ordinaria concede +10 pasos, con prioridad inmediata antes de los dados restantes.
- Rutas seguras alternativas de siete casillas en las cuatro bifurcaciones 14→4; sin saltar casillas ocupadas.
- Casa propia: pasos 55–61; META en el paso 62.
- Dobles conceden repetición; tercer doble consecutivo devuelve a prisión el reo activo más adelantado.
- Modo opcional de policías corruptos: un policía por equipo, arresto con un solo dado desde su casilla 3, regreso a su casilla 3 y sin bonus +10.
- Heurística de CPU portada con dificultades novato, táctico y despiadado, usando el mismo generador de jugadas legales que los jugadores humanos.

## Escena y controles

1. Instala Godot 4.8.
2. Importa `godot/project.godot`.
3. Ejecuta la escena principal con F6/F5.
4. Pulsa **TIRAR LOS DADOS** y elige una jugada legal. La casilla de destino se muestra como `(Y,X)`.
5. El control **Policías corruptos** activa o desactiva ese modo durante la partida.

El HUD es horizontal para pantallas panorámicas y el tablero 3D se puede girar con arrastre y acercar/alejar con rueda.

## Validación y alcance

El workflow `Godot 4 validation` instala Godot **4.8.0**, importa y analiza el proyecto, inicia la escena en modo headless y ejecuta pruebas del motor. La ejecución del workflow es la comprobación automatizada; cambiar la versión del runner no equivale por sí solo a que las pruebas ya hayan pasado. La integración no incluye todavía multijugador en red ni un APK exportado y probado físicamente en Android.

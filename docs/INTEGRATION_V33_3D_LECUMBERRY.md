# Integración v3.3 + tablero 3D + manual real de Poleana

## Objetivo no negociable

La versión integrada debe conservar simultáneamente:

1. Motor de reglas v3.3.
2. Tablero 3D original de madera (Three.js/WebView), con fichas y dados 3D.
3. Cámara que sigue automáticamente al jugador cuyo turno está activo.
4. Manual de Lecumberri con 100 escenarios, usando capturas auténticas de la interfaz de Poleana, no tableros SVG genéricos ni una estética distinta.

El tablero 2D puede permanecer como respaldo para plataformas incompatibles o pruebas, pero no sustituye al tablero 3D en Android/iOS cuando WebView está disponible.

## Hallazgos verificados en el repositorio

### Base de integración
- Rama de partida: `fix/jail-priority-sequence`
- Commit de partida: `4b306d80e9d909ff13f05f73c7e280f9c8533656`
- Contiene el PR #4 con el arreglo de prioridad de cárcel, el tablero 3D y el manual HTML offline.
- Esta rama conserva `assets/board3d/`, `board3d/src/`, `lib/board3d/` y `assets/guide/lecumberri.html`.

### Diferencia de modelo que impide copiar el motor v3.3 sin adaptación

El motor v3.3 (`feat/v33-rules-rebuild`) utiliza:
- Perímetro: progreso 0..54.
- Recta final: 55..60.
- Meta: 61.
- Desvíos de inmunidad: valores 100+.
- Cárcel: -1.

El tablero 3D actual (`board3d/src/geometry.js`) fue construido para otro contrato:
- Perímetro: 0..54.
- Escalera: 55..61.
- Fila segura: 62..68.
- Meta: 69.
- Cárcel: -1.

Además, los offsets de salida y orientación por color no son iguales. Por eso NO se debe conectar el motor v3.3 directamente al tablero 3D pasando `progress` sin un adaptador explícito y probado. Hacerlo puede dibujar fichas en casillas incorrectas aunque el motor calcule una jugada legal.

### Cámara por turno

La pantalla 3D actual ya inicializa `_followTurn = true` y envía ese ajuste en `encodeSetup`. La integración debe comprobar que el JavaScript de cámara recibe los cambios de jugador y gira al lado correspondiente después de cada cambio de turno; no basta con rotar al inicio.

### Manual actual

`assets/guide/lecumberri.html` contiene 100 escenarios, pero sus escenas están dibujadas como SVG propios. Eso no cumple el requisito visual acordado. Deben sustituirse progresivamente por capturas reales del APK de Poleana, con anotaciones discretas encima de la propia captura:
- misma interfaz, tablero, madera, fichas, dados, tipografía y controles;
- secuencia antes / acción / resultado;
- resaltar ficha, dado y destino sin redibujar el tablero;
- no inventar una posición final ni una jugada: cada imagen debe corresponder al escenario y al resultado real del motor.

Las capturas compartidas en la conversación son referencias auténticas de la interfaz 3D, pero todavía no están incorporadas como assets versionados del repositorio.

## Secuencia de integración

1. Mantener esta rama basada en el commit 3D + manual + arreglo de cárcel ya probado.
2. Portar selectivamente las reglas v3.3 al motor conservando la API o creando una capa adaptadora estable.
3. Implementar y probar un adaptador de progreso/color entre motor v3.3 y geometría 3D. Cubrir cárcel, perímetro, casilla 0, desvíos, recta y meta para los cuatro colores.
4. Restaurar/validar la rotación automática al cambiar el turno: Azul, Amarillo, Rojo y Verde.
5. Conectar CPU, selección de fichas, destinos, dados restantes y animaciones al mismo estado legal que emite Flutter.
6. Rehacer las 100 escenas del manual con capturas reales. Si falta una captura de un escenario, marcarla pendiente; no sustituirla por una ilustración genérica.
7. Ejecutar pruebas de motor, protocolo, geometría/adaptador, Flutter analyze, tests y build Android. Probar en dispositivo la cámara y la correspondencia de posiciones.

## Criterios de aceptación

- [ ] El APK abre el tablero 3D de madera por defecto en dispositivo compatible.
- [ ] El tablero 2D solo se usa como fallback.
- [ ] La cámara rota automáticamente al jugador activo y no se queda en la vista inicial.
- [ ] Las 4 fichas de cada jugador aparecen en la posición que dicta el motor v3.3.
- [ ] Dados, destinos resaltados, capturas, cárcel, desvíos, rectas y meta coinciden con el motor.
- [ ] Una jugada enviada por el tablero solo se ejecuta si pertenece a la lista legal vigente.
- [ ] El manual sigue disponible offline y sus 100 escenarios coinciden con las reglas implementadas.
- [ ] Las escenas del manual usan capturas auténticas de la interfaz de Poleana; cero tableros SVG genéricos como sustituto.
- [ ] CI verde en el commit final y prueba visual en Android.

## Estado de esta fase

Este commit documenta el contrato de integración y los riesgos confirmados. No afirma que el motor v3.3 ya esté integrado ni que las 100 capturas reales estén terminadas. Esas tareas deben cerrarse con código, assets y pruebas verificables.

# Poleana — integración Godot 4

Proyecto Godot 4 independiente dentro del repositorio principal Sparky-420/Poleana. No reemplaza la aplicación Android/Kotlin ni los módulos Three.js existentes.

## Abrir y ejecutar
1. Instala Godot 4.x (recomendado 4.3 o posterior).
2. En Godot, selecciona Importar y abre godot/project.godot.
3. Ejecuta la escena principal con F6/F5.

## Integración incluida
- Escena 3D generada por código: tablero, circuito, escaleras, zonas seguras, cárceles, perímetro penitenciario y cámara orbital.
- 16 personajes 3D procedurales (cuatro por color) con uniforme, cabeza, gorra, brazos y piernas.
- HUD en español, dos dados, selección de jugadas legales, capturas, torres, salidas de prisión, bonus +10, dobles, triple doble y victoria.
- CPU equivalente a la heurística del archivo CpuAi.kt, disponible en el motor.
- Cámara giratoria con arrastre y zoom con rueda.

## Alcance y validación
Esta es la primera integración jugable de Godot 4. El motor de reglas se porta desde PoleanaEngine.kt y la CPU desde CpuAi.kt; la geometría se porta desde board3d/src/geometry.js. No incluye todavía red multijugador, autenticación ni exportación APK automatizada. Debe abrirse y probarse en el editor Godot antes de considerar validado el APK final.

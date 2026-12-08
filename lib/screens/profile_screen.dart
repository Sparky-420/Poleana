// Perfil del jugador (pág. 18 del sistema UI de Canva).
//
// Nombre editable en memoria (PlayerNameStore): sin persistencia,
// sin shared_preferences. Estadísticas: la app no lleva registro de
// partidas, así que se muestran como "—" y NO se inventan cifras
// (los 28 / 11 / 46 del PDF son solo el ejemplo de Canva).
import 'package:flutter/material.dart';

import '../widgets/poleana_theme.dart';
import '../widgets/poleana_ui.dart';
import '../game/poleana_engine.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _controller;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _controller =
        TextEditingController(text: PlayerNameStore.name.value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _saveName() {
    final name = _controller.text.trim();
    PlayerNameStore.name.value = name.isEmpty ? 'Jugador' : name;
    setState(() => _editing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nombre actualizado')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Center(
              child: ValueListenableBuilder<String>(
                valueListenable: PlayerNameStore.name,
                builder: (context, name, _) => PlayerAvatar(
                  name: name,
                  color: PlayerColor.blue,
                  size: 96,
                ),
              ),
            ),
            const SizedBox(height: 24),
            PoleanaPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nombre del jugador',
                    style: TextStyle(
                      color: PoleanaColors.muted,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (_editing)
                    TextField(
                      controller: _controller,
                      autofocus: true,
                      style: const TextStyle(
                        color: PoleanaColors.cream,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Tu nombre',
                      ),
                      onSubmitted: (_) => _saveName(),
                    )
                  else
                    ValueListenableBuilder<String>(
                      valueListenable: PlayerNameStore.name,
                      builder: (context, name, _) => Text(
                        name,
                        style: const TextStyle(
                          color: PoleanaColors.cream,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PoleanaButton(
              label: _editing ? 'Guardar nombre' : 'Editar nombre',
              variant: PoleanaButtonVariant.success,
              icon: Icons.edit,
              height: 64,
              onPressed: _editing ? _saveName : () => setState(() => _editing = true),
            ),
            const SizedBox(height: 24),
            const Text(
              'Estadísticas',
              style: TextStyle(
                color: PoleanaColors.cream,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const PoleanaPanel(
              child: Column(
                children: [
                  _StatRow(label: 'Partidas jugadas', value: '—'),
                  SizedBox(height: 12),
                  _StatRow(label: 'Victorias', value: '—'),
                  SizedBox(height: 12),
                  _StatRow(label: 'Movimientos especiales', value: '—'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'La app todavía no lleva registro de partidas, por eso '
              'las estadísticas aparecen vacías.',
              textAlign: TextAlign.center,
              style: TextStyle(color: PoleanaColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: PoleanaColors.creamAlt,
            fontSize: 16,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: PoleanaColors.cream,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

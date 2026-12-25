import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../state/app_controller.dart';

class ParentPanelScreen extends StatefulWidget {
  const ParentPanelScreen({super.key});

  @override
  State<ParentPanelScreen> createState() => _ParentPanelScreenState();
}

class _ParentPanelScreenState extends State<ParentPanelScreen> {
  final TextEditingController _gateController = TextEditingController();
  bool _unlocked = false;
  String? _gateError;

  static const int _factorA = 7;
  static const int _factorB = 6;
  static const int _expectedAnswer = _factorA * _factorB;

  @override
  void dispose() {
    _gateController.dispose();
    super.dispose();
  }

  void _checkGate() {
    final parsed = int.tryParse(_gateController.text.trim());
    if (parsed == _expectedAnswer) {
      setState(() {
        _unlocked = true;
        _gateError = null;
      });
    } else {
      setState(() {
        _gateError = 'Respuesta incorrecta. Inténtalo de nuevo.';
      });
    }
  }

  Future<void> _confirmReset(
    BuildContext context,
    AppController controller,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reiniciar progreso local'),
        content: const Text(
          'Se borrarán las estrellas, lecciones completadas y tarjetas de repaso en este dispositivo. ¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.coralFeedback,
              minimumSize: const Size(110, 42),
            ),
            child: const Text('Reiniciar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.resetAllProgress();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progreso reiniciado localmente.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final profile = controller.profile;

    if (!_unlocked) {
      return Scaffold(
        appBar: AppBar(title: const Text('Panel Familiar')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 56,
                color: AppTheme.primaryTeal,
              ),
              const SizedBox(height: 16),
              Text(
                'Acceso para madres y padres',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Resuelve esta multiplicación para abrir el resumen y los ajustes:',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              Text(
                '$_factorA × $_factorB = ?',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _gateController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Resultado',
                  errorText: _gateError,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onSubmitted: (_) => _checkGate(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _checkGate,
                child: const Text('Entrar'),
              ),
            ],
          ),
        ),
      );
    }

    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Panel Familiar')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resumen de ${profile.nickname}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _StatTile(
                        label: 'Lecciones',
                        value: '${controller.completedLessonsCount}',
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      _StatTile(
                        label: 'Vocabulario',
                        value: '${controller.srsCards.length}',
                        icon: Icons.menu_book_rounded,
                      ),
                      _StatTile(
                        label: 'Dominadas',
                        value: '${controller.masteredVocabCount}',
                        icon: Icons.auto_awesome_rounded,
                      ),
                      _StatTile(
                        label: 'Min (14d)',
                        value: '${controller.totalMinutesRecent}',
                        icon: Icons.timer_outlined,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Voz y Pronunciación (TTS nativo offline)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'en-GB',
                        label: Text('Inglés británico (en-GB)'),
                      ),
                      ButtonSegment(
                        value: 'en-US',
                        label: Text('Inglés americano (en-US)'),
                      ),
                    ],
                    selected: {profile.ttsLocale},
                    onSelectionChanged: (selection) {
                      controller.updateAudioPreferences(
                        ttsLocale: selection.first,
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Velocidad base: ${(profile.ttsRate * 2).toStringAsFixed(2)}x',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Slider(
                    value: profile.ttsRate.clamp(0.35, 0.60),
                    min: 0.35,
                    max: 0.60,
                    divisions: 5,
                    onChanged: (value) {
                      controller.updateAudioPreferences(ttsRate: value);
                    },
                  ),
                  OutlinedButton.icon(
                    onPressed: () => controller.ttsService.speak(
                      'Hello! Welcome to LinguaQuest.',
                    ),
                    icon: const Icon(Icons.volume_up_rounded),
                    label: const Text('Probar voz'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.verified_user_rounded,
                          color: AppTheme.primaryTeal),
                      SizedBox(width: 8),
                      Text(
                        'Privacidad infantil (RGPD-K / COPPA)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    '• Funcionamiento offline-first: progreso guardado solo en SQLite local.\n'
                    '• Sin cuentas obligatorias, sin anuncios, sin compras integradas ni rastreadores.\n'
                    '• El audio de pronunciación usa el motor del propio sistema operativo en modo local siempre que esté disponible.',
                    style: TextStyle(fontSize: 13.5, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => context.push('/placement'),
            icon: const Icon(Icons.quiz_outlined),
            label: const Text('Repetir prueba de nivel'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _confirmReset(context, controller),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.coralFeedback,
              side: const BorderSide(color: AppTheme.coralFeedback),
            ),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Reiniciar progreso local'),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primaryTeal, size: 22),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: AppTheme.deepNavy,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF5A6D7E)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

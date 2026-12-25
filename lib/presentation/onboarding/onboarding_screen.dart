import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../state/app_controller.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final TextEditingController _nameController =
      TextEditingController(text: 'Martí');
  String _selectedAvatar = 'compass';
  bool _saving = false;

  static const List<({String id, String label, IconData icon, Color color})>
      _avatars = [
    (
      id: 'compass',
      label: 'Explorador',
      icon: Icons.explore_rounded,
      color: Color(0xFF1F7A6E),
    ),
    (
      id: 'rocket',
      label: 'Astronauta',
      icon: Icons.rocket_launch_rounded,
      color: Color(0xFF2B6CB0),
    ),
    (
      id: 'owl',
      label: 'Sabio',
      icon: Icons.auto_stories_rounded,
      color: Color(0xFF8B5CF6),
    ),
    (
      id: 'bolt',
      label: 'Aventurero',
      icon: Icons.bolt_rounded,
      color: Color(0xFFE89A2C),
    ),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _start({required bool takePlacement}) async {
    if (_saving) return;
    setState(() => _saving = true);
    final controller = context.read<AppController>();
    await controller.createProfile(
      nickname: _nameController.text,
      avatarId: _selectedAvatar,
    );
    if (!mounted) return;
    if (takePlacement) {
      context.go('/placement');
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryTeal, Color(0xFF265D78)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.travel_explore_rounded,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'LinguaQuest Martí',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Aprende inglés paso a paso y 100% offline',
                                style: TextStyle(
                                  color: Color(0xFFDDF3EE),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Sin cuentas, sin anuncios y a tu ritmo. Sesiones cortas de 5 a 10 minutos con escucha, lectura, frases y pronunciación.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('¿Cómo te llamamos?', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                maxLength: 20,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Tu apodo (ej. Martí)',
                  prefixIcon: const Icon(Icons.badge_outlined),
                  counterText: '',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFD0DCE2)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Elige tu insignia', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.3,
                children: _avatars.map((avatar) {
                  final selected = _selectedAvatar == avatar.id;
                  return InkWell(
                    onTap: () => setState(() => _selectedAvatar = avatar.id),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? avatar.color.withValues(alpha: 0.12)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? avatar.color
                              : const Color(0xFFDCE4EA),
                          width: selected ? 2.2 : 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: avatar.color,
                            radius: 18,
                            child: Icon(
                              avatar.icon,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              avatar.label,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? avatar.color
                                    : AppTheme.deepNavy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _saving ? null : () => _start(takePlacement: true),
                icon: const Icon(Icons.quiz_rounded),
                label: const Text('Hacer prueba rápida de nivel (3 min)'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _saving ? null : () => _start(takePlacement: false),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Empezar desde el Nivel 1 (Pre-A1)'),
              ),
              const SizedBox(height: 16),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: AppTheme.primaryTeal,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Privacidad infantil: todo se guarda solo en este dispositivo.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF5A6D7E)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

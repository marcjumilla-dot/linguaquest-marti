import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/progress_models.dart';
import '../state/app_controller.dart';

class SrsReviewScreen extends StatefulWidget {
  const SrsReviewScreen({super.key});

  @override
  State<SrsReviewScreen> createState() => _SrsReviewScreenState();
}

class _SrsReviewScreenState extends State<SrsReviewScreen> {
  List<SrsCard> _sessionCards = [];
  bool _initialized = false;
  int _index = 0;
  bool _revealed = false;
  int _remembered = 0;

  void _initSession(AppController controller) {
    if (_initialized) return;
    _initialized = true;
    final due = controller.dueSrsCards;
    if (due.isNotEmpty) {
      _sessionCards = List<SrsCard>.from(due);
    } else {
      // Allow optional voluntary practice of up to 8 learned cards even when caught up.
      _sessionCards = controller.srsCards.take(8).toList();
    }
  }

  Future<void> _answer(AppController controller, bool wasCorrect) async {
    final card = _sessionCards[_index];
    if (wasCorrect) _remembered++;
    await controller.submitSrsReview(card: card, wasCorrect: wasCorrect);
    if (!mounted) return;
    setState(() {
      _index++;
      _revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final curriculum = controller.curriculum;

    if (curriculum == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    _initSession(controller);

    if (_sessionCards.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Repaso Inteligente')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                size: 64,
                color: AppTheme.primaryTeal,
              ),
              const SizedBox(height: 16),
              Text(
                'Tu baúl aún está vacío',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Completa tu primera lección para añadir palabras aquí y repasarlas en los días clave.',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.pop(),
                child: const Text('Ir a las lecciones'),
              ),
            ],
          ),
        ),
      );
    }

    if (_index >= _sessionCards.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Repaso completado')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.verified_rounded,
                size: 68,
                color: AppTheme.emeraldSuccess,
              ),
              const SizedBox(height: 16),
              Text(
                '¡Buen repaso!',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Has recordado $_remembered de ${_sessionCards.length} tarjetas. Las demás volverán pronto para afianzarlas.',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: () => context.pop(),
                child: const Text('Volver al mapa'),
              ),
            ],
          ),
        ),
      );
    }

    final card = _sessionCards[_index];
    final vocab = curriculum.vocabById[card.vocabId];
    if (vocab == null) {
      return const Scaffold(
        body: Center(child: Text('Tarjeta no encontrada.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Repaso (${_index + 1}/${_sessionCards.length})'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (_index + 1) / _sessionCards.length,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFDCE6EA),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Chip(
                    label: Text('Caja Leitner ${card.box}/5'),
                    backgroundColor: Colors.white,
                  ),
                  Text(
                    'Racha: ${card.correctStreak}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryTeal,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        vocab.word,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.deepNavy,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        vocab.exampleEn,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF3E5266),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => controller.ttsService
                                .speak('${vocab.word}. ${vocab.exampleEn}'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(130, 44),
                            ),
                            icon: const Icon(Icons.volume_up_rounded),
                            label: const Text('Escuchar'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () => controller.ttsService.speak(
                              '${vocab.word}. ${vocab.exampleEn}',
                              slow: true,
                            ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(110, 44),
                            ),
                            icon: const Icon(Icons.slow_motion_video_rounded),
                            label: const Text('Lento'),
                          ),
                        ],
                      ),
                      if (_revealed) ...[
                        const Divider(height: 32),
                        Text(
                          vocab.translation,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryTeal,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          vocab.exampleEs,
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: Color(0xFF475A6E),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Spacer(),
              if (!_revealed)
                FilledButton(
                  onPressed: () => setState(() => _revealed = true),
                  child: const Text('Mostrar significado'),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _answer(controller, false),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Repasar pronto'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _answer(controller, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.emeraldSuccess,
                        ),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('¡La sabía!'),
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

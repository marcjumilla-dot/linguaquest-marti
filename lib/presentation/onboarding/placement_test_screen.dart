import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/curriculum_models.dart';
import '../../domain/services/placement_engine.dart';
import '../state/app_controller.dart';

class PlacementTestScreen extends StatefulWidget {
  const PlacementTestScreen({super.key});

  @override
  State<PlacementTestScreen> createState() => _PlacementTestScreenState();
}

class _PlacementTestScreenState extends State<PlacementTestScreen> {
  int _index = 0;
  int? _selectedOption;
  final Map<String, bool> _answers = {};
  PlacementResult? _result;

  Future<void> _submitCurrent(PlacementQuestion question) async {
    if (_selectedOption == null) return;
    final controller = context.read<AppController>();
    final eval = controller.evaluationEngine
        .evaluateChoice(question.exercise, _selectedOption!);
    _answers[question.id] = eval.isCorrect;

    final test = controller.curriculum!.placementTest;
    if (_index + 1 < test.questions.length) {
      setState(() {
        _index++;
        _selectedOption = null;
      });
    } else {
      final result = controller.placementEngine.evaluate(
        test: test,
        orderedLevels: controller.curriculum!.levels,
        answersByQuestionId: _answers,
      );
      await controller.applyPlacementResult(result);
      if (!mounted) return;
      setState(() {
        _result = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final test = controller.curriculum?.placementTest;

    if (test == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_result != null) {
      final recommended =
          controller.curriculum!.levelById[_result!.recommendedLevelId]!;
      return Scaffold(
        appBar: AppBar(title: const Text('Tu punto de partida')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppTheme.primaryTeal.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      const CircleAvatar(
                        radius: 34,
                        backgroundColor: AppTheme.primaryTeal,
                        child: Icon(
                          Icons.flag_rounded,
                          size: 36,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${recommended.title} (${recommended.cefr})',
                        style: Theme.of(context).textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _result!.summaryEs,
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () => context.go('/home'),
                  icon: const Icon(Icons.explore_rounded),
                  label: const Text('Ir a mi mapa de aventura'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final question = test.questions[_index];
    final exercise = question.exercise;
    final progress = (_index + 1) / test.questions.length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Prueba de nivel (${_index + 1}/${test.questions.length})'),
        actions: [
          TextButton(
            onPressed: () => context.go('/home'),
            child: const Text('Saltar'),
          ),
        ],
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
                  value: progress,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFDCE6EA),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Nivel ${question.cefr}',
                      style: const TextStyle(
                        color: AppTheme.primaryTeal,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                exercise.promptEs,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              if (exercise.ttsText != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              controller.ttsService.speak(exercise.ttsText!),
                          icon: const Icon(Icons.volume_up_rounded),
                          label: const Text('Escuchar'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () => controller.ttsService.speak(
                          exercise.ttsText!,
                          slow: true,
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(110, 52),
                        ),
                        icon: const Icon(Icons.slow_motion_video_rounded),
                        label: const Text('Lento'),
                      ),
                    ],
                  ),
                ),
              if (exercise.readingText != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFDCE4EA)),
                  ),
                  child: Text(
                    exercise.readingText!,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              if (exercise.sentenceWithBlank != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF4F2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    exercise.sentenceWithBlank!,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.deepNavy,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              if (exercise.questionEn != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    exercise.questionEn!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.deepNavy,
                    ),
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  itemCount: exercise.options.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final selected = _selectedOption == i;
                    return InkWell(
                      onTap: () => setState(() => _selectedOption = i),
                      borderRadius: BorderRadius.circular(16),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppTheme.primaryTeal.withValues(alpha: 0.12)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? AppTheme.primaryTeal
                                : const Color(0xFFDCE4EA),
                            width: selected ? 2.2 : 1.2,
                          ),
                        ),
                        child: Text(
                          exercise.options[i],
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: AppTheme.deepNavy,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _selectedOption == null
                    ? null
                    : () => _submitCurrent(question),
                child: Text(
                  _index + 1 < test.questions.length
                      ? 'Siguiente'
                      : 'Ver mi nivel recomendado',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

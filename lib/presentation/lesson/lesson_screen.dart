import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/curriculum_models.dart';
import '../../domain/services/evaluation_engine.dart';
import '../state/app_controller.dart';

class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final DateTime _startedAt = DateTime.now();

  late List<Exercise> _queue;
  bool _initialized = false;
  int _currentIndex = 0;
  int _firstTryCorrect = 0;
  int _totalOriginal = 0;
  final Set<String> _missedExerciseIds = {};
  final Set<String> _missedVocabIds = {};

  // Per-exercise interactive state
  int? _selectedOption;
  final List<int> _selectedWordIndices = [];
  String? _selectedLeft;
  final Map<String, String> _matchedPairs = {};
  List<String> _shuffledRight = [];
  String _recognizedSpeech = '';
  bool _isListening = false;
  bool _sttUnavailable = false;
  EvaluationResult? _feedback;

  // Completion state
  bool _finished = false;
  int _finalScore = 0;
  int _finalStars = 0;

  void _initIfNeeded(Lesson lesson) {
    if (_initialized) return;
    _initialized = true;
    _queue = List<Exercise>.from(lesson.exercises);
    _totalOriginal = lesson.exercises.length;
    _prepareExerciseState(_queue.first);
  }

  void _prepareExerciseState(Exercise exercise) {
    _selectedOption = null;
    _selectedWordIndices.clear();
    _selectedLeft = null;
    _matchedPairs.clear();
    _recognizedSpeech = '';
    _isListening = false;
    _sttUnavailable = false;
    _feedback = null;

    if (exercise.type == ExerciseType.matchPairs) {
      _shuffledRight = exercise.pairs.map((p) => p.right).toList()
        ..shuffle(Random(exercise.id.hashCode));
    } else {
      _shuffledRight = [];
    }
  }

  bool _canCheck(Exercise exercise) {
    switch (exercise.type) {
      case ExerciseType.listenChoose:
      case ExerciseType.fillBlank:
      case ExerciseType.shortReading:
        return _selectedOption != null;
      case ExerciseType.sentenceBuilder:
        return _selectedWordIndices.isNotEmpty;
      case ExerciseType.matchPairs:
        return _matchedPairs.length == exercise.pairs.length;
      case ExerciseType.speakRepeat:
        return _recognizedSpeech.trim().isNotEmpty;
    }
  }

  void _checkAnswer(AppController controller, Exercise exercise) {
    final engine = controller.evaluationEngine;
    late final EvaluationResult result;

    switch (exercise.type) {
      case ExerciseType.listenChoose:
      case ExerciseType.fillBlank:
      case ExerciseType.shortReading:
        result = engine.evaluateChoice(exercise, _selectedOption!);
      case ExerciseType.sentenceBuilder:
        final words =
            _selectedWordIndices.map((i) => exercise.wordBank[i]).toList();
        result = engine.evaluateSentence(exercise, words);
      case ExerciseType.matchPairs:
        result = engine.evaluateMatchPairs(exercise, _matchedPairs);
      case ExerciseType.speakRepeat:
        result = engine.evaluateSpeaking(
          exercise,
          recognizedText: _recognizedSpeech,
        );
    }

    _applyEvaluation(exercise, result);
  }

  void _completeSpeakingOffline(AppController controller, Exercise exercise) {
    final result = controller.evaluationEngine.evaluateSpeaking(
      exercise,
      practicedOffline: true,
    );
    _applyEvaluation(exercise, result);
  }

  void _applyEvaluation(Exercise exercise, EvaluationResult result) {
    final alreadyMissed = _missedExerciseIds.contains(exercise.id);
    if (result.isCorrect) {
      if (!alreadyMissed) {
        _firstTryCorrect++;
      }
    } else {
      _missedExerciseIds.add(exercise.id);
      _missedVocabIds.addAll(exercise.vocabIds);
      // Queue once at the end so the child gets a gentle second chance.
      final alreadyQueuedLater =
          _queue.skip(_currentIndex + 1).any((e) => e.id == exercise.id);
      if (!alreadyQueuedLater) {
        _queue.add(exercise);
      }
    }
    setState(() {
      _feedback = result;
    });
  }

  Future<void> _nextStep(AppController controller, Lesson lesson) async {
    await controller.ttsService.stop();
    await controller.sttService.stopListening();

    if (_currentIndex + 1 < _queue.length) {
      setState(() {
        _currentIndex++;
        _prepareExerciseState(_queue[_currentIndex]);
      });
      return;
    }

    final score = _totalOriginal == 0
        ? 100
        : ((_firstTryCorrect / _totalOriginal) * 100).round().clamp(0, 100);
    final elapsed = DateTime.now().difference(_startedAt).inMinutes;
    final saved = await controller.completeLesson(
      lesson: lesson,
      scorePercent: score,
      missedVocabIds: _missedVocabIds,
      elapsedMinutes: elapsed < 1 ? 1 : elapsed,
    );
    if (!mounted) return;
    setState(() {
      _finished = true;
      _finalScore = score;
      _finalStars = saved.stars;
    });
  }

  Future<void> _toggleListening(AppController controller) async {
    if (_isListening) {
      await controller.sttService.stopListening();
      if (!mounted) return;
      setState(() => _isListening = false);
      return;
    }

    final locale = controller.profile?.ttsLocale ?? 'en-GB';
    final available = await controller.sttService.initialize();
    if (!mounted) return;
    if (!available) {
      setState(() {
        _sttUnavailable = true;
        _isListening = false;
      });
      return;
    }

    setState(() {
      _sttUnavailable = false;
      _isListening = true;
      _recognizedSpeech = '';
    });

    await controller.sttService.startListening(
      localeId: locale,
      onResult: (words, isFinal) {
        if (!mounted) return;
        setState(() {
          _recognizedSpeech = words;
          if (isFinal) _isListening = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final lesson = controller.curriculum?.lessonById[widget.lessonId];

    if (lesson == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lección')),
        body: const Center(child: Text('No se encontró la lección.')),
      );
    }

    _initIfNeeded(lesson);

    if (_finished) {
      return _buildCompletionView(context, lesson);
    }

    final exercise = _queue[_currentIndex];
    final progress = (_currentIndex + 1) / _queue.length;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () {
            controller.ttsService.stop();
            context.pop();
          },
        ),
        title: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            backgroundColor: const Color(0xFFDCE6EA),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_currentIndex + 1}/${_queue.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepNavy,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ExerciseTypeBadge(type: exercise.type),
                    const SizedBox(height: 10),
                    Text(
                      exercise.promptEs,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    _buildExerciseBody(context, controller, exercise),
                  ],
                ),
              ),
            ),
            if (_feedback != null) _buildFeedbackBanner(_feedback!),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: _feedback == null
                  ? FilledButton(
                      onPressed: _canCheck(exercise)
                          ? () => _checkAnswer(controller, exercise)
                          : null,
                      child: const Text('Comprobar'),
                    )
                  : FilledButton(
                      onPressed: () => _nextStep(controller, lesson),
                      style: FilledButton.styleFrom(
                        backgroundColor: _feedback!.isCorrect
                            ? AppTheme.emeraldSuccess
                            : AppTheme.primaryTeal,
                      ),
                      child: Text(
                        _currentIndex + 1 < _queue.length
                            ? 'Continuar'
                            : 'Terminar lección',
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExerciseBody(
    BuildContext context,
    AppController controller,
    Exercise exercise,
  ) {
    switch (exercise.type) {
      case ExerciseType.listenChoose:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AudioBar(
              onPlayNormal: () =>
                  controller.ttsService.speak(exercise.ttsText ?? ''),
              onPlaySlow: () => controller.ttsService
                  .speak(exercise.ttsText ?? '', slow: true),
            ),
            const SizedBox(height: 16),
            _buildChoiceList(exercise),
          ],
        );

      case ExerciseType.fillBlank:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF4F2),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Text(
                    exercise.sentenceWithBlank ?? '',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepNavy,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (exercise.translationEs != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      exercise.translationEs!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF475A6E),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            if (exercise.ttsText != null) ...[
              const SizedBox(height: 12),
              _AudioBar(
                onPlayNormal: () =>
                    controller.ttsService.speak(exercise.ttsText!),
                onPlaySlow: () => controller.ttsService
                    .speak(exercise.ttsText!, slow: true),
              ),
            ],
            const SizedBox(height: 16),
            _buildChoiceList(exercise),
          ],
        );

      case ExerciseType.shortReading:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFDCE4EA), width: 1.4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.readingText ?? '',
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.5,
                      color: AppTheme.deepNavy,
                    ),
                  ),
                  if (exercise.ttsText != null ||
                      exercise.readingText != null) ...[
                    const SizedBox(height: 12),
                    _AudioBar(
                      onPlayNormal: () => controller.ttsService.speak(
                        exercise.ttsText ?? exercise.readingText!,
                      ),
                      onPlaySlow: () => controller.ttsService.speak(
                        exercise.ttsText ?? exercise.readingText!,
                        slow: true,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (exercise.questionEn != null) ...[
              const SizedBox(height: 16),
              Text(
                exercise.questionEn!,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepNavy,
                ),
              ),
            ],
            const SizedBox(height: 12),
            _buildChoiceList(exercise),
          ],
        );

      case ExerciseType.sentenceBuilder:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (exercise.translationEs != null)
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4F2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '“${exercise.translationEs!}”',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.deepNavy,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            // Answer Tray
            Container(
              constraints: const BoxConstraints(minHeight: 74),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: _selectedWordIndices.isEmpty
                  ? const Center(
                      child: Text(
                        'Toca las palabras de abajo en orden',
                        style: TextStyle(color: Color(0xFF7B8C9B)),
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final wordIdx in _selectedWordIndices)
                          ActionChip(
                            label: Text(
                              exercise.wordBank[wordIdx],
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            backgroundColor: AppTheme.primaryTeal,
                            onPressed: _feedback != null
                                ? null
                                : () {
                                    setState(() {
                                      _selectedWordIndices.remove(wordIdx);
                                    });
                                  },
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),
            // Word Bank
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: List.generate(exercise.wordBank.length, (i) {
                final used = _selectedWordIndices.contains(i);
                return ActionChip(
                  label: Text(
                    exercise.wordBank[i],
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: used
                          ? const Color(0xFFB0BEC5)
                          : AppTheme.deepNavy,
                    ),
                  ),
                  backgroundColor:
                      used ? const Color(0xFFEEF2F4) : Colors.white,
                  side: BorderSide(
                    color: used
                        ? const Color(0xFFE0E6EA)
                        : const Color(0xFFC5D2DA),
                  ),
                  onPressed: (used || _feedback != null)
                      ? null
                      : () {
                          setState(() {
                            _selectedWordIndices.add(i);
                          });
                        },
                );
              }),
            ),
          ],
        );

      case ExerciseType.matchPairs:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Toca una palabra en inglés y después su pareja en español.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF5A6D7E)),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: exercise.pairs.map((pair) {
                      final isMatched = _matchedPairs.containsKey(pair.left);
                      final isSelected = _selectedLeft == pair.left;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: _feedback != null
                              ? null
                              : () {
                                  controller.ttsService.speak(pair.left);
                                  setState(() {
                                    _selectedLeft = pair.left;
                                  });
                                },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: isMatched
                                  ? AppTheme.emeraldSuccess
                                      .withValues(alpha: 0.14)
                                  : isSelected
                                      ? AppTheme.primaryTeal
                                          .withValues(alpha: 0.14)
                                      : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isMatched
                                    ? AppTheme.emeraldSuccess
                                    : isSelected
                                        ? AppTheme.primaryTeal
                                        : const Color(0xFFDCE4EA),
                                width: isSelected || isMatched ? 2 : 1.2,
                              ),
                            ),
                            child: Text(
                              pair.left,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                color: AppTheme.deepNavy,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: _shuffledRight.map((rightText) {
                      final matchedLeft = _matchedPairs.entries
                          .where((e) => e.value == rightText)
                          .map((e) => e.key)
                          .firstOrNull;
                      final isMatched = matchedLeft != null;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: (_feedback != null || _selectedLeft == null)
                              ? null
                              : () {
                                  setState(() {
                                    // Remove previous mapping to this rightText
                                    _matchedPairs.removeWhere(
                                      (_, value) => value == rightText,
                                    );
                                    _matchedPairs[_selectedLeft!] = rightText;
                                    _selectedLeft = null;
                                  });
                                },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: isMatched
                                  ? AppTheme.emeraldSuccess
                                      .withValues(alpha: 0.14)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isMatched
                                    ? AppTheme.emeraldSuccess
                                    : const Color(0xFFDCE4EA),
                                width: isMatched ? 2 : 1.2,
                              ),
                            ),
                            child: Text(
                              rightText,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14.5,
                                color: AppTheme.deepNavy,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ],
        );

      case ExerciseType.speakRepeat:
        final phrase = exercise.targetPhrase ?? exercise.ttsText ?? '';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFDCE4EA), width: 1.4),
              ),
              child: Column(
                children: [
                  Text(
                    phrase,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepNavy,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (exercise.translationEs != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      exercise.translationEs!,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF5A6D7E),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 14),
                  _AudioBar(
                    onPlayNormal: () => controller.ttsService.speak(phrase),
                    onPlaySlow: () =>
                        controller.ttsService.speak(phrase, slow: true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: _feedback != null
                  ? null
                  : () => _toggleListening(controller),
              icon: Icon(
                _isListening ? Icons.stop_circle_rounded : Icons.mic_rounded,
              ),
              label: Text(
                _isListening
                    ? 'Escuchando... toca para parar'
                    : 'Pulsa para pronunciar (en dispositivo)',
              ),
            ),
            if (_recognizedSpeech.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Has dicho: “$_recognizedSpeech”',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.deepNavy,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if (_sttUnavailable) ...[
              const SizedBox(height: 10),
              const Text(
                'El micrófono o reconocimiento offline no está disponible en este dispositivo. Puedes practicar escuchando y repitiendo en voz alta.',
                style: TextStyle(fontSize: 13, color: Color(0xFF5A6D7E)),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _feedback != null
                  ? null
                  : () => _completeSpeakingOffline(controller, exercise),
              icon: const Icon(Icons.hearing_rounded),
              label: const Text('Ya la he repetido en voz alta (modo offline)'),
            ),
          ],
        );
    }
  }

  Widget _buildChoiceList(Exercise exercise) {
    return Column(
      children: List.generate(exercise.options.length, (i) {
        final selected = _selectedOption == i;
        Color borderColor =
            selected ? AppTheme.primaryTeal : const Color(0xFFDCE4EA);
        Color bgColor = selected
            ? AppTheme.primaryTeal.withValues(alpha: 0.12)
            : Colors.white;

        if (_feedback != null) {
          if (i == exercise.correctIndex) {
            borderColor = AppTheme.emeraldSuccess;
            bgColor = AppTheme.emeraldSuccess.withValues(alpha: 0.14);
          } else if (selected && !_feedback!.isCorrect) {
            borderColor = AppTheme.coralFeedback;
            bgColor = AppTheme.coralFeedback.withValues(alpha: 0.12);
          }
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: _feedback != null
                ? null
                : () => setState(() => _selectedOption = i),
            borderRadius: BorderRadius.circular(16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: borderColor,
                  width: selected || _feedback != null ? 2 : 1.2,
                ),
              ),
              child: Text(
                exercise.options[i],
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.deepNavy,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildFeedbackBanner(EvaluationResult feedback) {
    final bg = feedback.isCorrect
        ? AppTheme.emeraldSuccess.withValues(alpha: 0.14)
        : AppTheme.warmAmber.withValues(alpha: 0.18);
    final fg = feedback.isCorrect ? AppTheme.emeraldSuccess : AppTheme.deepNavy;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      color: bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                feedback.isCorrect
                    ? Icons.check_circle_rounded
                    : Icons.lightbulb_outline_rounded,
                color: fg,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  feedback.feedbackEs,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
          if (feedback.hintEs != null && feedback.hintEs!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Pista: ${feedback.hintEs!}',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppTheme.deepNavy,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompletionView(BuildContext context, Lesson lesson) {
    return Scaffold(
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
                    color: AppTheme.primaryTeal.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (i) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            i < _finalStars
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 46,
                            color: i < _finalStars
                                ? AppTheme.warmAmber
                                : const Color(0xFFCBD5E1),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '¡Lección completada!',
                      style: Theme.of(context).textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${lesson.title} · $_finalScore% a la primera',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Hemos guardado ${lesson.vocabulary.length} palabras nuevas en tu Baúl de Repaso Inteligente (SRS).',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => context.go('/home'),
                icon: const Icon(Icons.map_rounded),
                label: const Text('Volver al mapa'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AudioBar extends StatelessWidget {
  const _AudioBar({
    required this.onPlayNormal,
    required this.onPlaySlow,
  });

  final VoidCallback onPlayNormal;
  final VoidCallback onPlaySlow;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: onPlayNormal,
            icon: const Icon(Icons.volume_up_rounded),
            label: const Text('Escuchar'),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton.icon(
          onPressed: onPlaySlow,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(116, 52),
          ),
          icon: const Icon(Icons.slow_motion_video_rounded),
          label: const Text('Lento'),
        ),
      ],
    );
  }
}

class _ExerciseTypeBadge extends StatelessWidget {
  const _ExerciseTypeBadge({required this.type});

  final ExerciseType type;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (type) {
      ExerciseType.listenChoose => ('Escucha activa', Icons.headphones_rounded),
      ExerciseType.matchPairs => ('Empareja', Icons.compare_arrows_rounded),
      ExerciseType.sentenceBuilder => ('Construye la frase', Icons.extension_rounded),
      ExerciseType.fillBlank => ('Gramática en contexto', Icons.edit_note_rounded),
      ExerciseType.shortReading => ('Lectura corta', Icons.menu_book_rounded),
      ExerciseType.speakRepeat => ('Pronunciación', Icons.mic_rounded),
    };

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppTheme.primaryTeal.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: AppTheme.primaryTeal),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.primaryTeal,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

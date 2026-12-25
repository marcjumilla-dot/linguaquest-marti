import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/curriculum_models.dart';
import '../state/app_controller.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  IconData _unitIcon(String iconKey) {
    switch (iconKey) {
      case 'family':
        return Icons.groups_rounded;
      case 'school':
        return Icons.backpack_rounded;
      case 'animals':
        return Icons.pets_rounded;
      case 'routine':
        return Icons.wb_sunny_rounded;
      case 'food':
        return Icons.restaurant_rounded;
      case 'city':
        return Icons.location_city_rounded;
      case 'travel':
        return Icons.luggage_rounded;
      case 'nature':
        return Icons.park_rounded;
      case 'tech':
        return Icons.rocket_launch_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final curriculum = controller.curriculum;
    final profile = controller.profile;

    if (controller.isLoading || curriculum == null || profile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final activeLevel = curriculum.levelById[profile.activeLevelId] ??
        curriculum.levels.first;
    final accent = AppTheme.parseHex(activeLevel.accentColorHex);
    final dueCount = controller.dueSrsCards.length;
    final missions = controller.dailyMissions;

    return Scaffold(
      appBar: AppBar(
        title: Text('¡Hola, ${profile.nickname}!'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Chip(
              avatar: const Icon(
                Icons.star_rounded,
                color: AppTheme.warmAmber,
                size: 18,
              ),
              label: Text(
                '${controller.totalStars}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFE2E8EC)),
            ),
          ),
          IconButton(
            tooltip: 'Panel familiar',
            onPressed: () => context.push('/parent'),
            icon: const Icon(Icons.shield_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Level Selector Tabs (Pre-A1, A1, A1+)
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: curriculum.levels.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final level = curriculum.levels[index];
                final isSelected = level.id == activeLevel.id;
                final unlocked = controller.isLevelUnlocked(level);
                final color = AppTheme.parseHex(level.accentColorHex);

                return ChoiceChip(
                  selected: isSelected,
                  showCheckmark: false,
                  onSelected: unlocked
                      ? (_) => controller.setActiveLevel(level.id)
                      : null,
                  avatar: Icon(
                    unlocked ? Icons.map_rounded : Icons.lock_outline_rounded,
                    size: 18,
                    color: isSelected
                        ? Colors.white
                        : (unlocked ? color : Colors.grey),
                  ),
                  label: Text('${level.cefr} · ${level.title}'),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? Colors.white
                        : (unlocked ? AppTheme.deepNavy : Colors.grey),
                  ),
                  selectedColor: color,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: isSelected ? color : const Color(0xFFDCE4EA),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // SRS Smart Review Card
          Card(
            child: InkWell(
              onTap: () => context.push('/review'),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.warmAmber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.auto_fix_high_rounded,
                        color: AppTheme.warmAmber,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Repaso Inteligente (Baúl SRS)',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: AppTheme.deepNavy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dueCount > 0
                                ? 'Tienes $dueCount palabras listas para reforzar'
                                : controller.srsCards.isEmpty
                                    ? 'Completa tu primera lección para llenar el baúl'
                                    : '¡Al día! Puedes repasar tus ${controller.srsCards.length} palabras cuando quieras',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Healthy Daily Missions
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.emoji_events_outlined,
                        color: AppTheme.primaryTeal,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Misiones de hoy (5–10 min)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final mission in missions) ...[
                    Row(
                      children: [
                        Icon(
                          mission.isCompleted
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 18,
                          color: mission.isCompleted
                              ? AppTheme.emeraldSuccess
                              : const Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            mission.title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${mission.current}/${mission.target}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF5A6D7E),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: mission.progress,
                        minHeight: 6,
                        backgroundColor: const Color(0xFFE9EFF2),
                        color: mission.isCompleted
                            ? AppTheme.emeraldSuccess
                            : AppTheme.primaryTeal,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Active Level Header
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NIVEL ${activeLevel.order} · ${activeLevel.cefr}',
                        style: const TextStyle(
                          color: Color(0xFFE0F2EF),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activeLevel.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeLevel.subtitle,
                        style: const TextStyle(
                          color: Color(0xFFECF8F6),
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    Text(
                      '${(controller.levelCompletionRatio(activeLevel) * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'completado',
                      style: TextStyle(color: Color(0xFFDDF3EE), fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Units and Lessons
          for (final unit in activeLevel.units) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: accent.withValues(alpha: 0.14),
                          child: Icon(_unitIcon(unit.icon), color: accent),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Unidad ${unit.order}: ${unit.title}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                unit.titleEs,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final lesson in unit.lessons)
                      _LessonTile(
                        lesson: lesson,
                        accent: accent,
                        stars: controller.lessonProgress[lesson.id]?.stars ?? 0,
                        bestScore:
                            controller.lessonProgress[lesson.id]?.bestScore,
                        onTap: () => context.push('/lesson/${lesson.id}'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.lesson,
    required this.accent,
    required this.stars,
    required this.bestScore,
    required this.onTap,
  });

  final Lesson lesson;
  final Color accent;
  final int stars;
  final int? bestScore;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final completed = stars > 0;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: completed
                ? accent.withValues(alpha: 0.08)
                : const Color(0xFFF8FAFB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: completed
                  ? accent.withValues(alpha: 0.35)
                  : const Color(0xFFE5ECEF),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: completed ? accent : const Color(0xFFDDE5EA),
                child: Icon(
                  completed ? Icons.check_rounded : Icons.play_arrow_rounded,
                  size: 18,
                  color: completed ? Colors.white : AppTheme.deepNavy,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: AppTheme.deepNavy,
                      ),
                    ),
                    Text(
                      '${lesson.titleEs} · ${lesson.estimatedMinutes} min',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF5A6D7E),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (i) {
                  return Icon(
                    i < stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 18,
                    color: i < stars
                        ? AppTheme.warmAmber
                        : const Color(0xFFBDC8D0),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

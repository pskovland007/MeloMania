import 'package:flutter/material.dart';
import '../../core/storage/mistakes_store.dart';
import '../../core/storage/stats_store.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../widgets/achievement_tile.dart';
import '../widgets/themed_background.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, this.onStartMistakes});

  final VoidCallback? onStartMistakes;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  @override
  void initState() {
    super.initState();
    StatsStore.instance.init();
    MistakesStore.instance.init();
  }

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Сбросить статистику?'),
        content: const Text('Рекорды и достижения будут обнулены. Продолжить?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await StatsStore.instance.resetAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Рекорды и достижения'),
        actions: [
          IconButton(
            tooltip: 'Сбросить статистику',
            onPressed: () => _confirmReset(context),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ThemedBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: ListenableBuilder(
                listenable: Listenable.merge([StatsStore.instance, MistakesStore.instance]),
                builder: (context, _) {
                  final s = StatsStore.instance;
                  final m = MistakesStore.instance;
                  final unlockedCount = s.achievements.where((a) => a.unlocked).length;

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 2.05,
                        children: [
                          _statTile(t, 'Матчей (Соло / Дуэль)',
                              '${s.totalGames} / ${s.totalDuelsPlayed}', Icons.sports_esports_rounded),
                          _statTile(t, 'Общая точность',
                              '${s.accuracyPercent.round()}% (${s.totalCorrect}/${s.totalAnswered})',
                              Icons.check_circle_rounded),
                          _statTile(t, 'Рекорд Классика', '${s.bestClassicScore}',
                              Icons.stars_rounded),
                          _statTile(t, 'Рекорд Блиц', '${s.bestBlitzScore}',
                              Icons.bolt_rounded),
                          _statTile(t, 'Рекорд Выживание', '${s.bestSurvivalCorrect} треков',
                              Icons.favorite_rounded),
                          _statTile(t, 'Лучший стрик', '${s.bestStreak}',
                              Icons.local_fire_department_rounded),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ThemedCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(Icons.psychology_rounded, color: t.warning, size: 26),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Копилка ошибок: ${m.count}',
                                    style: TextStyle(
                                      color: t.textPrimary,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    m.hasMistakes
                                        ? 'Угадай эти треки, чтобы убрать их из списка'
                                        : 'Пока пусто — отличная работа!',
                                    style: TextStyle(color: t.textSecondary, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            if (m.hasMistakes && widget.onStartMistakes != null)
                              FilledButton.tonal(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  widget.onStartMistakes!();
                                },
                                child: const Text('Повторить'),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Text(
                            'Достижения',
                            style: TextStyle(
                              color: t.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '$unlockedCount / ${s.achievements.length}',
                            style: TextStyle(
                              color: t.accentPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (final ach in s.achievements) ...[
                        AchievementTile(achievement: ach),
                        const SizedBox(height: 8),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _statTile(AppThemeTokens t, String label, String value, IconData icon) => ThemedCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            Icon(icon, color: t.accentPrimary, size: 21),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.textSecondary, fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/match_config.dart';
import '../../data/models/quiz_mode.dart';
import 'themed_background.dart';

class LobbyRulesCard extends StatelessWidget {
  const LobbyRulesCard({
    super.key,
    required this.format,
    required this.clipMode,
    required this.endCondition,
    required this.trackLimit,
    required this.timeLimitSeconds,
    required this.answerStyle,
    required this.onClipModeChanged,
    required this.onEndConditionChanged,
    required this.onTrackLimitChanged,
    required this.onTimeLimitChanged,
    required this.onAnswerStyleChanged,
  });

  final GameFormat format;
  final QuizMode clipMode;
  final MatchEndCondition endCondition;
  final int trackLimit;
  final int timeLimitSeconds;
  final AnswerStyle answerStyle;
  final ValueChanged<QuizMode> onClipModeChanged;
  final ValueChanged<MatchEndCondition> onEndConditionChanged;
  final ValueChanged<int> onTrackLimitChanged;
  final ValueChanged<int> onTimeLimitChanged;
  final ValueChanged<AnswerStyle> onAnswerStyleChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final showClipModes = format != GameFormat.blitz && format != GameFormat.survival;
    final showEndToggle = format != GameFormat.blitz && format != GameFormat.survival;
    final showTimePicker =
        format == GameFormat.blitz || endCondition == MatchEndCondition.byTime;
    final showAnswerStyle = format != GameFormat.guessYear;

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Правила матча',
              style: TextStyle(color: t.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
          if (showClipModes) ...[
            const SizedBox(height: 12),
            Text('Длина отрывка', style: TextStyle(color: t.textSecondary, fontSize: 12)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: QuizMode.values.map((m) {
                return ChoiceChip(
                  label: Text(m.title),
                  selected: clipMode == m,
                  onSelected: (_) => onClipModeChanged(m),
                );
              }).toList(),
            ),
          ],
          if (showEndToggle) ...[
            const SizedBox(height: 14),
            Text('Условие финала', style: TextStyle(color: t.textSecondary, fontSize: 12)),
            const SizedBox(height: 6),
            SegmentedButton<MatchEndCondition>(
              segments: MatchEndCondition.values
                  .map((e) => ButtonSegment(value: e, label: Text(e.title)))
                  .toList(),
              selected: {endCondition},
              onSelectionChanged: (s) => onEndConditionChanged(s.first),
            ),
          ],
          if (showTimePicker) ...[
            const SizedBox(height: 12),
            Text('Таймер раунда', style: TextStyle(color: t.textSecondary, fontSize: 12)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [60, 120, 180, 300].map((sec) {
                return ChoiceChip(
                  label: Text('${sec ~/ 60} мин'),
                  selected: timeLimitSeconds == sec,
                  onSelected: (_) => onTimeLimitChanged(sec),
                );
              }).toList(),
            ),
          ] else if (format != GameFormat.survival) ...[
            const SizedBox(height: 12),
            Text('Количество треков', style: TextStyle(color: t.textSecondary, fontSize: 12)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [5, 10, 15, 20, 30, 0].map((cnt) {
                return ChoiceChip(
                  label: Text(cnt == 0 ? '∞' : '$cnt'),
                  selected: trackLimit == cnt,
                  onSelected: (_) => onTrackLimitChanged(cnt),
                );
              }).toList(),
            ),
          ],
          if (showAnswerStyle) ...[
            const SizedBox(height: 14),
            Text('Способ ответа', style: TextStyle(color: t.textSecondary, fontSize: 12)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AnswerStyle.values.map((style) {
                return ChoiceChip(
                  label: Text(style.title),
                  selected: answerStyle == style,
                  onSelected: (_) => onAnswerStyleChanged(style),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

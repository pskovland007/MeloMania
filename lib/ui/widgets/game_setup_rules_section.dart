import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/match_config.dart';
import '../../data/models/quiz_mode.dart';

class GameSetupRulesSection extends StatelessWidget {
  const GameSetupRulesSection({
    super.key,
    required this.isParty,
    required this.isMistakes,
    required this.soloFormat,
    required this.partyMode,
    required this.partyBlitz,
    required this.clipMode,
    required this.endCondition,
    required this.trackLimit,
    required this.timeLimitSeconds,
    required this.answerStyle,
    required this.showAdvanced,
    required this.p1Controller,
    required this.p2Controller,
    required this.onClipModeChanged,
    required this.onPartyBlitzChanged,
    required this.onEndConditionChanged,
    required this.onTrackLimitChanged,
    required this.onTimeLimitChanged,
    required this.onAnswerStyleChanged,
    required this.onToggleAdvanced,
  });

  final bool isParty;
  final bool isMistakes;
  final GameFormat soloFormat;
  final DuelInputMode partyMode;
  final bool partyBlitz;
  final QuizMode clipMode;
  final MatchEndCondition endCondition;
  final int trackLimit;
  final int timeLimitSeconds;
  final AnswerStyle answerStyle;
  final bool showAdvanced;
  final TextEditingController p1Controller;
  final TextEditingController p2Controller;
  final ValueChanged<QuizMode> onClipModeChanged;
  final ValueChanged<bool> onPartyBlitzChanged;
  final ValueChanged<MatchEndCondition> onEndConditionChanged;
  final ValueChanged<int> onTrackLimitChanged;
  final ValueChanged<int> onTimeLimitChanged;
  final ValueChanged<AnswerStyle> onAnswerStyleChanged;
  final VoidCallback onToggleAdvanced;

  bool get _isSurvival => !isParty && !isMistakes && soloFormat == GameFormat.survival;
  bool get _isSoloBlitz => !isParty && !isMistakes && soloFormat == GameFormat.blitz;
  bool get _isGuessYear => !isParty && !isMistakes && soloFormat == GameFormat.guessYear;
  bool get _isArena => isParty && partyMode == DuelInputMode.wifiArena;

  String _advancedSummary() {
    final parts = <String>[];
    if (_isSurvival) {
      parts.add('3 жизни');
    } else if (_isSoloBlitz || (isParty && partyBlitz) || endCondition == MatchEndCondition.byTime) {
      parts.add('${timeLimitSeconds ~/ 60} мин');
    } else if (!isMistakes) {
      parts.add(trackLimit <= 0 ? '∞ треков' : '$trackLimit треков');
    }
    if (!_isGuessYear) {
      parts.add(answerStyle.title);
    }
    if (isParty && partyMode == DuelInputMode.singleDevice) {
      final n1 = p1Controller.text.trim().isEmpty ? 'Красная' : p1Controller.text.trim();
      final n2 = p2Controller.text.trim().isEmpty ? 'Синяя' : p2Controller.text.trim();
      parts.add('$n1 vs $n2');
    }
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final panelFill = Color.alphaBlend(
      Colors.white.withValues(alpha: 0.04),
      t.bgSecondary,
    );

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: panelFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: t.cardBorder, width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPrimaryQuickControls(t),
            if (!_isMistakesOnlyEmpty()) ...[
              const SizedBox(height: 8),
              InkWell(
                onTap: onToggleAdvanced,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                  child: Row(
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 15,
                        color: t.accentPrimary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Ещё правила',
                        style: TextStyle(
                          color: t.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _advancedSummary(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(color: t.textSecondary, fontSize: 11.5),
                        ),
                      ),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: showAdvanced ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: t.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (showAdvanced) ...[
                Divider(height: 16, color: t.cardBorder),
                _buildAdvancedControls(t),
              ],
            ],
          ],
        ),
      ),
    );
  }

  bool _isMistakesOnlyEmpty() => false;

  Widget _buildPrimaryQuickControls(AppThemeTokens t) {
    if (_isSurvival) {
      return Row(
        children: [
          Icon(Icons.favorite_rounded, color: t.danger, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '3 жизни • отрывок ускоряется: 5 сек → 3 сек → 1 сек',
              style: TextStyle(
                color: t.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    }

    if (_isSoloBlitz) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel(t, 'Таймер Блица'),
          const SizedBox(height: 6),
          _buildTimeChips(t),
        ],
      );
    }

    if (isParty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _sectionLabel(
                  t,
                  partyBlitz ? 'Таймер Блиц-матча' : 'Длительность матча',
                ),
              ),
              InkWell(
                onTap: () => onPartyBlitzChanged(!partyBlitz),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: partyBlitz
                        ? t.warning.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: partyBlitz ? t.warning : t.cardBorder,
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 13,
                        color: partyBlitz ? t.warning : t.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Блиц на время',
                        style: TextStyle(
                          color: partyBlitz ? t.warning : t.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          if (partyBlitz || endCondition == MatchEndCondition.byTime)
            _buildTimeChips(t)
          else
            _buildTrackChips(t, includeInfinite: false),
        ],
      );
    }

    // Solo Classic / GuessYear / Mistakes -> Clip length selector
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(t, 'Длина отрывка'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: QuizMode.values.map((m) {
            return _MiniChip(
              label: m.title,
              selected: clipMode == m,
              tokens: t,
              onTap: () => onClipModeChanged(m),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAdvancedControls(AppThemeTokens t) {
    final showEndCondition =
        !isMistakes && !_isSurvival && !_isSoloBlitz && !(isParty && partyBlitz);
    final showTimer =
        !isMistakes && !_isSurvival && (_isSoloBlitz || (isParty && partyBlitz) || endCondition == MatchEndCondition.byTime);
    final showTracks = !isMistakes && !_isSurvival && !showTimer && !isParty;
    final allowedStyles = _isArena
        ? const [AnswerStyle.fourOptions, AnswerStyle.artistOnly]
        : AnswerStyle.values;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isParty) ...[
          _sectionLabel(t, 'Точка старта трека'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: const [QuizMode.intro3s, QuizMode.chorus, QuizMode.flashChorus].map((m) {
              return _MiniChip(
                label: m == QuizMode.intro3s ? 'С начала' : m.title,
                selected: clipMode == m ||
                    (m == QuizMode.intro3s && !clipMode.isChorus && !clipMode.isFlash),
                tokens: t,
                onTap: () => onClipModeChanged(m),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
        ],
        if (showEndCondition) ...[
          _sectionLabel(t, 'Условие финала'),
          const SizedBox(height: 6),
          Row(
            children: MatchEndCondition.values.map((c) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: _MiniChip(
                  label: c.title,
                  selected: endCondition == c,
                  tokens: t,
                  onTap: () => onEndConditionChanged(c),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
        ],
        if (showTracks) ...[
          _sectionLabel(t, 'Количество треков'),
          const SizedBox(height: 6),
          _buildTrackChips(t, includeInfinite: true),
          const SizedBox(height: 10),
        ],
        if (showTimer && !isParty && !_isSoloBlitz) ...[
          _sectionLabel(t, 'Таймер раунда'),
          const SizedBox(height: 6),
          _buildTimeChips(t),
          const SizedBox(height: 10),
        ],
        if (!_isGuessYear) ...[
          _sectionLabel(t, 'Способ ответа'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: allowedStyles.map((st) {
              return _MiniChip(
                label: st.title,
                selected: answerStyle == st,
                tokens: t,
                onTap: () => onAnswerStyleChanged(st),
              );
            }).toList(),
          ),
        ],
        if (isParty && partyMode == DuelInputMode.singleDevice) ...[
          const SizedBox(height: 10),
          _sectionLabel(t, 'Имена игроков'),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: p1Controller,
                  style: TextStyle(color: t.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    labelText: 'Красная',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: p2Controller,
                  style: TextStyle(color: t.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    labelText: 'Синяя',
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildTrackChips(AppThemeTokens t, {required bool includeInfinite}) {
    final values = includeInfinite ? const [5, 10, 15, 20, 30, 0] : const [5, 10, 15, 20];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: values.map((cnt) {
        return _MiniChip(
          label: cnt == 0 ? '∞' : '$cnt',
          selected: trackLimit == cnt,
          tokens: t,
          onTap: () => onTrackLimitChanged(cnt),
        );
      }).toList(),
    );
  }

  Widget _buildTimeChips(AppThemeTokens t) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: const [60, 120, 180, 300].map((sec) {
        return _MiniChip(
          label: '${sec ~/ 60} мин',
          selected: timeLimitSeconds == sec,
          tokens: t,
          onTap: () => onTimeLimitChanged(sec),
        );
      }).toList(),
    );
  }

  Widget _sectionLabel(AppThemeTokens t, String text) => Text(
        text,
        style: TextStyle(
          color: t.textSecondary,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      );
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.label,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
        decoration: BoxDecoration(
          color: selected
              ? tokens.accentPrimary.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? tokens.accentPrimary : tokens.cardBorder,
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? tokens.accentPrimary : tokens.textPrimary.withValues(alpha: 0.85),
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

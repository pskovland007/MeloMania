import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import '../../data/models/duel_config.dart';
import '../../data/models/match_config.dart';
import '../../data/models/quiz_mode.dart';

enum GameAudience {
  solo,
  duel,
  teams;

  String get title => switch (this) {
        GameAudience.solo => 'Соло',
        GameAudience.duel => 'Вдвоём',
        GameAudience.teams => 'Командами',
      };

  static GameAudience fromName(String raw) => GameAudience.values.firstWhere(
        (e) => e.name == raw,
        orElse: () => GameAudience.solo,
      );
}

class WizardStep1Audience extends StatelessWidget {
  const WizardStep1Audience({
    super.key,
    required this.selected,
    required this.allowSolo,
    required this.onSelect,
  });

  final GameAudience selected;
  final bool allowSolo;
  final ValueChanged<GameAudience> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Column(
      key: const ValueKey('step_1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeading(t, 'Шаг 1 из 4', 'Кто сегодня играет?'),
        const SizedBox(height: 12),
        if (allowSolo) ...[
          _WizardChoiceCard(
            icon: Icons.person_rounded,
            title: 'Соло',
            subtitle: 'Одиночная игра на очки, рекорды и достижения',
            accent: const Color(0xFF38BDF8),
            selected: selected == GameAudience.solo,
            onTap: () => onSelect(GameAudience.solo),
          ),
          const SizedBox(height: 9),
        ],
        _WizardChoiceCard(
          icon: Icons.people_alt_rounded,
          title: 'Вдвоём (MeloDuel)',
          subtitle: 'Один экран (180° на телефоне / клавиши ПК) или 2 смартфона по Wi-Fi',
          accent: const Color(0xFFFF5E73),
          selected: selected == GameAudience.duel,
          onTap: () => onSelect(GameAudience.duel),
        ),
        const SizedBox(height: 9),
        _WizardChoiceCard(
          icon: Icons.groups_rounded,
          title: 'Командами (2–6 команд)',
          subtitle: 'Подключение смартфонов по QR-коду: Wi-Fi кнопки или Квиз-арена',
          accent: const Color(0xFF22C55E),
          selected: selected == GameAudience.teams,
          onTap: () => onSelect(GameAudience.teams),
        ),
      ],
    );
  }
}

class WizardStep2Mode extends StatelessWidget {
  const WizardStep2Mode({
    super.key,
    required this.audience,
    required this.soloFormat,
    required this.partyMode,
    required this.partyBlitz,
    required this.onSelectSolo,
    required this.onSelectParty,
  });

  final GameAudience audience;
  final GameFormat soloFormat;
  final DuelInputMode partyMode;
  final bool partyBlitz;
  final ValueChanged<GameFormat> onSelectSolo;
  final void Function(DuelInputMode mode, bool blitz) onSelectParty;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Column(
      key: ValueKey('step_2_${audience.name}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeading(t, 'Шаг 2 из 4', 'Выбери режим игры'),
        const SizedBox(height: 12),
        if (audience == GameAudience.solo) ...[
          _WizardChoiceCard(
            icon: Icons.music_note_rounded,
            title: 'Классика',
            subtitle: 'Короткие отрывки 1–8 сек с начала или с припева + дослушивание',
            accent: const Color(0xFF38BDF8),
            selected: soloFormat == GameFormat.classic,
            onTap: () => onSelectSolo(GameFormat.classic),
          ),
          const SizedBox(height: 8),
          _WizardChoiceCard(
            icon: Icons.bolt_rounded,
            title: 'Блиц на время',
            subtitle: 'Трек играет непрерывно — жми быстрее, пока тают очки!',
            accent: const Color(0xFFFFB800),
            selected: soloFormat == GameFormat.blitz,
            onTap: () => onSelectSolo(GameFormat.blitz),
          ),
          const SizedBox(height: 8),
          _WizardChoiceCard(
            icon: Icons.favorite_rounded,
            title: 'Выживание',
            subtitle: '3 жизни и постепенное ускорение: 5 сек → 3 сек → 1 сек',
            accent: const Color(0xFFFF5E73),
            selected: soloFormat == GameFormat.survival,
            onTap: () => onSelectSolo(GameFormat.survival),
          ),
          const SizedBox(height: 8),
          _WizardChoiceCard(
            icon: Icons.calendar_month_rounded,
            title: 'Угадай год',
            subtitle: 'Укажи год релиза песни на шкале 1960–2026',
            accent: const Color(0xFF22C55E),
            selected: soloFormat == GameFormat.guessYear,
            onTap: () => onSelectSolo(GameFormat.guessYear),
          ),
        ] else if (audience == GameAudience.duel) ...[
          _WizardChoiceCard(
            icon: Icons.smartphone_rounded,
            title: 'Дуэль на одном экране',
            subtitle: 'Перехват хода, фальстарт, переворот 180° на Android / клавиши ПК',
            accent: const Color(0xFFFF5E73),
            selected: partyMode == DuelInputMode.singleDevice && !partyBlitz,
            onTap: () => onSelectParty(DuelInputMode.singleDevice, false),
          ),
          const SizedBox(height: 8),
          _WizardChoiceCard(
            icon: Icons.bolt_rounded,
            title: 'Блиц-дуэль (1 экран)',
            subtitle: 'Ускоренный темп с общим таймером раунда на двоих',
            accent: const Color(0xFFFFB800),
            selected: partyMode == DuelInputMode.singleDevice && partyBlitz,
            onTap: () => onSelectParty(DuelInputMode.singleDevice, true),
          ),
          const SizedBox(height: 8),
          _WizardChoiceCard(
            icon: Icons.touch_app_rounded,
            title: 'Кнопки по Wi-Fi (QR)',
            subtitle: 'Два смартфона становятся беспроводными кнопками «ЗНАЮ!»',
            accent: const Color(0xFF38BDF8),
            selected: partyMode == DuelInputMode.wifiBuzzers,
            onTap: () => onSelectParty(DuelInputMode.wifiBuzzers, false),
          ),
          const SizedBox(height: 8),
          _WizardChoiceCard(
            icon: Icons.groups_rounded,
            title: 'Квиз-арена (Kahoot)',
            subtitle: 'Оба игрока одновременно отвечают на 4 варианта со своих телефонов',
            accent: const Color(0xFF22C55E),
            selected: partyMode == DuelInputMode.wifiArena,
            onTap: () => onSelectParty(DuelInputMode.wifiArena, false),
          ),
        ] else ...[
          _WizardChoiceCard(
            icon: Icons.touch_app_rounded,
            title: 'Кнопки по Wi-Fi (2–6 команд)',
            subtitle: 'Гонка реакций: кто первый нажал на смартфоне, тот отвечает',
            accent: const Color(0xFF38BDF8),
            selected: partyMode == DuelInputMode.wifiBuzzers && !partyBlitz,
            onTap: () => onSelectParty(DuelInputMode.wifiBuzzers, false),
          ),
          const SizedBox(height: 8),
          _WizardChoiceCard(
            icon: Icons.bolt_rounded,
            title: 'Блиц-кнопки на время',
            subtitle: 'Быстрые раунды с Wi-Fi кнопками до обнуления общего таймера',
            accent: const Color(0xFFFFB800),
            selected: partyMode == DuelInputMode.wifiBuzzers && partyBlitz,
            onTap: () => onSelectParty(DuelInputMode.wifiBuzzers, true),
          ),
          const SizedBox(height: 8),
          _WizardChoiceCard(
            icon: Icons.groups_rounded,
            title: 'Квиз-арена (Kahoot 2–6)',
            subtitle: 'Все команды одновременно выбирают ответ на скорость + живой лидерборд',
            accent: const Color(0xFF22C55E),
            selected: partyMode == DuelInputMode.wifiArena,
            onTap: () => onSelectParty(DuelInputMode.wifiArena, false),
          ),
        ],
      ],
    );
  }
}

class WizardStep3Duration extends StatelessWidget {
  const WizardStep3Duration({
    super.key,
    required this.audience,
    required this.isMistakes,
    required this.soloFormat,
    required this.partyBlitz,
    required this.clipMode,
    required this.startFromChorus,
    required this.endCondition,
    required this.trackLimit,
    required this.timeLimitSeconds,
    required this.onClipModeChanged,
    required this.onStartFromChorusChanged,
    required this.onEndConditionChanged,
    required this.onTrackLimitChanged,
    required this.onTimeLimitChanged,
  });

  final GameAudience audience;
  final bool isMistakes;
  final GameFormat soloFormat;
  final bool partyBlitz;
  final QuizMode clipMode;
  final bool startFromChorus;
  final MatchEndCondition endCondition;
  final int trackLimit;
  final int timeLimitSeconds;
  final ValueChanged<QuizMode> onClipModeChanged;
  final ValueChanged<bool> onStartFromChorusChanged;
  final ValueChanged<MatchEndCondition> onEndConditionChanged;
  final ValueChanged<int> onTrackLimitChanged;
  final ValueChanged<int> onTimeLimitChanged;

  bool get _isSolo => audience == GameAudience.solo;
  bool get _isSurvival => _isSolo && !isMistakes && soloFormat == GameFormat.survival;
  bool get _isForcedTimed =>
      (_isSolo && !isMistakes && soloFormat == GameFormat.blitz) ||
      (!_isSolo && partyBlitz);

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final showTimer = !isMistakes &&
        !_isSurvival &&
        (_isForcedTimed || endCondition == MatchEndCondition.byTime);

    return Column(
      key: const ValueKey('step_3'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeading(t, 'Шаг 3 из 4', 'Отрывок, длительность и треки'),
        const SizedBox(height: 12),

        // Явный выбор точки старта — доступен во ВСЕХ режимах!
        _label(t, 'Откуда запускать трек'),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: _StartPointCard(
                icon: Icons.play_arrow_rounded,
                title: 'С начала',
                subtitle: 'Узнай с первых нот',
                selected: !startFromChorus && !clipMode.isFlash,
                accent: t.accentPrimary,
                tokens: t,
                onTap: () {
                  onStartFromChorusChanged(false);
                  if (clipMode.isFlash) onClipModeChanged(QuizMode.intro3s);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StartPointCard(
                icon: Icons.local_fire_department_rounded,
                title: 'Припев',
                subtitle: 'Середина трека',
                selected: startFromChorus || clipMode.isFlash,
                accent: t.warning,
                tokens: t,
                onTap: () => onStartFromChorusChanged(true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),

        if (_isSurvival)
          _infoBox(
            t,
            icon: Icons.favorite_rounded,
            color: t.danger,
            title: 'Бесконечный забег • 3 жизни',
            subtitle: 'Отрывок автоматически ускоряется: 5 сек → 3 сек → 1 сек.',
          )
        else ...[
          if (_isSolo && soloFormat != GameFormat.blitz) ...[
            _label(t, 'Длина отрывка'),
            const SizedBox(height: 7),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: QuizMode.values.map((m) {
                final chipLabel = m == QuizMode.chorus ? '8 сек' : m.title;
                return _SelectPill(
                  label: chipLabel,
                  sub: m.subtitle,
                  selected: clipMode == m,
                  tokens: t,
                  onTap: () {
                    onClipModeChanged(m);
                    if (m.isFlash) onStartFromChorusChanged(true);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 13),
          ],
          if (!isMistakes) ...[
            if (!_isForcedTimed) ...[
              _label(t, 'Формат финала'),
              const SizedBox(height: 7),
              Row(
                children: MatchEndCondition.values.map((c) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: c == MatchEndCondition.byTracks ? 8 : 0,
                      ),
                      child: _SelectPill(
                        label: c.title,
                        selected: endCondition == c,
                        tokens: t,
                        expanded: true,
                        onTap: () => onEndConditionChanged(c),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 13),
            ],
            if (showTimer) ...[
              _label(t, 'Общий таймер игры'),
              const SizedBox(height: 7),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [60, 120, 180, 300].map((sec) {
                  return _SelectPill(
                    label: '${sec ~/ 60} мин',
                    selected: timeLimitSeconds == sec,
                    tokens: t,
                    onTap: () => onTimeLimitChanged(sec),
                  );
                }).toList(),
              ),
            ] else ...[
              _label(t, 'Количество треков в раунде'),
              const SizedBox(height: 7),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (_isSolo ? const [5, 10, 15, 20, 30, 0] : const [5, 10, 15, 20])
                    .map((cnt) {
                  return _SelectPill(
                    label: cnt == 0 ? '∞ Бесконечно' : '$cnt треков',
                    selected: trackLimit == cnt,
                    tokens: t,
                    onTap: () => onTrackLimitChanged(cnt),
                  );
                }).toList(),
              ),
            ],
          ] else
            _infoBox(
              t,
              icon: Icons.psychology_rounded,
              color: const Color(0xFFA855F7),
              title: 'Все треки из копилки ошибок',
              subtitle: 'Раунд закончится, когда прозвучат все сохранённые песни.',
            ),
        ],
      ],
    );
  }
}

class WizardStep4Answer extends StatelessWidget {
  const WizardStep4Answer({
    super.key,
    required this.audience,
    required this.soloFormat,
    required this.partyMode,
    required this.isMistakes,
    required this.answerStyle,
    required this.p1Controller,
    required this.p2Controller,
    required this.onAnswerStyleChanged,
  });

  final GameAudience audience;
  final GameFormat soloFormat;
  final DuelInputMode partyMode;
  final bool isMistakes;
  final AnswerStyle answerStyle;
  final TextEditingController p1Controller;
  final TextEditingController p2Controller;
  final ValueChanged<AnswerStyle> onAnswerStyleChanged;

  bool get _isGuessYear =>
      audience == GameAudience.solo && !isMistakes && soloFormat == GameFormat.guessYear;
  bool get _isArena =>
      audience != GameAudience.solo && partyMode == DuelInputMode.wifiArena;
  bool get _isSingleScreenDuel =>
      audience == GameAudience.duel && partyMode == DuelInputMode.singleDevice;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    return Column(
      key: const ValueKey('step_4'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeading(t, 'Шаг 4 из 4', 'Как будем отвечать?'),
        const SizedBox(height: 12),
        if (_isGuessYear)
          _infoBox(
            t,
            icon: Icons.calendar_month_rounded,
            color: const Color(0xFF22C55E),
            title: 'Шкала времени 1960–2026',
            subtitle: 'Выбирай год релиза ползунком или кнопками десятилетий: точно +200, ±2 года +140, ±5 лет +75.',
          )
        else ...[
          _WizardChoiceCard(
            icon: Icons.grid_view_rounded,
            title: '4 варианта (Трек + певец)',
            subtitle: 'Классические 4 карточки с крупными обложками альбомов',
            accent: const Color(0xFF38BDF8),
            selected: answerStyle == AnswerStyle.fourOptions,
            onTap: () => onAnswerStyleChanged(AnswerStyle.fourOptions),
          ),
          const SizedBox(height: 8),
          _WizardChoiceCard(
            icon: Icons.mic_external_on_rounded,
            title: 'Только певец',
            subtitle: 'Угадай исполнителя из 4 вариантов без подсказки названия и обложки',
            accent: const Color(0xFFA855F7),
            selected: answerStyle == AnswerStyle.artistOnly,
            onTap: () => onAnswerStyleChanged(AnswerStyle.artistOnly),
          ),
          if (!_isArena) ...[
            const SizedBox(height: 8),
            _WizardChoiceCard(
              icon: Icons.record_voice_over_rounded,
              title: 'Вслух (без вариантов)',
              subtitle: 'Называешь песню сам, затем открываешь ответ и отмечаешь результат',
              accent: const Color(0xFFFFB800),
              selected: answerStyle == AnswerStyle.verbal,
              onTap: () => onAnswerStyleChanged(AnswerStyle.verbal),
            ),
          ],
        ],
        if (_isSingleScreenDuel) ...[
          const SizedBox(height: 14),
          _label(t, 'Имена дуэлянтов'),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: p1Controller,
                  style: TextStyle(color: t.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                    labelText: 'Игрок 1 (Красная)',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: p2Controller,
                  style: TextStyle(color: t.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                    labelText: 'Игрок 2 (Синяя)',
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _StartPointCard extends StatefulWidget {
  const _StartPointCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.accent,
    required this.tokens,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color accent;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  State<_StartPointCard> createState() => _StartPointCardState();
}

class _StartPointCardState extends State<_StartPointCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final fill = Color.alphaBlend(
      widget.selected
          ? widget.accent.withValues(alpha: 0.20)
          : Colors.white.withValues(alpha: _hovered ? 0.06 : 0.03),
      t.bgSecondary,
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.selected
                  ? widget.accent
                  : (_hovered ? Colors.white.withValues(alpha: 0.26) : t.cardBorder),
              width: widget.selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: widget.selected ? 0.24 : 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(widget.icon, color: widget.accent, size: 18),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: widget.selected ? widget.accent : t.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.textSecondary, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _stepHeading(AppThemeTokens t, String stepLabel, String title) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stepLabel.toUpperCase(),
          style: TextStyle(
            color: t.accentPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: TextStyle(
            color: t.textPrimary,
            fontSize: 17.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );

Widget _label(AppThemeTokens t, String text) => Text(
      text,
      style: TextStyle(
        color: t.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );

Widget _infoBox(
  AppThemeTokens t, {
  required IconData icon,
  required Color color,
  required String title,
  required String subtitle,
}) =>
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.14), t.bgSecondary),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.0),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(color: t.textSecondary, fontSize: 12, height: 1.25),
                ),
              ],
            ),
          ),
        ],
      ),
    );

class _WizardChoiceCard extends StatefulWidget {
  const _WizardChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_WizardChoiceCard> createState() => _WizardChoiceCardState();
}

class _WizardChoiceCardState extends State<_WizardChoiceCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    final fill = Color.alphaBlend(
      widget.selected
          ? widget.accent.withValues(alpha: 0.18)
          : Colors.white.withValues(alpha: _hovered ? 0.06 : 0.03),
      t.bgSecondary,
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.selected
                  ? widget.accent
                  : (_hovered ? Colors.white.withValues(alpha: 0.28) : t.cardBorder),
              width: widget.selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: widget.selected ? 0.25 : 0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(widget.icon, color: widget.accent, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        color: t.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textSecondary,
                        fontSize: 11.5,
                        height: 1.22,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                widget.selected
                    ? Icons.check_circle_rounded
                    : Icons.chevron_right_rounded,
                color: widget.selected ? widget.accent : t.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectPill extends StatefulWidget {
  const _SelectPill({
    required this.label,
    required this.selected,
    required this.tokens,
    required this.onTap,
    this.sub,
    this.expanded = false,
  });

  final String label;
  final String? sub;
  final bool selected;
  final bool expanded;
  final AppThemeTokens tokens;
  final VoidCallback onTap;

  @override
  State<_SelectPill> createState() => _SelectPillState();
}

class _SelectPillState extends State<_SelectPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final fill = Color.alphaBlend(
      widget.selected
          ? t.accentPrimary.withValues(alpha: 0.22)
          : Colors.white.withValues(alpha: _hovered ? 0.06 : 0.03),
      t.bgSecondary,
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          alignment: widget.expanded ? Alignment.center : null,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: widget.selected
                  ? t.accentPrimary
                  : (_hovered ? Colors.white.withValues(alpha: 0.26) : t.cardBorder),
              width: widget.selected ? 1.4 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  color: widget.selected ? t.accentPrimary : t.textPrimary,
                  fontSize: 13,
                  fontWeight: widget.selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              if (widget.sub != null) ...[
                const SizedBox(height: 1),
                Text(
                  widget.sub!,
                  style: TextStyle(color: t.textSecondary, fontSize: 10),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

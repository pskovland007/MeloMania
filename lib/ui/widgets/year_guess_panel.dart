import 'package:flutter/material.dart';
import '../../core/theme/app_theme_tokens.dart';
import 'themed_background.dart';

class YearGuessPanel extends StatefulWidget {
  const YearGuessPanel({
    super.key,
    required this.revealed,
    required this.actualYear,
    required this.submittedYear,
    required this.onSubmit,
  });

  final bool revealed;
  final int actualYear;
  final int? submittedYear;
  final ValueChanged<int> onSubmit;

  @override
  State<YearGuessPanel> createState() => _YearGuessPanelState();
}

class _YearGuessPanelState extends State<YearGuessPanel> {
  static const int _minYear = 1960;
  static const int _maxYear = 2026;

  int _selectedYear = 2005;

  @override
  void didUpdateWidget(covariant YearGuessPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revealed && !widget.revealed) {
      _selectedYear = 2005;
    }
  }

  void _nudge(int delta) {
    setState(() {
      _selectedYear = (_selectedYear + delta).clamp(_minYear, _maxYear);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeTokens.of(context);
    if (widget.revealed) {
      final guess = widget.submittedYear ?? _selectedYear;
      final diff = (guess - widget.actualYear).abs();
      final badgeColor = diff == 0
          ? t.success
          : (diff <= 2 ? t.accentPrimary : (diff <= 5 ? t.warning : t.danger));
      final verdict = diff == 0
          ? 'Точно в яблочко!'
          : 'Отклонение: ±$diff ${_yearWord(diff)}';

      return Center(
        child: ThemedCard(
          highlightBorder: diff <= 2,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _yearStat(t, 'Твой ответ', '$guess', t.textSecondary),
                  Icon(Icons.arrow_forward_rounded, color: t.textSecondary),
                  _yearStat(t, 'Год релиза', '${widget.actualYear}', badgeColor),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.65)),
                ),
                child: Text(
                  verdict,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    const decades = [1970, 1980, 1990, 2000, 2010, 2020];

    return SingleChildScrollView(
      child: ThemedCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'В каком году вышел трек?',
              style: TextStyle(color: t.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  onPressed: _selectedYear > _minYear ? () => _nudge(-1) : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                const SizedBox(width: 18),
                Text(
                  '$_selectedYear',
                  style: TextStyle(
                    color: t.accentPrimary,
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(width: 18),
                IconButton.filledTonal(
                  onPressed: _selectedYear < _maxYear ? () => _nudge(1) : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            Slider(
              value: _selectedYear.toDouble(),
              min: _minYear.toDouble(),
              max: _maxYear.toDouble(),
              divisions: _maxYear - _minYear,
              activeColor: t.accentPrimary,
              onChanged: (v) => setState(() => _selectedYear = v.round()),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: decades.map((d) {
                final inDecade = _selectedYear >= d && _selectedYear < d + 10;
                return ChoiceChip(
                  label: Text('${d % 100 == 0 ? '00' : d % 100}-е',
                      style: const TextStyle(fontSize: 11.5)),
                  visualDensity: VisualDensity.compact,
                  selected: inDecade,
                  onSelected: (_) => setState(() => _selectedYear = d + 5),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => widget.onSubmit(_selectedYear),
                style: FilledButton.styleFrom(
                  backgroundColor: t.accentPrimary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  'ОТВЕТИТЬ: $_selectedYear',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Точно: +200 • ±2 года: +140 • ±5 лет: +75',
              style: TextStyle(color: t.textSecondary, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _yearStat(AppThemeTokens t, String label, String value, Color color) => Column(
        children: [
          Text(label, style: TextStyle(color: t.textSecondary, fontSize: 11.5)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(color: color, fontSize: 30, fontWeight: FontWeight.w900),
          ),
        ],
      );

  String _yearWord(int n) {
    final mod100 = n % 100;
    if (mod100 >= 11 && mod100 <= 14) return 'лет';
    return switch (n % 10) {
      1 => 'год',
      2 || 3 || 4 => 'года',
      _ => 'лет',
    };
  }
}

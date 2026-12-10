import 'package:flutter/material.dart';
import '../../data/models/match_config.dart';
import '../../data/models/quiz_question.dart';
import 'answer_button.dart';

class QuizOptionsGrid extends StatelessWidget {
  const QuizOptionsGrid({
    super.key,
    required this.question,
    required this.revealed,
    required this.selectedOptionIndex,
    required this.largeFont,
    required this.showCovers,
    required this.answerStyle,
    required this.onSelect,
  });

  final QuizQuestion question;
  final bool revealed;
  final int? selectedOptionIndex;
  final bool largeFont;
  final bool showCovers;
  final AnswerStyle answerStyle;
  final ValueChanged<int> onSelect;

  AnswerVisualState _stateFor(int i) {
    if (!revealed) return AnswerVisualState.idle;
    if (i == question.correctIndex) return AnswerVisualState.correct;
    if (i == selectedOptionIndex) return AnswerVisualState.wrong;
    return AnswerVisualState.dimmed;
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 640;
    if (isWide) {
      return GridView.builder(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        itemCount: question.options.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: largeFont ? 112 : 98,
        ),
        itemBuilder: (_, i) => AnswerButton(
          index: i,
          track: question.options[i],
          state: _stateFor(i),
          largeFont: largeFont,
          showCover: showCovers,
          answerStyle: answerStyle,
          onTap: revealed ? null : () => onSelect(i),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 2, bottom: 8),
      itemCount: question.options.length,
      separatorBuilder: (_, __) => const SizedBox(height: 9),
      itemBuilder: (_, i) => SizedBox(
        height: largeFont ? 90 : 80,
        child: AnswerButton(
          index: i,
          track: question.options[i],
          state: _stateFor(i),
          largeFont: largeFont,
          showCover: showCovers,
          answerStyle: answerStyle,
          onTap: revealed ? null : () => onSelect(i),
        ),
      ),
    );
  }
}

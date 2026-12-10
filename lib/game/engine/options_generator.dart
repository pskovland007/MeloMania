import 'dart:math';
import '../../data/models/match_config.dart';
import '../../data/models/quiz_question.dart';
import '../../data/models/track_model.dart';

class OptionsGenerator {
  OptionsGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  QuizQuestion buildQuestion({
    required TrackModel target,
    required List<TrackModel> pool,
    required int roundIndex,
    required int totalRounds,
    AnswerStyle answerStyle = AnswerStyle.fourOptions,
  }) {
    final targetTitleKey = _norm(target.title);
    final targetArtistKey = _norm(target.artist);
    final targetCoverKey = (target.coverUrl ?? '').trim();

    final candidates = pool.where((t) {
      if (t.uniqueKey == target.uniqueKey) return false;
      if (answerStyle == AnswerStyle.artistOnly) {
        return _norm(t.artist) != targetArtistKey;
      }
      return _norm(t.title) != targetTitleKey;
    }).toList()
      ..shuffle(_random);

    final distractors = <TrackModel>[];
    final usedTitles = <String>{targetTitleKey};
    final usedArtists = <String>{targetArtistKey};
    final usedCovers = <String>{if (targetCoverKey.isNotEmpty) targetCoverKey};

    // Проход 1: разные артисты + разные обложки (идеальное разнообразие карточек)
    for (final candidate in candidates) {
      if (distractors.length == 3) break;
      final titleKey = _norm(candidate.title);
      final artistKey = _norm(candidate.artist);
      final coverKey = (candidate.coverUrl ?? '').trim();
      if (usedArtists.contains(artistKey)) continue;
      if (coverKey.isNotEmpty && usedCovers.contains(coverKey)) continue;
      if (answerStyle != AnswerStyle.artistOnly && usedTitles.contains(titleKey)) {
        continue;
      }
      distractors.add(candidate);
      usedTitles.add(titleKey);
      usedArtists.add(artistKey);
      if (coverKey.isNotEmpty) usedCovers.add(coverKey);
    }

    // Проход 2: разные артисты (даже если обложка сборника совпала)
    if (distractors.length < 3) {
      for (final candidate in candidates) {
        if (distractors.length == 3) break;
        final titleKey = _norm(candidate.title);
        final artistKey = _norm(candidate.artist);
        if (usedArtists.contains(artistKey)) continue;
        if (answerStyle != AnswerStyle.artistOnly && usedTitles.contains(titleKey)) {
          continue;
        }
        distractors.add(candidate);
        usedTitles.add(titleKey);
        usedArtists.add(artistKey);
      }
    }

    // Проход 3: разные названия (например, при игре по дискографии одного артиста)
    if (distractors.length < 3 && answerStyle != AnswerStyle.artistOnly) {
      for (final candidate in candidates) {
        if (distractors.length == 3) break;
        final titleKey = _norm(candidate.title);
        if (usedTitles.contains(titleKey)) continue;
        distractors.add(candidate);
        usedTitles.add(titleKey);
      }
    }

    final options = <TrackModel>[target, ...distractors]..shuffle(_random);
    final correctIndex = options.indexWhere((t) => t.uniqueKey == target.uniqueKey);

    return QuizQuestion(
      targetTrack: target,
      options: options,
      correctIndex: correctIndex,
      roundIndex: roundIndex,
      totalRounds: totalRounds,
    );
  }

  String _norm(String raw) =>
      raw.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
}

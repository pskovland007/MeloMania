import 'track_model.dart';

class QuizQuestion {
  const QuizQuestion({
    required this.targetTrack,
    required this.options,
    required this.correctIndex,
    required this.roundIndex,
    required this.totalRounds,
  });

  final TrackModel targetTrack;
  final List<TrackModel> options;
  final int correctIndex;
  final int roundIndex;
  final int totalRounds;

  bool get isInfinite => totalRounds <= 0;

  String get roundLabel =>
      isInfinite ? 'Раунд ${roundIndex + 1} • ∞' : 'Раунд ${roundIndex + 1} / $totalRounds';
}

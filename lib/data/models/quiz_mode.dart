enum QuizMode {
  intro1s,
  intro3s,
  intro5s,
  chorus;

  String get title => switch (this) {
        QuizMode.intro1s => '1 сек',
        QuizMode.intro3s => '3 сек',
        QuizMode.intro5s => '5 сек',
        QuizMode.chorus => 'Припев',
      };

  String get subtitle => switch (this) {
        QuizMode.intro1s => 'Хардкор ×2.0',
        QuizMode.intro3s => 'Классика ×1.5',
        QuizMode.intro5s => 'Комфорт ×1.2',
        QuizMode.chorus => '8 сек ×1.0',
      };

  int get clipDurationMs => switch (this) {
        QuizMode.intro1s => 1000,
        QuizMode.intro3s => 3000,
        QuizMode.intro5s => 5000,
        QuizMode.chorus => 8000,
      };

  double get difficultyMultiplier => switch (this) {
        QuizMode.intro1s => 2.0,
        QuizMode.intro3s => 1.5,
        QuizMode.intro5s => 1.2,
        QuizMode.chorus => 1.0,
      };

  bool get isChorus => this == QuizMode.chorus;
}

enum QuizMode {
  intro1s,
  intro3s,
  intro5s,
  chorus,
  flashChorus;

  String get title => switch (this) {
        QuizMode.intro1s => '1 сек',
        QuizMode.intro3s => '3 сек',
        QuizMode.intro5s => '5 сек',
        QuizMode.chorus => 'Припев',
        QuizMode.flashChorus => 'Флэш 1.5с',
      };

  String get subtitle => switch (this) {
        QuizMode.intro1s => 'Хардкор ×2.0',
        QuizMode.intro3s => 'Классика ×1.5',
        QuizMode.intro5s => 'Комфорт ×1.2',
        QuizMode.chorus => '8 сек ×1.0',
        QuizMode.flashChorus => 'Середина ×1.8',
      };

  int get clipDurationMs => switch (this) {
        QuizMode.intro1s => 1000,
        QuizMode.intro3s => 3000,
        QuizMode.intro5s => 5000,
        QuizMode.chorus => 8000,
        QuizMode.flashChorus => 1500,
      };

  int get extendStepMs => switch (this) {
        QuizMode.intro1s => 1000,
        QuizMode.intro3s => 3000,
        QuizMode.intro5s => 5000,
        QuizMode.chorus => 3000,
        QuizMode.flashChorus => 1500,
      };

  String get extendLabel => switch (this) {
        QuizMode.intro1s => '+1 сек',
        QuizMode.intro3s => '+3 сек',
        QuizMode.intro5s => '+5 сек',
        QuizMode.chorus => '+3 сек',
        QuizMode.flashChorus => '+1.5 сек',
      };

  double get difficultyMultiplier => switch (this) {
        QuizMode.intro1s => 2.0,
        QuizMode.intro3s => 1.5,
        QuizMode.intro5s => 1.2,
        QuizMode.chorus => 1.0,
        QuizMode.flashChorus => 1.8,
      };

  bool get isChorus => this == QuizMode.chorus;
  bool get isFlash => this == QuizMode.flashChorus;
}

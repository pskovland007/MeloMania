import 'dart:math';

class ThemeSeed {
  const ThemeSeed(this.title, this.query);
  final String title;
  final String query;
}

class ThemeGenerator {
  ThemeGenerator._();

  static final Random _random = Random();

  static const List<ThemeSeed> catalog = [
    ThemeSeed('Хиты 2000-х', 'Хиты 2000-х'),
    ThemeSeed('Дискотека 90-х', 'Дискотека 90-х'),
    ThemeSeed('Хиты 2010-х', 'Хиты 2010-х'),
    ThemeSeed('Дискотека 80-х', 'Дискотека 80-х'),
    ThemeSeed('Русский рок', 'Русский рок хиты'),
    ThemeSeed('Зарубежный рок', 'Зарубежный рок хиты'),
    ThemeSeed('Русский поп', 'Русские поп хиты'),
    ThemeSeed('Зарубежный поп', 'Pop hits'),
    ThemeSeed('Русский рэп', 'Русский рэп хиты'),
    ThemeSeed('Мировой хип-хоп', 'Hip-hop hits'),
    ThemeSeed('Саундтреки к фильмам', 'Саундтреки к фильмам'),
    ThemeSeed('Караоке-хиты', 'Караоке хиты'),
    ThemeSeed('Танцевальные хиты', 'Танцевальные хиты'),
    ThemeSeed('Европоп 90-х', 'Eurodance 90s'),
    ThemeSeed('Альтернативный рок', 'Альтернативный рок'),
    ThemeSeed('Хард-рок и метал', 'Rock classics'),
    ThemeSeed('Инди и брит-поп', 'Indie rock hits'),
    ThemeSeed('Электронная музыка', 'Electronic dance hits'),
    ThemeSeed('Хаус-хиты', 'House music hits'),
    ThemeSeed('Советская эстрада', 'Советские хиты'),
    ThemeSeed('Ностальгия 2000-х', 'Ностальгия 2000'),
    ThemeSeed('Для вечеринки', 'Хиты для вечеринки'),
    ThemeSeed('В дорогу', 'Музыка в дорогу хиты'),
    ThemeSeed('Легенды рока', 'Легенды рока'),
    ThemeSeed('Поп-хиты 2020-х', 'Хиты 2020-х'),
    ThemeSeed('Диско 70–80-х', 'Disco classics'),
    ThemeSeed('R&B и соул', 'R&B classics'),
    ThemeSeed('Панк-рок', 'Русский панк рок'),
    ThemeSeed('Шансон и душевные', 'Популярный шансон'),
    ThemeSeed('Хиты из сериалов', 'Музыка из сериалов'),
    ThemeSeed('Французский поп', 'French pop hits'),
    ThemeSeed('Итальянская эстрада', 'Итальянские хиты 80-х'),
    ThemeSeed('Латино и реггетон', 'Latin hits'),
    ThemeSeed('Синти-поп 80-х', 'Synthpop 80s'),
    ThemeSeed('Медляки и баллады', 'Рок баллады'),
    ThemeSeed('Топ для тренировок', 'Музыка для тренировок хиты'),
  ];

  static List<ThemeSeed> pickBatch(int batchIndex, {int count = 6}) {
    final total = catalog.length;
    final start = (batchIndex * count) % total;
    final result = <ThemeSeed>[];
    for (var i = 0; i < count; i++) {
      result.add(catalog[(start + i) % total]);
    }
    return result;
  }

  static ThemeSeed pickRandom() => catalog[_random.nextInt(catalog.length)];

  static List<ThemeSeed> pickRandomDistinct(int count) {
    final copy = List<ThemeSeed>.from(catalog)..shuffle(_random);
    return copy.take(count).toList();
  }
}

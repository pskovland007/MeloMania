import '../../models/playlist_model.dart';
import '../../models/track_model.dart';

const List<PlaylistModel> yandexPresetCategories = [
  PlaylistModel(
    id: 'chart',
    title: 'Чарт Яндекс Музыки',
    subtitle: 'Главные хиты прямо сейчас',
    source: MusicSource.yandex,
    kind: PlaylistKind.chart,
  ),
  PlaylistModel(
    id: 'my_wave',
    title: 'Моя волна',
    subtitle: 'Персональный бесконечный поток',
    source: MusicSource.yandex,
    kind: PlaylistKind.wave,
  ),
  PlaylistModel(
    id: 'hits_2000',
    title: 'Хиты 2000-х',
    subtitle: 'Главные треки нулевых',
    source: MusicSource.yandex,
    kind: PlaylistKind.preset,
    searchQuery: 'Хиты 2000-х',
  ),
  PlaylistModel(
    id: 'disco_90',
    title: 'Дискотека 90-х',
    subtitle: 'Легенды танцполов 90-х',
    source: MusicSource.yandex,
    kind: PlaylistKind.preset,
    searchQuery: 'Дискотека 90-х',
  ),
  PlaylistModel(
    id: 'russian_rock',
    title: 'Русский рок',
    subtitle: 'Классика и современные хиты',
    source: MusicSource.yandex,
    kind: PlaylistKind.preset,
    searchQuery: 'Русский рок хиты',
  ),
  PlaylistModel(
    id: 'pop_hits',
    title: 'Поп-хиты',
    subtitle: 'Свежая и проверенная поп-музыка',
    source: MusicSource.yandex,
    kind: PlaylistKind.preset,
    searchQuery: 'Поп хиты',
  ),
  PlaylistModel(
    id: 'foreign_rock',
    title: 'Зарубежный рок',
    subtitle: 'Мировые рок-гимны',
    source: MusicSource.yandex,
    kind: PlaylistKind.preset,
    searchQuery: 'Зарубежный рок хиты',
  ),
];

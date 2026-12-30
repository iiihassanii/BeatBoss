/// Layout of the Liquid Glass Now Playing screen in portrait.
enum PlayerDesign {
  classicSquare('classic_square'),
  current('current'),
  reflect('reflect'),
  vinyl('vinyl'),
  minimal('minimal'),
  cassette('cassette'),
  visualizer('visualizer'),
  lyricsFocus('lyrics_focus');

  const PlayerDesign(this.id);
  final String id;

  static PlayerDesign fromStorage(Object? id) => switch (id) {
        'classic_square' => PlayerDesign.classicSquare,
        'reflect' => PlayerDesign.reflect,
        'vinyl' => PlayerDesign.vinyl,
        'minimal' => PlayerDesign.minimal,
        'cassette' => PlayerDesign.cassette,
        'visualizer' => PlayerDesign.visualizer,
        'lyrics_focus' => PlayerDesign.lyricsFocus,
        _ => PlayerDesign.current,
      };
}

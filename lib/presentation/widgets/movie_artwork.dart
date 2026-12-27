import 'package:material_ui/material_ui.dart';

import '../../domain/entities/movie.dart';

enum ArtworkKind { poster, backdrop }

/// Imagem do filme. Sem caminho de imagem (sempre, na demonstração) ou em caso
/// de erro, mostra um cartaz desenhado pelo próprio app.
class MovieArtwork extends StatelessWidget {
  const MovieArtwork({
    required this.movie,
    this.kind = ArtworkKind.poster,
    super.key,
  });

  final Movie movie;
  final ArtworkKind kind;

  static const _baseUrl = 'https://image.tmdb.org/t/p';

  @override
  Widget build(BuildContext context) {
    final placeholder = _DrawnArtwork(movie: movie);
    final url = switch (kind) {
      ArtworkKind.poster when movie.posterPath != null =>
        '$_baseUrl/w342${movie.posterPath}',
      ArtworkKind.backdrop when movie.backdropPath != null =>
        '$_baseUrl/w780${movie.backdropPath}',
      _ => null,
    };
    if (url == null) return placeholder;
    return Image.network(
      url,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      frameBuilder: (_, child, frame, wasSynchronouslyLoaded) =>
          frame == null && !wasSynchronouslyLoaded ? placeholder : child,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

class _DrawnArtwork extends StatelessWidget {
  const _DrawnArtwork({required this.movie});

  final Movie movie;

  String get _initials => movie.title
      .split(' ')
      .where((word) => word.length > 2)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      painter: _FilmStripPainter(hue: (movie.id * 47) % 360),
      child: Center(
        child: Text(
          _initials,
          textScaler: TextScaler.noScaling,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 44,
            fontWeight: FontWeight.w300,
            letterSpacing: 4,
          ),
        ),
      ),
    ),
  );
}

/// Fundo em degradê com as perfurações de uma película.
class _FilmStripPainter extends CustomPainter {
  const _FilmStripPainter({required this.hue});

  final int hue;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSLColor.fromAHSL(1, hue.toDouble(), 0.45, 0.38).toColor(),
            HSLColor.fromAHSL(1, (hue + 50) % 360, 0.5, 0.16).toColor(),
          ],
        ).createShader(rect),
    );

    const holeHeight = 8.0;
    const gap = 8.0;
    final hole = Paint()..color = Colors.black38;
    for (var y = gap; y < size.height; y += holeHeight + gap) {
      for (final x in [5.0, size.width - 13]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, 8, holeHeight),
            const Radius.circular(2),
          ),
          hole,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FilmStripPainter oldDelegate) => oldDelegate.hue != hue;
}

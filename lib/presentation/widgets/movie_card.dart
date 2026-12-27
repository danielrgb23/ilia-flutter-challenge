import 'package:material_ui/material_ui.dart';

import '../../domain/entities/movie.dart';
import '../details/details_screen.dart';
import '../formatters.dart';
import 'movie_artwork.dart';

/// Pôster com título, que abre os detalhes do filme.
class MovieCard extends StatelessWidget {
  const MovieCard({
    required this.movie,
    this.kind = ArtworkKind.poster,
    super.key,
  });

  final Movie movie;
  final ArtworkKind kind;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: describeMovie(movie),
    excludeSemantics: true,
    onTap: () => DetailsScreen.open(context, movie),
    child: Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: Stack(
        fit: StackFit.expand,
        children: [
          MovieArtwork(movie: movie, kind: kind),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black.withValues(alpha: 0.72),
              padding: const EdgeInsets.all(8),
              child: Text(
                movie.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: Colors.white),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(onTap: () => DetailsScreen.open(context, movie)),
          ),
        ],
      ),
    ),
  );
}

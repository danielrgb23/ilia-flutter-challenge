import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../domain/entities/movie.dart';
import 'load_more.dart';
import 'movie_card.dart';

/// Grade com rolagem infinita, usada na categoria e na busca.
class MovieGrid extends StatelessWidget {
  const MovieGrid({
    required this.movies,
    required this.page,
    required this.hasMore,
    required this.failure,
    required this.onLoadMore,
    super.key,
  });

  final List<Movie> movies;
  final int page;
  final bool hasMore;
  final AppFailure? failure;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 180,
            childAspectRatio: 2 / 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: movies.length,
          itemBuilder: (_, index) => MovieCard(movie: movies[index]),
        ),
      ),
      if (hasMore)
        SliverList.builder(
          itemCount: 1,
          itemBuilder: (_, _) => LoadMore(
            key: ValueKey(page),
            onLoad: onLoadMore,
            failure: failure,
          ),
        ),
    ],
  );
}

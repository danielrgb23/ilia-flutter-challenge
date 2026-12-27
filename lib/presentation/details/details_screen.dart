import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/di/injector.dart';
import '../../domain/entities/movie.dart';
import '../formatters.dart';
import '../widgets/movie_artwork.dart';
import '../widgets/status_views.dart';
import 'details_cubit.dart';
import 'trailer_player.dart';

class DetailsScreen extends StatelessWidget {
  const DetailsScreen({required this.movie, super.key});

  static Future<void> open(BuildContext context, Movie movie) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider(
            create: (_) => getIt<DetailsCubit>()..load(movie.id),
            child: DetailsScreen(movie: movie),
          ),
        ),
      );

  final Movie movie;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(movie.title)),
    body: SafeArea(
      child: BlocBuilder<DetailsCubit, DetailsState>(
        builder: (context, state) => switch (state) {
          DetailsLoading() => const LoadingView(),
          DetailsFailed(:final failure) => FailureView(
            failure: failure,
            onRetry: () => context.read<DetailsCubit>().load(movie.id),
          ),
          DetailsLoaded(:final details) => _DetailsBody(details: details),
        },
      ),
    ),
  );
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({required this.details});

  final MovieDetails details;

  @override
  Widget build(BuildContext context) {
    final movie = details.movie;
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (details.trailerYoutubeId case final videoId?)
            TrailerPlayer(movie: movie, videoId: videoId)
          else
            AspectRatio(
              aspectRatio: 16 / 9,
              child: MovieArtwork(movie: movie, kind: ArtworkKind.backdrop),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(movie.title, style: textTheme.headlineMedium),
                ),
                const SizedBox(height: 8),
                if (movie.genres.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final genre in movie.genres)
                        Chip(label: Text(genre.label)),
                    ],
                  ),
                const SizedBox(height: 8),
                if (movie.releaseDate case final date?)
                  _Fact(Icons.event, 'Lançamento: ${formatDate(date)}'),
                if (details.runtimeMinutes case final minutes?)
                  _Fact(Icons.schedule, 'Duração: ${formatRuntime(minutes)}'),
                if (movie.voteCount > 0)
                  _Fact(
                    Icons.star,
                    'Nota ${movie.voteAverage.toStringAsFixed(1)} '
                    '(${movie.voteCount} avaliações)',
                  ),
                if (details.trailerYoutubeId == null)
                  const _Fact(Icons.videocam_off, 'Trailer não disponível'),
                const SizedBox(height: 16),
                Text(
                  movie.overview.isEmpty
                      ? 'Sinopse não disponível em português.'
                      : movie.overview,
                  style: textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

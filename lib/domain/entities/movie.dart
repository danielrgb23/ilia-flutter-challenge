import 'package:equatable/equatable.dart';

import 'genre.dart';

class Movie extends Equatable {
  const Movie({
    required this.id,
    required this.title,
    this.overview = '',
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    this.voteAverage = 0,
    this.voteCount = 0,
    this.genres = const [],
  });

  final int id;
  final String title;
  final String overview;
  final String? posterPath;
  final String? backdropPath;
  final DateTime? releaseDate;
  final double voteAverage;
  final int voteCount;
  final List<Genre> genres;

  int? get year => releaseDate?.year;

  @override
  List<Object?> get props => [
    id,
    title,
    overview,
    posterPath,
    backdropPath,
    releaseDate,
    voteAverage,
    voteCount,
    genres,
  ];
}

class MovieDetails extends Equatable {
  const MovieDetails({
    required this.movie,
    this.runtimeMinutes,
    this.trailerYoutubeId,
  });

  final Movie movie;

  /// `null` quando a fonte não informa a duração.
  final int? runtimeMinutes;

  /// `null` quando não há trailer no YouTube.
  final String? trailerYoutubeId;

  @override
  List<Object?> get props => [movie, runtimeMinutes, trailerYoutubeId];
}

class MoviePage extends Equatable {
  const MoviePage({
    required this.movies,
    required this.page,
    required this.totalPages,
  });

  final List<Movie> movies;
  final int page;
  final int totalPages;

  bool get hasMore => page < totalPages;

  @override
  List<Object?> get props => [movies, page, totalPages];
}

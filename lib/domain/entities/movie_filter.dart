import 'package:equatable/equatable.dart';

import 'genre.dart';

/// Critérios de descoberta. Todo campo ausente significa "tanto faz".
class MovieFilter extends Equatable {
  const MovieFilter({
    this.genres = const {},
    this.matchAnyGenre = false,
    this.excludedGenres = const {},
    this.minYear,
    this.maxYear,
    this.minRuntime,
    this.maxRuntime,
    this.minRating,
    this.releasedUntil,
  });

  final Set<Genre> genres;

  /// `false`: o filme precisa ter todos os [genres]. `true`: basta um.
  final bool matchAnyGenre;
  final Set<Genre> excludedGenres;
  final int? minYear;
  final int? maxYear;
  final int? minRuntime;
  final int? maxRuntime;
  final double? minRating;

  /// Deixa de fora o que ainda não estreou nesta data.
  final DateTime? releasedUntil;

  @override
  List<Object?> get props => [
    genres,
    matchAnyGenre,
    excludedGenres,
    minYear,
    maxYear,
    minRuntime,
    maxRuntime,
    minRating,
    releasedUntil,
  ];
}

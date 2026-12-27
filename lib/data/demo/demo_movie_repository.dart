import 'dart:convert';

import 'package:flutter/services.dart';

import '../../core/errors/app_failure.dart';
import '../../domain/entities/movie.dart';
import '../../domain/entities/movie_category.dart';
import '../../domain/entities/movie_filter.dart';
import '../../domain/repositories/movie_repository.dart';
import '../movie_json.dart';
import '../text_normalizer.dart';

/// Catálogo fictício lido dos assets, usado quando não há token do TMDB.
class DemoMovieRepository implements MovieRepository {
  DemoMovieRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const assetPath = 'assets/demo/movies.json';
  static const pageSize = 8;

  final AssetBundle _bundle;
  Future<List<_DemoMovie>>? _catalog;

  @override
  Future<MoviePage> fetchCategory(
    MovieCategory category, {
    int page = 1,
  }) async {
    final matches = [
      for (final item in await _load())
        if (item.categories.contains(category.name)) item,
    ];
    if (category == MovieCategory.topRated) matches.sort(_byRating);
    return _paginate(matches, page);
  }

  @override
  Future<MoviePage> search(String query, {int page = 1}) async {
    final term = normalizeText(query);
    if (term.isEmpty) return _paginate(const [], page);
    return _paginate([
      for (final item in await _load())
        if (normalizeText(item.movie.title).contains(term)) item,
    ], page);
  }

  @override
  Future<MoviePage> discover(MovieFilter filter, {int page = 1}) async {
    final matches = [
      for (final item in await _load())
        if (item.matches(filter)) item,
    ]..sort(_byRating);
    return _paginate(matches, page);
  }

  @override
  Future<MovieDetails> fetchDetails(int id) async {
    for (final item in await _load()) {
      if (item.movie.id == id) return item.details;
    }
    throw const AppFailure(FailureKind.notFound);
  }

  static int _byRating(_DemoMovie a, _DemoMovie b) =>
      b.movie.voteAverage.compareTo(a.movie.voteAverage);

  MoviePage _paginate(List<_DemoMovie> items, int page) => MoviePage(
    movies: [
      for (final item in items.skip((page - 1) * pageSize).take(pageSize))
        item.movie,
    ],
    page: page,
    totalPages: (items.length / pageSize).ceil(),
  );

  Future<List<_DemoMovie>> _load() => _catalog ??= _read();

  Future<List<_DemoMovie>> _read() async {
    final bytes = await _bundle.load(assetPath);
    final json = jsonDecode(utf8.decode(Uint8List.sublistView(bytes)));
    if (json is! List<Object?>) {
      throw const AppFailure(FailureKind.invalidResponse);
    }
    return [
      for (final item in json)
        if (item is Map<String, Object?>) _DemoMovie.fromJson(item),
    ];
  }
}

class _DemoMovie {
  _DemoMovie.fromJson(Map<String, Object?> json)
    : details = movieDetailsFromJson(json),
      categories = switch (json['categories']) {
        final List<Object?> names => names.whereType<String>().toSet(),
        _ => const {},
      };

  final MovieDetails details;
  final Set<String> categories;

  Movie get movie => details.movie;

  bool matches(MovieFilter filter) {
    final genres = movie.genres.toSet();
    final year = movie.year;
    final runtime = details.runtimeMinutes;
    return (filter.genres.isEmpty ||
            (filter.matchAnyGenre
                ? filter.genres.any(genres.contains)
                : genres.containsAll(filter.genres))) &&
        !filter.excludedGenres.any(genres.contains) &&
        _within(year, filter.minYear, filter.maxYear) &&
        _within(runtime, filter.minRuntime, filter.maxRuntime) &&
        movie.voteAverage >= (filter.minRating ?? 0) &&
        _releasedBy(filter.releasedUntil);
  }

  bool _releasedBy(DateTime? date) {
    if (date == null) return true;
    final release = movie.releaseDate;
    return release != null && !release.isAfter(date);
  }

  static bool _within(int? value, int? min, int? max) {
    if (min == null && max == null) return true;
    if (value == null) return false;
    return (min == null || value >= min) && (max == null || value <= max);
  }
}

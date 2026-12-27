import '../entities/movie.dart';
import '../entities/movie_category.dart';
import '../entities/movie_filter.dart';

/// Fonte de filmes. As implementações lançam apenas `AppFailure`.
abstract interface class MovieRepository {
  Future<MoviePage> fetchCategory(MovieCategory category, {int page = 1});

  Future<MoviePage> search(String query, {int page = 1});

  Future<MoviePage> discover(MovieFilter filter, {int page = 1});

  Future<MovieDetails> fetchDetails(int id);
}

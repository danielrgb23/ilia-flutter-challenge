import '../domain/entities/movie.dart';

String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

String formatRuntime(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest min';
  return rest == 0 ? '$hours h' : '$hours h $rest min';
}

/// Texto lido por leitores de tela no lugar do pôster.
String describeMovie(Movie movie) => [
  movie.title,
  if (movie.year case final year?) '$year',
  if (movie.voteAverage > 0) 'nota ${movie.voteAverage.toStringAsFixed(1)}',
].join(', ');

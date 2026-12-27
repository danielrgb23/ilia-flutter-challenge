import 'package:equatable/equatable.dart';

import '../entities/movie.dart';

enum AssistantMode { demo, gemini }

class Recommendation extends Equatable {
  const Recommendation({required this.movie, required this.reason});

  final Movie movie;
  final String reason;

  @override
  List<Object?> get props => [movie, reason];
}

/// Registro de uma consulta feita ao catálogo, exibido ao usuário.
class ToolUsage extends Equatable {
  const ToolUsage({required this.tool, required this.summary});

  final String tool;
  final String summary;

  @override
  List<Object?> get props => [tool, summary];
}

class AssistantAnswer extends Equatable {
  const AssistantAnswer({
    required this.recommendations,
    required this.message,
    this.toolUsages = const [],
    this.discardedCount = 0,
  });

  final List<Recommendation> recommendations;
  final String message;
  final List<ToolUsage> toolUsages;

  /// Sugestões rejeitadas por não terem vindo das ferramentas.
  final int discardedCount;

  @override
  List<Object?> get props => [
    recommendations,
    message,
    toolUsages,
    discardedCount,
  ];
}

/// Responde "o que assistir hoje?" a partir de um pedido em texto livre.
///
/// Contrato: todo filme recomendado foi devolvido pelo catálogo durante o
/// próprio pedido. Lança `AppFailure` quando não consegue responder.
abstract interface class MovieAssistant {
  AssistantMode get mode;

  Future<AssistantAnswer> recommend(String request);
}

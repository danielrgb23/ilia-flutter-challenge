enum FailureKind {
  network,
  unauthorized,
  notFound,
  rateLimited,
  server,
  invalidResponse,
  configuration,
  unknown,
}

/// Falha esperada, já traduzida para algo que a interface sabe explicar.
class AppFailure implements Exception {
  const AppFailure(this.kind, [this.detail]);

  final FailureKind kind;

  /// Mensagem específica para o usuário, quando a genérica não basta.
  final String? detail;

  String get message =>
      detail ??
      switch (kind) {
        FailureKind.network =>
          'Sem conexão com o servidor. Verifique sua internet.',
        FailureKind.unauthorized =>
          'O TMDB recusou o token. Confira o valor de TMDB_TOKEN.',
        FailureKind.notFound => 'Filme não encontrado.',
        FailureKind.rateLimited =>
          'Muitas requisições em pouco tempo. Aguarde um instante.',
        FailureKind.server => 'O serviço está indisponível no momento.',
        FailureKind.invalidResponse =>
          'O serviço devolveu uma resposta inesperada.',
        FailureKind.configuration => 'Configuração incompleta.',
        FailureKind.unknown => 'Algo deu errado.',
      };

  @override
  bool operator ==(Object other) =>
      other is AppFailure && other.kind == kind && other.detail == detail;

  @override
  int get hashCode => Object.hash(kind, detail);

  @override
  String toString() => 'AppFailure($kind, $detail)';
}

/// Pedido do modelo para executar uma ferramenta.
class LlmToolCall {
  const LlmToolCall({required this.name, required this.args, this.id});

  final String name;
  final Map<String, Object?> args;
  final String? id;
}

class LlmToolResult {
  const LlmToolResult({required this.call, required this.result});

  final LlmToolCall call;
  final Map<String, Object?> result;
}

/// Conversa com um modelo que só responde chamando ferramentas.
///
/// Isola o SDK do provedor, para que o fluxo do assistente seja testado sem
/// rede. As implementações lançam apenas `AppFailure`.
abstract interface class LlmSession {
  Future<List<LlmToolCall>> start(String request);

  Future<List<LlmToolCall>> sendResults(List<LlmToolResult> results);
}

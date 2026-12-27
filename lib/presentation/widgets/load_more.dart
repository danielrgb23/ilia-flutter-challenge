import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';

/// Último item de uma lista preguiçosa: ao ser construído, pede a próxima
/// página. Se ela falhar, vira um botão para tentar de novo.
///
/// Use uma `key` por página, para que o pedido se repita a cada uma.
class LoadMore extends StatefulWidget {
  const LoadMore({required this.onLoad, required this.failure, super.key});

  final VoidCallback onLoad;
  final AppFailure? failure;

  @override
  State<LoadMore> createState() => _LoadMoreState();
}

class _LoadMoreState extends State<LoadMore> {
  @override
  void initState() {
    super.initState();
    if (widget.failure == null) widget.onLoad();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 120,
    child: Center(
      child: widget.failure == null
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(
                semanticsLabel: 'Carregando mais filmes',
              ),
            )
          : TextButton.icon(
              onPressed: widget.onLoad,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar de novo'),
            ),
    ),
  );
}

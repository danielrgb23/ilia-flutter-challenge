# 1. Uma implementação de lista, parametrizada por categoria

**Status:** aceita (dezembro de 2026)

## Contexto

Em cartaz, populares, mais votados e próximos usam endpoints do TMDB com o mesmo formato. Cada um tinha modelo, data source, repositório, caso de uso, controller, injetor e bloc próprios: 44 arquivos quase idênticos, sem paginação. Corrigir um erro exigia repetir a correção quatro vezes.

## Decisão

- `MovieCategory` identifica a lista, e `MovieRepository.fetchCategory` recebe a categoria.
- `MovieListBloc` recebe a categoria no construtor. A tela inicial cria quatro instâncias.
- O bloc processa um evento por vez e ignora novos pedidos enquanto carrega (`droppable`).
- Casos de uso que só repassavam a chamada foram removidos. Blocs dependem do contrato do repositório.
- Bloc foi mantido. Telas sem fluxo de eventos (detalhes e assistente) usam Cubit, do mesmo pacote.

## Consequências

- Uma nova lista é um valor no enum, um caminho no repositório do TMDB, uma marcação nos dados de demonstração e um rótulo.
- Atualizar durante o carregamento é ignorado, em vez de cancelar o pedido em curso.
- Se uma lista passar a ter formato próprio, ela deve sair do enum.

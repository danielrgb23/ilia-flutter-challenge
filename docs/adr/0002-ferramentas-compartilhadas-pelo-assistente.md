# 2. Recomendações por ferramentas, com validação no app

**Status:** aceita (dezembro de 2026)

## Contexto

Um modelo de linguagem pode inventar filmes, trocar anos e ignorar limites. O app também precisa funcionar sem chave, sem rede e sem custo, sem fingir que há um modelo respondendo.

## Decisão

- `MovieToolbox` é o único acesso do assistente ao catálogo. Ela valida argumentos e guarda os filmes devolvidos no pedido.
- O modelo é configurado para responder sempre com chamada de função e encerra com `recommend_movies`. Não há interpretação de texto livre.
- `LlmMovieAssistant` cruza cada `movie_id` com os filmes guardados e descarta o que não bater.
- O modo demonstração traduz o pedido por regras e chama as mesmas ferramentas.
- `LlmSession` isola o SDK, para testar o fluxo com um modelo roteirizado.

## Consequências

- Um filme inexistente não chega à tela. Um motivo mal escrito ainda pode chegar, porque é texto do modelo.
- Cada pedido ao Gemini usa de 2 a 6 chamadas.
- O interpretador local entende só o vocabulário previsto e avisa quando não reconhece nada.

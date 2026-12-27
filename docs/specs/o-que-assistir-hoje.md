# Spec: O que assistir hoje?

## Contexto

Escolher um filme percorrendo listas é demorado. A pessoa costuma saber o clima ("algo leve, até 2h, anos 90"), não o título.

## Requisitos

1. O pedido é texto livre, com até 300 caracteres, ou uma das sugestões prontas.
2. O assistente consulta o catálogo por ferramentas:

   | Ferramenta | Argumentos | Resultado |
   |---|---|---|
   | `discover_movies` | gêneros desejados e recusados, ano, duração, nota mínima | até 10 filmes já lançados |
   | `search_movies` | texto do título | até 10 filmes |
   | `get_movie_details` | `movie_id` já devolvido no mesmo pedido | duração e sinopse |

3. Só são recomendados filmes devolvidos pelas ferramentas no mesmo pedido. O restante é descartado e a tela informa quantos.
4. Título, nota, ano e imagem vêm do catálogo. Do modelo são usados apenas a frase de abertura e o motivo, limitados a 200 caracteres.
5. Há dois modos, com as mesmas ferramentas:
   - `demo` (padrão): regras locais, determinístico, sem rede própria e sem custo.
   - `gemini`: Firebase AI Logic, ativado por `AI_PROVIDER=gemini`.
6. A tela informa o modo em uso e mostra as consultas feitas.

## Critérios de aceite

- "Algo leve, até 2h, anos 90" devolve só comédias de 1990 a 1999 com até 120 minutos.
- Duração, época, nota e exclusões nunca são relaxadas. Só a combinação de gêneros pode ser, com aviso.
- ID inventado, repetido ou com tipo errado não chega à tela.
- Resposta malformada até o limite de 6 turnos vira erro com "Tentar de novo".
- Falha de rede do catálogo ou do modelo vira erro com "Tentar de novo".
- Gemini sem configuração mostra as variáveis que faltam e o restante do app funciona.

Todos têm teste automatizado com modelo falso. A conversa com o Gemini real não é coberta.

## Fora de escopo

- Histórico de conversa e perguntas de acompanhamento.
- Perfil de gosto do usuário.
- Onde assistir (plataformas de streaming).
- Ações que alteram dados. O assistente só lê; se isso mudar, a ação deve pedir confirmação.

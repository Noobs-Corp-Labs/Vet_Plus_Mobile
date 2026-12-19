# Auditoria de interface, 19/12/2026

Versão auditada: branch `fix/ui-layout-readability` (`5b9f9fa`), app 0.0.3. Dados das fotos: fictícios.

**Cobertura:** 28 estados de tela em 411 dp com fonte normal e em 360 dp com fonte a 130%, sem nenhum estouro de layout. Lista, busca, filtro, detalhe, eventos, registro, perfil e bloqueio foram percorridos em um Galaxy S23 Ultra.

**Não coberto:** TalkBack ligado (só foram lidos os rótulos expostos ao leitor), uso sob o sol, tablet e desempenho em versão de produção.

**Situação:** os itens P1 (1 a 7) e o item 20 foram corrigidos na branch `feat/animal-editing`, que também inclui a edição de animal (spec 008). As fotos mostram o estado anterior.

Gravidade: P1 atrapalha a tarefa ou gera dado errado; P2 causa confusão; P3 é acabamento. Não há P0.

## P1: corrigir primeiro

| Nº | Problema | Onde | Correção sugerida |
|---|---|---|---|
| 1 | No fim da lista, "Novo animal" cobre o brinco e a data do último animal, sem como rolar mais. | `animal_list_screen.dart:329` | Espaço extra no fim da lista. |
| 2 | Em tela estreita com fonte grande e sem animais, "Novo animal" cobre "Cadastrar animal"; no erro, encosta em "Tentar novamente". | `animal_list_screen.dart:144` | Esconder o botão flutuante nesses dois estados. |
| 3 | Esconder os filtros mantém o filtro ativo sem aviso: a lista mostra 6 de 30 animais. | `animal_list_screen.dart:118` | Destacar o botão quando há filtro e mostrar "6 de 30". |
| 4 | O tipo "Nutricional" já vem marcado. Quem esquece de trocar grava o tipo errado, e não há edição. | `event_register_sheet.dart:84` | Começar sem tipo e exigir a escolha. Muda a regra da spec 007 (linha 229). |
| 5 | Tocar fora da folha de evento, ou voltar, apaga o texto sem perguntar. O cadastro de animal também não pergunta. | `event_register_sheet.dart`, `create_animal_screen.dart` | Confirmar o descarte quando houver texto. |
| 6 | Erros de acesso ficam na tela errada: "Senha incorreta." aparece em "Esqueci minha senha", e "Palavra de recuperação incorreta." continua depois da palavra certa. | `auth_provider.dart` | Limpar a mensagem ao iniciar cada ação. |
| 7 | Login e recuperação não mostram progresso enquanto conferem a senha (cerca de 2,7 s na versão de desenvolvimento). | `login_screen.dart`, `recovery_screen.dart` | Indicador de progresso. |

![Fim da lista, filtro ativo e filtro escondido](01-lista.png)
![Vazio, erro e nome longo em 360 dp](02-tela-estreita.png)
![Texto digitado, texto perdido e evento gravado como Nutricional](03-evento.png)

## P2: confusão

| Nº | Problema | Onde |
|---|---|---|
| 8 | Nomes com acento inicial vão para o fim: "Índia" depois de "Violeta". | `animal_provider.dart:61` |
| 9 | Filtro de eventos sem resultado diz "Cadastre o primeiro item para começar.", mesmo havendo eventos. | `animal_events_screen.dart:200` |
| 10 | Brinco longo fica pequeno demais no card em largura normal. | `animal_summary_card.dart` |
| 11 | Cards de animal não reagem visualmente ao toque. | `animal_list_screen.dart:334` |
| 12 | Trocar o filtro mantém a rolagem antiga; a lista pode abrir no meio. | `animal_list_screen.dart` |
| 13 | Evento futuro é igual a evento já feito. | `animal_events_screen.dart` |
| 14 | Registrar a partir de um dia filtrado sugere a data de hoje, não a do dia. | `animal_detail_screen.dart` |
| 15 | Salvar animal ou evento não mostra confirmação. | Formulários |
| 16 | Para o leitor de tela, o dia com evento é só um número, sem mês nem evento. | `event_calendar.dart` |
| 17 | O erro do campo só some ao enviar de novo. | Formulários |
| 18 | A busca não tem botão para limpar. | `animal_list_screen.dart` |
| 19 | Perfil sem título e sem botão de voltar. | `profile_screen.dart` |
| 20 | Logotipo escuro sobre verde, difícil de ler, e nome do app repetido logo abaixo. | `home_screen.dart` |
| 21 | Nome longo é cortado no título do detalhe com fonte grande. | `animal_detail_screen.dart` |

![Erro de senha na recuperação, tela inicial e perfil](04-acesso.png)
![Filtro vazio, brinco longo e calendário](05-outros.png)

## P3: diferenças em relação aos mocks

- **Lista (06):** busca dentro do cabeçalho, filtros arredondados com seleção escura, título em negrito e faixa bege até a borda do card.
- **Cadastro (03 e 04):** barra de progresso, rótulos acima dos campos e exemplos de preenchimento.
- **Login (05):** logotipo, iniciais e saudação.
- **Animal (08):** campos curtos lado a lado e botão na largura toda.
- **Detalhe (09):** status no título, dados em duas colunas dentro de um card e "VER EVENTOS" como botão principal.
- **Eventos (10 e 11):** filtros em uma linha, tipo só pelo ícone e ícones na escolha do tipo.
- **Perfil (12):** dados em cards e botão de bloqueio no rodapé.

## Decisões de produto

As specs 006 e 007 deixaram estes itens fora do escopo ou não os preveem, então precisam de spec própria:

- **Editar animal e status.** Hoje uma vaca cadastrada como "Inseminada" nunca passa a "Grávida" ou "Lactante".
- **Editar e excluir evento.** Um engano fica gravado para sempre.
- **Agenda do rebanho.** Para saber o que vence na semana, é preciso abrir animal por animal.

## O que preservar

Busca sem acento por nome ou brinco, cores de status sempre com texto, registro de evento com teclado aberto, estados de erro com nova tentativa e calendário ligado aos eventos do dia.

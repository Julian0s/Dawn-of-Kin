# Dawn of Kin — R-03B B4-R2.5 — Consolidação técnica

**B4-R2.5 — CONSOLIDAÇÃO EXECUTADA COM PENDÊNCIAS BLOQUEANTES — AGUARDANDO DECISÃO DO PROPRIETÁRIO.**

## Referências e escopo

| Referência | SHA |
| --- | --- |
| OPT-4A homologada | `d2a2c501fe5f81817d1a0f20b69f3a1e1ce6ecb0` |
| Executável OPT-4A | `86058e1c3354051eb1054cfcddecd94d46726ed2` |
| Executável R2.5 | `9b30206b49547e1581b06037f673186d5235f043` |
| B4 original | `e48f7355b6e7447e246bd226989542df9b701884` |
| `develop` | `94c718024359dc7ff8360949313969b3ceaf9776` |
| `main` | `25e0a20f1d6a2f10a9e059afe69759fbe263db4a` |

Repositório `Julian0s/Dawn-of-Kin` e branch `feat/r-03b-founding-house-control-mode`. Worktree `C:\Projetos\Dawn_of_Kin_wt_r_03b`. A revisão é publicada na branch candidata existente. O comprovante registra o SHA remoto final. O delta posterior ao executável consiste neste relatório e no roteiro humano.

A matriz de entrada antecedeu as alterações. O preflight verificou a ancestralidade B4 → OPT-1 → OPT-2 R1 → OPT-3 R1 → OPT-4A, as referências locais e remotas e 721 entradas nos nove manifestos históricos. O manifesto OPT-4A tinha 200 entradas e SHA-256 `9D89DA9A154585D9B5373AE554C97023AFD5703359E9FE7DFEC31BC4882FB566`.

## Cobertura complementar e RED/GREEN

**OPT1-OBS01.** O RED executou os dois arranjos de conexão do listener. O listener posterior preservava a solicitação externa. Com o listener externo anterior, o teste observou zero solicitações na emissão aninhada e mostrou que a emissão interna compensava a contagem agregada. O Board agora mantém a origem durante a emissão síncrona corrente e restaura a origem anterior após os callbacks. O Dispatcher suprime a notificação própria usando o guard de tarefa e a origem da emissão. Os dois casos passaram após a mudança, com uma reavaliação solicitada pelo evento externo e sem cascata. Os contratos da fila, os sinais públicos e os limites de lote foram preservados.

**B4-A03.** Dois casos na suíte Stage2A usam seleção, autorização, Dispatcher, CommandController e instalação de ordens reais. No primeiro, uma ordem tentada no evento de extração foi recusada pelo lock econômico. Ordem, revisão e reserva permaneceram no mesmo estado. Depois do commit da coleta, a MoveOrder legítima preservou a carga individual de madeira `FREE_GATHERED`, com a mesma quantidade, peso, IDs, unidade custodiante e snapshot de proveniência até o retorno. O teste verificou a liberação efetiva da vaga, a ordem preservada de LeaderB e o retorno à mesma tarefa, grupo e autorização, além da ausência de leases e correlações pendentes. A conservação regional foi aferida em separado.

No segundo caso, a sucessora é invalidada no callback terminal. O teste comprova recusa na revalidação tardia, reserva liberada e preservação da ordem e da revisão de LeaderB. A fixture histórica segue responsável pela recusa no próprio cancelamento, em Stage2A. Os complementos dispensam escrita direta de campos de atribuição.

**B2-R2 e B3-R1.** Os sinais de fim e causa comprometida continuam separados. A recusa tardia observou `NONE` no callback terminal e `ADMIN_CANCEL` no evento de causa definitiva após revalidação. A MoveOrder bem-sucedida inicia D-05 após a chegada. A elegibilidade preservada permite voltar à mesma tarefa. A espera padrão segue provisoriamente em 8 s.

**OPT-3.** O teste estrutural da suíte verifica os dois predicados de pertencimento mesmo que a contagem de chamadas fique igual. O teste falhou como esperado diante da inserção de `_tasks.has(task)` num snapshot isolado, e passou com os predicados indexados na candidata. Os testes comportamentais continuam cobrindo identidade, indexação, FIFO, histórico, cancelamento, reautorização e leases. Os contadores permanentes continuam orientados a eventos e sustentam a detecção de mudanças de escala.

Arquivos executáveis modificados em [CommunityTaskDispatcher](../../src/rts/community_task_dispatcher.gd), [CommunityWorkBoard](../../src/rts/community_work_board.gd) e nas suítes [OPT-1](../../tests/integration/test_r_03b_b4_r2_1_opt1_dispatcher_coalescing.gd), [OPT-3](../../tests/integration/test_r_03b_b4_r2_3_opt3_active_task_indexing.gd) e [Stage2A](../../tests/integration/test_r_03b_b4_stage2a_adversarial_and_d03_reconciliation.gd).

## OPT1-OBS02 — Rastreabilidade

| Teste | O que verifica | Limite |
| --- | --- | --- |
| T06 | O lote interno de cancelamento termina sem flush. Ao encerrar o externo, uma passagem atribui dois trabalhadores às fontes de alimento preservadas. | Carga residual e ordem pessoal são verificadas em cenários próprios das suítes D2 e Stage2A. |
| T08 | A vaga libera antes de `order_finished`. LeaderB assume com reserva efetiva. Liberação, término e causa promovem um flush com uma atribuição. | A tomada de vaga por outro trabalhador é o evento medido. O retorno após D-05 é coberto pela suíte B3-R1. |
| T13 | Duas expirações, duas atribuições, até duas passagens produtivas e conservação de pedra. Se as duas expirações ocorrem no mesmo tick, a nova asserção exige uma passagem. | O cenário econômico é de pedra. O teste não mede equivalência em carga mista. |

Os relatórios anteriores permaneceram preservados. A execução focal R2.5 observou a nova asserção de coalescência no mesmo tick físico.

## Otimizações e custos residuais

- **OPT-1.** A coalescência reduziu três flushes para um no D2-P01 de referência. Uma solicitação externa legítima ainda pode pedir nova avaliação.
- **OPT-2.** A redução de avaliações estruturais repetidas preserva invalidações após atribuições e revalidações vivas de autoridade. A validação de identidade regional mantém seu custo interno.
- **OPT-3.** Índices ativos e pertencimento seguem independentes da quantidade de tarefas encerradas. O histórico integral e suas consultas explícitas mantêm crescimento legítimo com H.
- **OPT-4A.** A contagem do HUD reaproveita a única busca por fonte a cada refresh. As consultas duplicadas de aproximação seguem como custo conhecido. O proprietário adiou OPT-4B.

A série de contagens, o profiling instrumental e a campanha gráfica têm resultados separados. Os percentuais de operações diferentes não foram somados.

Em profiling headless, três repetições por histórico reproduziram as mesmas contagens de trabalho em H=0 e H=1024. Foram **1 flush, 2 atribuições, 8 avaliações estruturais, 14 reaproveitamentos de elegibilidade, 2 revalidações de autoridade e 40 consultas de tarefa ativa** por evento. A referência anterior à OPT-4A registrava 56 consultas de tarefa ativa no mesmo cenário. O perfil ainda observou quatro cálculos de aproximação, dos quais dois repetidos, e 14 consultas de caminho e 40 projeções explícitas no navmesh. Os timestamps desse perfil em bateria ficam fora das métricas temporais comparativas.

## Validação automatizada

| Verificação | Resultado desta execução |
| --- | --- |
| `validate.ps1` | 242 scripts, zero erros e avisos, exit 0 |
| Focal | 12 execuções de suíte, 98/98 testes. H-V03 isolado sem FPS fixo. |
| Regressão integral `run_tests.ps1 -Segmented -MaxIntegrationPerGroup 1` | 84 lotes, 114 suítes, 841/841 testes, 40.389 asserções. Exit 0. |
| Cobertura do runner | Descobertas 114. Executadas distintas 114. Omissões 0. Duplicatas 0. Falhas e erros de suíte 0. |
| Smoke reutilizado | 26/26 pontos. Obrigações pendentes impediram o encerramento. Após resolução legítima, o encerramento concluiu. |
| Diagnósticos | Zero erros, avisos, diagnósticos de vazamento e `.import` sob `docs/design/`. Zero processos Godot ao término do smoke. |

O log preserva a duração atípica registrada no lote 74 durante a interrupção de acompanhamento. Os nove testes desse lote passaram. A duração registrada pelo runner não é uma medição de desempenho.

## Benchmarks gráficos — D2-P01

A é B4 original em `e48f735`. B é a candidata em `9b30206`. Os braços usaram o mesmo procedimento Git archive e importação, fixtures e aquecimento, com ordem intercalada. A versão do Godot, Intel UHD Graphics 620, GL Compatibility, Jolt, VSync desativado, ausência de limite de FPS e resolução foram registrados por execução. O plano permaneceu Equilibrado. A alimentação CA foi conferida antes e depois de cada execução e amostrada durante a campanha.

O D2-P01 controlado mede a latência do evento até o quadro seguinte, em cenas novas e com dois aquecimentos e dez eventos por processo. A bateria literal preserva os seis recortes históricos em uma cena por processo, incluindo o caso de lote com carga. A tabela usa p50 / p95 / p99 / máximo por braço em ms. O delta é a mediana dos p95 pareados B − A, acompanhada pelo intervalo. O p95 agregado é calculado pelo rank superior. Quadros sustentados são uma série distinta.

| Cenário | Pares | A em ms | B em ms | Δ p95 pareado e intervalo em ms | >16,7 ms A / B | >100 ms A / B |
| --- | ---: | --- | --- | --- | ---: | ---: |
| D2-P01 H=0 1280x720 | 5 | 16,073 / 35,542 / 38,030 / 38,030 | 12,182 / 14,254 / 16,595 / 16,595 | -21,288 [-22,398, 0,681] | 22 / 0 | 0 / 0 |
| D2-P01 H=0 1920x1080 | 5 | 21,383 / 38,496 / 46,155 / 46,155 | 17,427 / 35,267 / 57,842 / 57,842 | -11,528 [-15,924, 21,086] | 50 / 28 | 0 / 0 |
| D2-P01 H=1024 1280x720 | 2 | 22,052 / 30,366 / 44,354 / 44,354 | 13,496 / 17,448 / 18,202 / 18,202 | -18,308 [-26,152, -10,463] | 20 / 2 | 0 / 0 |
| D2-P01 H=1024 1920x1080 | 2 | 26,979 / 32,177 / 32,724 / 32,724 | 16,427 / 22,854 / 23,140 / 23,140 | -7,919 [-9,584, -6,254] | 20 / 8 | 0 / 0 |
| 1_TREE_SINGLE 1280x720 | 1 | 5,320 / 5,672 / 5,672 / 5,672 | 5,103 / 6,280 / 6,280 / 6,280 | 0,608 [0,608, 0,608] | 0 / 0 | 0 / 0 |
| 6_TREES_LARGEST_BATCH 1280x720 | 1 | 8,863 / 9,994 / 9,994 / 9,994 | 8,490 / 10,245 / 10,245 / 10,245 | 0,251 [0,251, 0,251] | 0 / 0 | 0 / 0 |
| 4_ROCKS_BATCH 1280x720 | 1 | 8,540 / 9,824 / 9,824 / 9,824 | 8,120 / 8,928 / 8,928 / 8,928 | -0,896 [-0,896, -0,896] | 0 / 0 | 0 / 0 |
| 4_BUSHES_BATCH 1280x720 | 1 | 8,777 / 12,969 / 12,969 / 12,969 | 8,046 / 8,620 / 8,620 / 8,620 | -4,349 [-4,349, -4,349] | 0 / 0 | 0 / 0 |
| 6_TREES_IN_HETEROGENEOUS_14SEL 1280x720 | 1 | 11,392 / 23,399 / 23,399 / 23,399 | 9,315 / 9,707 / 9,707 / 9,707 | -13,692 [-13,692, -13,692] | 3 / 0 | 0 / 0 |
| 6_TREES_KEEPING_STONE_FOOD_ACTIVE 1280x720 | 1 | 18,630 / 26,368 / 26,368 / 26,368 | 12,750 / 13,150 / 13,150 / 13,150 | -13,218 [-13,218, -13,218] | 10 / 0 | 0 / 0 |
| 1_TREE_SINGLE 1920x1080 | 1 | 7,085 / 8,635 / 8,635 / 8,635 | 7,545 / 8,947 / 8,947 / 8,947 | 0,312 [0,312, 0,312] | 0 / 0 | 0 / 0 |
| 6_TREES_LARGEST_BATCH 1920x1080 | 1 | 10,540 / 12,188 / 12,188 / 12,188 | 10,608 / 11,926 / 11,926 / 11,926 | -0,262 [-0,262, -0,262] | 0 / 0 | 0 / 0 |
| 4_ROCKS_BATCH 1920x1080 | 1 | 9,572 / 11,944 / 11,944 / 11,944 | 8,784 / 10,112 / 10,112 / 10,112 | -1,832 [-1,832, -1,832] | 0 / 0 | 0 / 0 |
| 4_BUSHES_BATCH 1920x1080 | 1 | 7,176 / 8,500 / 8,500 / 8,500 | 7,151 / 8,454 / 8,454 / 8,454 | -0,046 [-0,046, -0,046] | 0 / 0 | 0 / 0 |
| 6_TREES_IN_HETEROGENEOUS_14SEL 1920x1080 | 1 | 8,282 / 11,835 / 11,835 / 11,835 | 7,834 / 8,679 / 8,679 / 8,679 | -3,156 [-3,156, -3,156] | 0 / 0 | 0 / 0 |
| 6_TREES_KEEPING_STONE_FOOD_ACTIVE 1920x1080 | 1 | 22,649 / 23,070 / 23,070 / 23,070 | 15,950 / 17,443 / 17,443 / 17,443 | -5,627 [-5,627, -5,627] | 10 / 1 | 0 / 0 |

A sequência controlada observou **3 → 1 flushes** e manteve duas atribuições e dois refreshes do HUD por evento. As medianas de Dispatcher A → B foram 8,500 → 5,266 ms em 720p H=0, 11,295 → 7,594 ms em 1080p H=0, 9,518 → 5,944 ms em 720p H=1024 e 12,209 → 7,192 ms em 1080p H=1024. O primeiro intervalo pós-evento voltou a ≤16,7 ms em todos os casos controlados.

Excederam a meta no braço B o D2-P01 controlado em H=0 1080p, H=1024 nas duas resoluções e o literal de seis árvores mantendo pedra e alimento em 1080p. O ganho do Dispatcher coexistiu com cauda de latência alta. O pior evento válido da candidata no controlado chegou a 57,842 ms.

## Benchmarks gráficos — intervalos sustentados

Foram dois pares por resolução, com a ordem A/B invertida entre pares. O tempo total do Dispatcher em cada janela, as atribuições, os flushes, os refreshes da HUD, a física, a navegação e as chamadas de desenho estão no índice e nos dados brutos. A tabela usa a mesma convenção de percentis e deltas do D2-P01. As janelas incluem as ações de cada cenário.

| Cenário | Resolução | A em ms | B em ms | Δ p95 pareado e intervalo em ms | >16,7 ms A / B | >100 ms A / B |
| --- | --- | --- | --- | --- | ---: | ---: |
| B4-S01 MainScene ociosa | 1280x720 | 3,632 / 5,304 / 6,838 / 9,604 | 4,341 / 6,858 / 8,112 / 10,766 | 1,481 [1,276, 1,686] | 0 / 0 | 0 / 0 |
| B4-S02 Fundadores e dois moradores | 1280x720 | 4,308 / 6,185 / 7,318 / 9,054 | 5,243 / 8,771 / 10,892 / 12,833 | 2,606 [2,507, 2,705] | 0 / 0 | 0 / 0 |
| B4-S03 Múltiplas fontes e categorias | 1280x720 | 4,411 / 6,415 / 7,760 / 12,675 | 4,831 / 7,647 / 9,571 / 11,606 | 1,185 [0,838, 1,532] | 0 / 0 | 0 / 0 |
| B4-S04 Seis árvores com pedra e alimento ativos | 1280x720 | 4,664 / 11,768 / 23,524 / 34,637 | 4,599 / 9,255 / 18,720 / 31,743 | -1,877 [-4,320, 0,566] | 49 / 29 | 0 / 0 |
| B4-S05 Interrupção pessoal e retorno | 1280x720 | 4,461 / 7,861 / 10,565 / 16,023 | 4,419 / 6,607 / 8,297 / 17,583 | -0,674 [-2,942, 1,595] | 0 / 1 | 0 / 0 |
| B4-S06 Expirações simultâneas de D-05 | 1280x720 | 4,433 / 6,449 / 7,826 / 10,967 | 4,843 / 8,137 / 9,696 / 12,275 | 1,708 [1,567, 1,849] | 0 / 0 | 0 / 0 |
| B4-S07 Cancelamento seletivo com outras categorias | 1280x720 | 4,809 / 7,888 / 14,920 / 32,188 | 4,967 / 9,017 / 15,943 / 33,498 | 1,485 [0,943, 2,027] | 8 / 10 | 0 / 0 |
| B4-S08 Construção legada e recuperação | 1280x720 | 4,475 / 6,728 / 8,528 / 23,246 | 4,098 / 5,885 / 6,986 / 47,838 | -0,923 [-1,176, -0,670] | 5 / 3 | 0 / 0 |
| B4-S09 Pausa e retomada | 1280x720 | 4,435 / 6,677 / 8,164 / 11,203 | 4,137 / 6,083 / 7,565 / 12,462 | -0,431 [-0,695, -0,167] | 0 / 0 | 0 / 0 |
| B4-S01 MainScene ociosa | 1920x1080 | 8,429 / 11,953 / 13,931 / 16,090 | 8,430 / 12,004 / 13,443 / 17,584 | -0,169 [-0,499, 0,161] | 0 / 1 | 0 / 0 |
| B4-S02 Fundadores e dois moradores | 1920x1080 | 8,873 / 13,188 / 15,462 / 20,039 | 9,022 / 13,758 / 16,178 / 34,966 | 0,472 [0,150, 0,793] | 3 / 5 | 0 / 0 |
| B4-S03 Múltiplas fontes e categorias | 1920x1080 | 8,866 / 14,064 / 16,225 / 18,874 | 8,968 / 13,085 / 15,402 / 17,093 | -0,837 [-1,178, -0,495] | 7 / 3 | 0 / 0 |
| B4-S04 Seis árvores com pedra e alimento ativos | 1920x1080 | 8,271 / 17,065 / 36,962 / 68,027 | 8,487 / 16,925 / 37,021 / 61,757 | -0,817 [-2,788, 1,153] | 43 / 44 | 0 / 0 |
| B4-S05 Interrupção pessoal e retorno | 1920x1080 | 8,767 / 12,931 / 15,416 / 24,321 | 9,062 / 14,094 / 16,509 / 23,209 | 1,143 [1,035, 1,250] | 5 / 8 | 0 / 0 |
| B4-S06 Expirações simultâneas de D-05 | 1920x1080 | 8,808 / 12,625 / 14,580 / 24,594 | 9,156 / 13,827 / 16,869 / 21,477 | 0,750 [0,612, 0,888] | 2 / 8 | 0 / 0 |
| B4-S07 Cancelamento seletivo com outras categorias | 1920x1080 | 8,589 / 13,743 / 29,671 / 47,398 | 8,569 / 13,537 / 28,018 / 39,707 | -0,080 [-0,206, 0,045] | 23 / 20 | 0 / 0 |
| B4-S08 Construção legada e recuperação | 1920x1080 | 8,861 / 13,378 / 16,739 / 57,858 | 8,952 / 13,587 / 18,420 / 44,945 | -0,099 [-1,759, 1,560] | 8 / 11 | 0 / 0 |
| B4-S09 Pausa e retomada | 1920x1080 | 8,601 / 12,393 / 14,699 / 18,875 | 8,868 / 12,356 / 13,561 / 17,903 | 0,180 [-0,610, 0,970] | 2 / 2 | 0 / 0 |

Em cada braço houve pelo menos duas expirações no mesmo tick no B4-S06. A contagem de ticks com expiração simultânea por execução foi 4 a 8 em A e 4 a 7 em B. No B4-S08, os dois braços criaram a obra, atribuíram LeaderA, observaram carga e confirmaram o cancelamento. No cancelamento havia 10 itens em trânsito em A e 10 em B, com 0 itens entregues à obra em A e 0 em B.

O B4-S10 é um registro complementar do pedido de encerramento. O pedido retornou quatro recusas em cada braço por `pending_material_obligation`. O harness descartou as cenas ao fim do processo e a verificação do fluxo completo de encerramento ficou no smoke de 26 pontos, com resolução legítima da obrigação.

As medianas de trabalho por janela estão na ordem flushes / atribuições / tempo acumulado do Dispatcher em ms / refreshes da HUD. No B4-S02 e no B4-S03 as autorizações foram acionadas antes das janelas. Seus contadores registram apenas o trabalho adicional durante a janela.

| Resolução | Cenário | A | B |
| --- | --- | --- | --- |
| 1280x720 | B4-S01 | 0,0 / 0,0 / 0,000 / 0,0 | 0,0 / 0,0 / 0,000 / 0,0 |
| 1280x720 | B4-S02 | 0,0 / 0,0 / 0,000 / 0,0 | 0,0 / 0,0 / 0,000 / 0,0 |
| 1280x720 | B4-S03 | 0,0 / 0,0 / 0,000 / 0,0 | 0,0 / 0,0 / 0,000 / 0,0 |
| 1280x720 | B4-S04 | 53,5 / 2,0 / 251,609 / 98,5 | 51,5 / 2,0 / 171,180 / 102,5 |
| 1280x720 | B4-S05 | 3,0 / 0,0 / 0,126 / 0,0 | 3,0 / 0,0 / 0,118 / 0,0 |
| 1280x720 | B4-S06 | 19,0 / 1,0 / 4,236 / 2,0 | 15,0 / 1,0 / 5,160 / 2,0 |
| 1280x720 | B4-S07 | 63,0 / 25,0 / 86,638 / 76,0 | 29,0 / 30,0 / 95,676 / 71,0 |
| 1280x720 | B4-S08 | 0,0 / 0,0 / 0,000 / 0,0 | 0,0 / 0,0 / 0,000 / 0,0 |
| 1280x720 | B4-S09 | 0,0 / 0,0 / 0,000 / 0,0 | 0,0 / 0,0 / 0,000 / 0,0 |
| 1920x1080 | B4-S01 | 0,0 / 0,0 / 0,000 / 0,0 | 0,0 / 0,0 / 0,000 / 0,0 |
| 1920x1080 | B4-S02 | 0,0 / 0,0 / 0,000 / 0,0 | 0,0 / 0,0 / 0,000 / 0,0 |
| 1920x1080 | B4-S03 | 0,0 / 0,0 / 0,000 / 0,0 | 0,0 / 0,0 / 0,000 / 0,0 |
| 1920x1080 | B4-S04 | 33,5 / 2,0 / 259,118 / 58,5 | 29,0 / 2,0 / 171,544 / 57,0 |
| 1920x1080 | B4-S05 | 4,0 / 0,0 / 0,330 / 0,0 | 4,0 / 0,0 / 0,359 / 0,0 |
| 1920x1080 | B4-S06 | 11,5 / 1,0 / 6,930 / 2,0 | 8,5 / 1,0 / 7,168 / 2,0 |
| 1920x1080 | B4-S07 | 35,5 / 18,0 / 92,781 / 43,0 | 17,5 / 17,0 / 87,995 / 43,0 |
| 1920x1080 | B4-S08 | 0,0 / 0,0 / 0,000 / 0,0 | 0,0 / 0,0 / 0,000 / 0,0 |
| 1920x1080 | B4-S09 | 0,0 / 0,0 / 0,000 / 0,0 | 0,0 / 0,0 / 0,000 / 0,0 |

No controle ocioso o p95 foi de 5,304 → 6,858 ms em 1280x720 e 11,953 → 12,004 ms em 1920x1080. A série simétrica atual e os controles simétricos das OPT-3 e OPT-4A contextualizam a discrepância histórica da OPT-2 R1, medida com ambientes assimétricos. Em 1080p, nos controles anteriores a OPT-3 observou medianas dos p95 de 10,270 → 9,350 ms e a OPT-4A observou p95 agregado de 12,402 → 12,476 ms. A causa da discrepância original permanece indeterminada. [Relatório OPT-3](R_03B_B4_R2_3_OPT3_active_task_indexing_candidate_report.md) · [Resultados agregados](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4/R2_5_CONSOLIDACAO/06_benchmarks/summary.json>) · [Índice por execução](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4/R2_5_CONSOLIDACAO/06_benchmarks/run_index.jsonl>)

## Referência imediata — OPT-4A e R2.5 em 1080p

A comparação complementar empregou três pares novos em 1920x1080, H=0. O braço A usou o executável OPT-4A `86058e1` e o B usou `9b30206`. A série foi medida porque a cauda inicial do D2-P01 prioritário em 1080p diferia da referência histórica.

| Braço | p50 / p95 / p99 / máximo em ms | >16,7 ms | >100 ms |
| --- | --- | ---: | ---: |
| OPT-4A | 15,714 / 20,385 / 25,725 / 25,725 | 11 | 0 |
| R2.5 | 15,287 / 18,577 / 20,385 / 20,385 | 6 | 0 |

Os deltas de p95 dos pares 1, 2 e 3 foram, respectivamente, +2,052 ms, −2,768 ms e −8,460 ms. A mediana foi de **−2,768 ms**. Nos dois braços o primeiro intervalo pós-evento ficou em até 16,7 ms.

Os sinais variaram entre os pares. A causa dessa variação segue indeterminada nesta série de três pares. Os deltas e as contagens de trabalho por evento constam do resumo independente. [Comparação direta com a OPT-4A](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4/R2_5_CONSOLIDACAO/06_benchmarks/immediate_opt4a/summary.json>)

## B4-A01 — Critério e decisão pendente

A meta de p95 ≤ 16,7 ms e zero quadros acima de 100 ms permanece vigente nas duas resoluções. A exceção da R-03A é restrita àquele incremento. Os recortes D2-P01 da candidata fora do orçamento foram estes.

- D2-P01 controlado H=0 em 1920x1080 com p95 de 35,267 ms.
- D2-P01 controlado H=1024 em 1280x720 com p95 de 17,448 ms.
- D2-P01 controlado H=1024 em 1920x1080 com p95 de 22,854 ms.
- D2-P01 literal 6_TREES_KEEPING_STONE_FOOD_ACTIVE em 1920x1080 com p95 de 17,443 ms.

O B4-S04 foi o único recorte sustentado acima da meta.

- B4-S04 Seis árvores com pedra e alimento ativos em 1920x1080 com p95 de 16,925 ms.

Na comparação complementar com OPT-4A, o recorte 1080p H=0 da R2.5 teve p95 de 18,577 ms e zero eventos acima de 100 ms.

O bloqueio permanece. Após a auditoria independente, o proprietário pode manter a meta e o bloqueio para investigação futura autorizada ou deliberar expressamente sobre uma exceção delimitada aos recortes e condições medidos. O aceite humano HB-01 a HB-08 segue pendente de autorização. D-05 segue provisoriamente em 8 s.

## Instrumentação e pertencimento

O inventário em `01_reconciliacao/instrumentacao.md` rastreia testes permanentes, contadores em produção, harnesses de evidência, snapshots descartáveis e recursos para aceite humano. A pausa experimental **P** continua restrita ao opt-in `-EnableTestPauseKey`, necessário ao HB-06. Sua remoção deverá ser autorizada após esse cenário e antes do encerramento definitivo. `-PostMoveWaitSec` preserva os ensaios de 3, 8 e 15 s, com 8 s como padrão provisório.

Em três pares headless por histórico, com a mesma candidata e uma variante externa com 26 instruções de contagem suprimidas, a mediana dos deltas pareados com contadores menos sem contadores foi **+0,008 µs** por par de chamadas de pertencimento em H=0 e **+0,038 µs** em H=1024. Os intervalos foram de −2,430 a +0,622 µs e de −0,259 a +0,044 µs. Para o conjunto de consultas ativas, os deltas medianos foram +2,431 µs e −1,981 µs. Os endpoints indicaram bateria em todas as seis execuções. A dispersão impede atribuir um custo temporal estável no jogo. Este microteste é separado da campanha gráfica em CA, que usa os contadores da candidata em seu estado normal.

## Estado de cada pendência

| Pendência | Estado | Evidência e próximo critério |
| --- | --- | --- |
| B4-A01 | **ABERTA — BLOQUEANTE** | Campanha concluída. A seção B4-A01 identifica os recortes fora do orçamento e a decisão pendente do proprietário. |
| B4-A02 | Parcialmente mitigada | OPT-1 a OPT-4A preservadas nas verificações funcionais e de contagem. Custos de identidade regional, revalidações, dupla aproximação e crescimento legítimo de H persistem. |
| B4-A03 | Resolvida com evidência | Fluxos complementares reais de recusa, liberação, preservação de carga e retorno passaram no focal e na regressão integral. |
| B4-A04 | Parcialmente mitigada | Inventário realizado. A pausa opt-in permanece necessária ao HB-06. |
| B4-A05 | Aguardando aceite humano | [Roteiro HB-01–HB-08](R_03B_B4_R2_5_protocolo_aceite_humano.md) preparado. Três blocos PowerShell e seus parâmetros foram verificados. A execução pertence ao proprietário após autorização. |
| OPT1-OBS01 | Resolvida com evidência | Reprodução RED com listener externo anterior. GREEN para ambas as ordens, preservando a solicitação real e evitando cascata. |
| OPT1-OBS02 | Resolvida com evidência | Matriz T06/T08/T13 reconciliada, com proteção adicional para duas expirações no mesmo tick. |
| OPT2-R1-OBS04 | Inconclusiva quanto à causa histórica | Controle R2.5 concluído em ambientes simétricos, com p95 de 5,304 → 6,858 ms em 1280x720 e 11,953 → 12,004 ms em 1920x1080. A seção de intervalos sustentados reúne as referências anteriores. |
| Ressalva OPT-3 | Resolvida quanto à proteção determinística | A guarda detectou a mutação linear. O custo temporal exato em produção permanece indeterminado. |
| OPT-4B | Adiada mediante decisão expressa | Dupla consulta de aproximação permanece registrada. |

## Retomada da campanha, integridade e organização

A campanha principal teve **40 execuções válidas em CA**, das quais oito foram retomadas após a interrupção da energia. A comparação direta com a OPT-4A acrescentou **seis execuções válidas em CA**. Os 32 braços gráficos válidos do checkpoint foram reaproveitados. Os endpoints de cada braço indicaram CA e houve monitoramento de CA a cada segundo. A exclusão do primeiro braço interrompido em bateria e as duas tentativas de retomada rejeitadas constam dos logs brutos.

As tentativas em CA identificaram dois problemas no harness externo. O estado de navegação passou a ser lido antes do teardown. Para o B4-S08, os dois braços passaram a usar a posição do smoke, repor somente os insumos faltantes e verificar carga real em trânsito antes da janela. A ação cronometrada continuou a incluir o cancelamento da obra. Nenhum ajuste executável ocorreu após a regressão integral.

As pastas `00_preflight` a `05_smoke` contêm a matriz de entrada, RED/GREEN e os logs de validação. `06_benchmarks` contém índice, resumos, monitor de CA, dados brutos e microteste. `07_profiling` contém as contagens da candidata e `10_protocolo_humano` contém a conferência dos parâmetros. O manifesto parcial de 40 entradas foi revalidado. Foram descartados 12 diretórios de snapshots e perfis instrumentais da missão após conferir a campanha. O manifesto final cobre **156 arquivos** e tem SHA-256 `B9FF8D60F69E65F5456B690F07BCDAECCDB84EE4817673E01B966FDA8B92AF0F`. [Manifesto SHA-256](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4/R2_5_CONSOLIDACAO/MANIFEST_SHA256.txt>) · [Conferência anterior à publicação](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4/R2_5_CONSOLIDACAO/09_git/pre_publicacao.json>)

O executável testado permanece `9b30206b49547e1581b06037f673186d5235f043`. O diff da candidata em relação a esse SHA tem apenas este relatório e o roteiro humano. O SHA completo da publicação e a igualdade entre a ponta local e o remoto da branch candidata ficam no comprovante pós-push. [Comprovante da publicação](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4/R2_5_CONSOLIDACAO/09_git/publicacao_verificada.json>)

O estado e o SHA-256 de `project.godot` no checkout principal, a presença de `assets/Bestiario/`, as referências `main` e `develop`, as tags e os worktrees foram conferidos contra o preflight. As flags da MainScene são `use_provenance_economy=true`, `automatic_cancellation_recovery=true` e `use_d2_2_hud=false`. A R-03C permanece bloqueada.

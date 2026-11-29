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

Repositório `Julian0s/Dawn-of-Kin` e branch `feat/r-03b-founding-house-control-mode`. Worktree `C:\Projetos\Dawn_of_Kin_wt_r_03b`. O remoto conferido permanece em `d2a2c50`. O delta documental local posterior ao executável consiste neste relatório e no roteiro humano.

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

## Instrumentação e pertencimento

O inventário em `01_reconciliacao/instrumentacao.md` rastreia testes permanentes, contadores em produção, harnesses de evidência, snapshots descartáveis e recursos para aceite humano. A pausa experimental **P** continua restrita ao opt-in `-EnableTestPauseKey`, necessário ao HB-06. Sua remoção deverá ser autorizada após esse cenário e antes do encerramento definitivo. `-PostMoveWaitSec` preserva os ensaios de 3, 8 e 15 s, com 8 s como padrão provisório.

Em três pares headless por histórico, com a mesma candidata e uma variante externa com 26 instruções de contagem suprimidas, a mediana dos deltas pareados com contadores menos sem contadores foi **+0,008 µs** por par de chamadas de pertencimento em H=0 e **+0,038 µs** em H=1024. Os intervalos foram de −2,430 a +0,622 µs e de −0,259 a +0,044 µs. Para o conjunto de consultas ativas, os deltas medianos foram +2,431 µs e −1,981 µs. Os endpoints indicaram bateria em todas as seis execuções. A dispersão impede atribuir um custo temporal estável no jogo. Este microteste é separado da campanha gráfica em CA, que usa os contadores da candidata em seu estado normal.

## Estado de cada pendência

| Pendência | Estado | Evidência e próximo critério |
| --- | --- | --- |
| B4-A01 | **ABERTA — BLOQUEANTE** | Os quatro recortes D2-P01 indicados estão acima da meta em CA. A bateria sustentada e o confronto direto com OPT-4A seguem pendentes por falta de alimentação CA. |
| B4-A02 | Parcialmente mitigada | OPT-1 a OPT-4A preservadas nas verificações funcionais e de contagem. Custos de identidade regional, revalidações, dupla aproximação e crescimento legítimo de H persistem. |
| B4-A03 | Resolvida com evidência | Fluxos complementares reais de recusa, liberação, preservação de carga e retorno passaram no focal e na regressão integral. |
| B4-A04 | Parcialmente mitigada | Inventário realizado. A pausa opt-in permanece necessária ao HB-06. |
| B4-A05 | Aguardando aceite humano | [Roteiro HB-01–HB-08](R_03B_B4_R2_5_protocolo_aceite_humano.md) preparado. Três blocos PowerShell e seus parâmetros foram verificados. A execução pertence ao proprietário após autorização. |
| OPT1-OBS01 | Resolvida com evidência | Reprodução RED com listener externo anterior. GREEN para ambas as ordens, preservando a solicitação real e evitando cascata. |
| OPT1-OBS02 | Resolvida com evidência | Matriz T06/T08/T13 reconciliada, com proteção adicional para duas expirações no mesmo tick. |
| OPT2-R1-OBS04 | Inconclusiva nesta candidata | A discrepância histórica ocorreu com ambientes assimétricos e não se repetiu nas campanhas simétricas OPT-3 e OPT-4A. O controle ocioso próprio da R2.5 segue pendente. A causa original permanece indeterminada. |
| Ressalva OPT-3 | Resolvida quanto à proteção determinística | A guarda detectou a mutação linear. O custo temporal exato em produção permanece indeterminado. |
| OPT-4B | Adiada mediante decisão expressa | Dupla consulta de aproximação permanece registrada. |

## Interrupção da campanha e organização

A campanha teve **32 execuções válidas em CA**. A perda de CA interrompeu o primeiro braço sustentado, que foi excluído do índice e preservado em log. O Windows voltou a indicar bateria na última checagem. Restam os **oito braços sustentados** e a comparação complementar com OPT-4A em 1080p. A candidata ainda **não está liberada para aceite humano ou homologação**. A avaliação deve manter a meta de 16,7 ms. Depois de concluir a bateria, o proprietário pode manter o bloqueio para investigação futura autorizada ou deliberar expressamente sobre uma exceção de desempenho delimitada. A exceção concedida à R-03A não se estende à R-03B.

Evidências preservadas em `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B4\R2_5_CONSOLIDACAO\`. As pastas `00_preflight` a `05_smoke` têm a matriz, RED/GREEN e os logs de validação. `06_benchmarks` contém índice, resumos, monitor de CA, dados brutos e microteste. `07_profiling` contém as contagens determinísticas da candidata. O checksum parcial `08_checkpoints/SHA256_CHECKPOINT_PARCIAL.txt` cobre 40 arquivos e tem SHA-256 `125406C707516DDA3E9BB6D5371D9979513C542FD609CAB1D6A685CA6E582918`. Os snapshots temporários desta missão permanecem disponíveis para retomar apenas os braços pendentes. O manifesto final e a publicação ficam pendentes até a conclusão da campanha.

As flags da MainScene permanecem `use_provenance_economy=true`, `automatic_cancellation_recovery=true` e `use_d2_2_hud=false`. As referências protegidas, o checkout principal e os arquivos locais do proprietário foram conferidos. `R-03C` permanece bloqueada.

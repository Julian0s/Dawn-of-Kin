# Dawn of Kin — R-03B B5.1 — Núcleo D-05 R2

**R-03B B5.1 — CANDIDATA TÉCNICA PUBLICADA PARA AUDITORIA.** Entrega autorizada do núcleo, após homologação da B5.0 e decisão expressa de Q01–Q07. Branch `feat/r-03b-founding-house-control-mode`. Worktree `C:/Projetos/Dawn_of_Kin_wt_r_03b`.

## Escopo e referências

| Referência | SHA |
| --- | --- |
| Base B5.0 homologada | `d792c462dae7fe1daa5e5f9c55d1e303eca77aeb` |
| Candidata B4-R2.5 | `87d27be6df1ef8ff2843d80fe81f82b598aa9fd1` |
| Executável de referência B4-R2.5 | `9b30206b49547e1581b06037f673186d5235f043` |
| `develop` | `94c718024359dc7ff8360949313969b3ceaf9776` |
| `main` | `25e0a20f1d6a2f10a9e059afe69759fbe263db4a` |
| `t1-complete` | `3dcbba9386cbbee70025b47f4254ef097688a6e1` |
| `t2-complete` | `049ba9c7714c9b90b5515ae6ac30a28830454773` |
| `t3-3-complete` | `c7947c9630c102a9d77603cac0bae68678247c95` |

A ponta final da candidata e a igualdade com o remoto são registradas no comprovante pós-push. O checkout principal contém `project.godot` modificado e o ZIP local de `assets/Bestiario/`. Os SHA-256 protegidos foram levantados antes da execução para conferência de integridade. [Decisões Q01–Q07](../architecture/R_03B_B5_1_D05_R2_authority_and_continuity.md) · [Comprovante Git](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_NUCLEO/publicacao_verificada.json>)

## Arquitetura efetivamente implementada

| Arquivo | Mudança |
| --- | --- |
| [Unit](../../src/units/unit.gd) | Guarda preferência e continuidade por categoria, região e identidade do mundo. Deriva disponibilidade sem quinto modo. Atualiza a continuidade sob revisão e ordem vigentes, trata perda de definição e aplica D-05 R2. Uma definição nova com identidade incompatível com proveniência já na mochila não transfere a carga para outro dono. |
| [CommunityWorkBoard](../../src/rts/community_work_board.gd) | Exige compatibilidade no início e na validação do lease. Consolida a atribuição com a ordem efetivamente iniciada pela Unit, a revisão correspondente e a autoridade já existente do Board. Marca a continuidade comunitária somente nessa consolidação. |
| [CommunityTaskDispatcher](../../src/rts/community_task_dispatcher.gd) | Aplica política viva na seleção e antes da navegação. Mantém retenção como indisponibilidade, solicita avaliação coalescida quando a unidade ganha disponibilidade e encerra contexto por cancelamento explícito do restante do escopo. Revisa apenas tarefas ativas e unidades do despacho no evento de cancelamento. |
| [CancellationRecoveryDispatcher](../../src/units/cancellation_recovery_dispatcher.gd) | Preserva a prova da ordem de construção exata durante o intervalo entre cancelamento comprometido e execução diferida. Usa a mesma revisão, unidade, obra, geração e registro de custódia. Uma simples carga em trânsito não basta para liberar o fundador retido. A retomada de falha técnica preserva o mesmo registro e exige a revisão originalmente admitida, sem interrupção manual. |
| [run_game.ps1](../../tools/run_game.ps1) | Informa o padrão de 10 s da MainScene. Os argumentos experimentais continuam técnicos, inclusive o atalho cooperativo de pausa. |

### API de domínio

- `has_individual_work_control()` consulta a aptidão pelas permissões vigentes.
- `is_automatic_work_return_enabled()` e `set_automatic_work_return(enabled)` leem e solicitam a preferência por instância. Pedir o valor atual é idempotente. A operação não altera a revisão de ordem.
- `get_work_continuity_resource()` retorna a categoria aplicável. Região e mundo permanecem internos.
- `is_community_dispatch_eligible(task)` consulta disponibilidade da unidade e, quando fornecida, a política da tarefa. `get_community_task_policy_rejection(task)` é usado nas avaliações vivas. Lease, domínio e demais pré-condições continuam sob as autoridades atuais.
- `work_policy_changed` publica variação deduplicada depois da transição. Consumidores leem os valores atuais. O Dispatcher mantém seus sinais de ordem e controle existentes. A HUD continua usando seus vínculos e layout atuais.

### Transições observáveis

| Evento | Resultado |
| --- | --- |
| Fundador novo ou nova identidade válida | Preferência desligada e contexto vazio. Permissões seguem a definição. Um mesmo recurso de definição em duas unidades não compartilha estado individual. |
| Ligar em ócio | Aceita trabalho elegível pelo Dispatcher já existente, sem novo timer. |
| Alternar durante coleta, construção, entrega ou recuperação | A ordem corrente, autorização, reserva e materiais seguem em execução. A preferência vale para disponibilidade futura. |
| Coleta pessoal efetivamente iniciada | Instala seu contexto de categoria. Outra coleta pessoal iniciada substitui a categoria. Entrega pessoal preserva o contexto anterior e nunca cria um. |
| Coleta comunitária efetivamente instalada | Board confirma ordem e lease antes de registrar continuidade. A próxima disponibilidade desligada fica restrita àquela categoria e região. |
| Fonte esgotada, espera por vaga, origem aposentada | Categoria de coleta sobrevive enquanto a autoridade individual continuar apta. Outra fonte elegível pode ser escolhida em novo despacho. |
| Cancelamento coletivo parcial ou final da categoria | O parcial preserva o contexto e autorizações restantes. Cancelar explicitamente todo o trabalho restante encerra o contexto. Tarefas terminadas ou bloqueadas precisam de seus próprios caminhos válidos de autorização. |
| Construção própria já iniciada | Conclui as fases do canteiro atual. Nova obra requer ordem pessoal. Com preferência ligada, a disponibilidade de coleta volta às regras gerais após a ordem. |
| Reposicionamento pessoal realmente iniciado | Encerrar contexto antigo. Durante movimento, a ordem pessoal prevalece e não há espera. |
| Sucesso em movimento pessoal | Com preferência ligada, aguardar 10 s de simulação depois da chegada. Com preferência desligada, ficar no ponto alcançado sem timer. Conclusão síncrona segue a mesma regra. |
| Recusa inicial, cancelamento recusado ou falha antes de começar | Preservar contexto ainda legítimo. Recusa durante espera preserva seu timer. Uma substituição recusada após cancelamento efetivo não ressuscita o antecessor. |
| Movimento iniciado que falha | Sem espera. Ligado volta a disputar trabalho elegível. Desligado permanece retido. |
| Desligar durante espera, nova ordem válida, perda de aptidão ou saída | Invalidar callbacks da espera antiga. Após reativação ociosa, o trabalho volta a ser elegível imediatamente. Uma pausa cooperativa congela os segundos simulados restantes. |

## Invariantes F01, F02 e F03

**F01.** A sequência continua elegibilidade estrutural e região → exclusão legítima → indisponibilidade temporária → espaço e navegação. A retenção não cria exclusão nem reautoriza tarefa. A política é lida ao vivo fora do cache estrutural. A última fronteira de instalação é a assunção pela Unit anterior a `start()`, com a validade do lease já verificada. Depois disso, apenas a revogação real de tarefa ou perda de ordem/autoridade pode impedir o commit. A troca de preferência sozinha preserva a ordem assumida.

**F02.** T1a automática exige disponibilidade compatível e recusa o fundador retido. T1b preserva a própria ordem do canteiro mesmo quando ela termina entre o cancelamento legítimo e o flush. A prova captura ordem e revisão no agendamento comprometido, sem conferir autoridade sobre outra obra ou pessoa. T1c e a admissão explícita de fundador retido usam a mesma autoridade regional. Mudar a preferência durante recuperação preserva ordem e carga. A interrupção pessoal mantém `entry.manual`, inclusive quando o fundador volta a ficar elegível.

**F03.** `_transition_seq`, `_pending_transition_seq` e `_order_revision` continuam vinculados à ordem. `order_finished` e `order_interruption_cause_committed` mantêm a correlação B2-R2. Contexto escrito sob autoridade vigente, revisão igual no mero ajuste de preferência, mesmo desfecho na conclusão síncrona e física. O timer é lazy, one-shot, pausável, com token e verificação de ordem, preferência, ciclo de vida e aptidão.

## Evidência econômica e resultados iniciais

As primeiras provas RED confirmaram, no código-base, atribuição a fundador ocioso por autorização global e espera criada após movimento sem adesão individual. RED em `00_red.log` saiu 1 com 2/2 testes falhando pelas asserções esperadas. A primeira GREEN `01_green_core.log` saiu 0 com 2/2 e 13 asserções. As passadas intermediárias de recuperação preservam a reprodução do problema de ordenação entre término da construção e despacho diferido e a prova pareada após a correção. As regressões de setup e as tentativas de validação rejeitadas permanecem no mesmo diretório.

Os eventos `B5_ECONOMY` contêm snapshots por unidade, ordem, revisão, origem, região, categoria, pesos, quantidades e proveniência, além de fonte e vaga quando aplicável. Os cenários de obra registram canteiro, trânsito, cancelamento e interrupção manual. A equivalência é verificada no momento de alternância do interruptor, na interrupção e na admissão de entrega. Em transações genuínas, a verificação inclui lotes e recibos após o movimento. A prova de teardown recusou saída com custódia e repetiu após a resolução legítima. [Evidências e manifesto](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_NUCLEO/MANIFEST_SHA256.txt>)

## Matriz de cobertura

Os IDs seguem a seção 11 da B5.0. O resultado de cada linha se aplica às variantes descritas na mesma linha. Variantes completas de UI, perfis gráficos e investigações adversariais adicionais ficam para seus incrementos autorizados.

| ID | Resultado focal | Variantes exercitadas |
| --- | --- | --- |
| B5-P01 | PASS | MainScene no padrão desligado, autorização sem atribuição aos fundadores e nenhum timer no início. |
| B5-P02 | PASS | Morador com trabalho comunitário e tentativa de movimento/preferência recusada. Suíte B1 complementa a inspeção dos dois moradores. |
| B5-P03 | PASS | Criança fundadora com alimento e sem madeira, bebê recusado e matriz de permissões anterior preservada. A nova prova de preferência percorre criança e bebê. |
| B5-P04 | PASS | Chamadas com definição inválida e nula recusadas. Alteração de identidade incompatível com carga existente protegida. |
| B5-P05 | PASS | Mesmo recurso de definição em duas Units, mudança individual, pedido repetido e revisão inalterada. |
| B5-C01 | PASS | Coleta com autorização e vaga reais, toggle em callback de extração e invariância da instância/revisão. |
| B5-C02 | PASS | Transporte detectado em runtime, com ordem, revisão e snapshot preservados pelo toggle. |
| B5-C03 | PASS | Descarga real com sinal de estoque, toggle e snapshot invariável na fronteira. |
| B5-C04 | PASS | Suprimento e custódia reais, canteiro atual conclui desligado e segundo canteiro fica sem ordem. |
| B5-C05 | PASS | Esgotamento natural e descarga física de uma fonte, seguidos por próxima fonte autorizada. |
| B5-C06 | PASS | Ociosidade após esgotamento e durante vaga legitimamente ocupada. A liberação real da vaga permite continuidade sem novo modo de controle. |
| B5-C07 | PASS | Nova autorização depois de esgotar a segunda fonte de outro grupo. |
| B5-C08 | PASS | Cancelamento parcial, cancelamento da última fonte e autorização posterior sem reativar contexto extinto. |
| B5-O01 | PASS | OFF no destino sem timer. A variante com carga real preserva os lotes e libera a vaga. |
| B5-O02 | PASS | ON com chegada real e tempo padrão. A suíte B3-R1 comprova retorno à mesma tarefa elegível com intervalo técnico. |
| B5-O03 | PASS | Suítes B3 e B3-R1 cobrem movimento sucessor e espera antiga. |
| B5-O04 | PASS | Recusas reais, recusa tardia e causa comprometida em B2-R2 e R2.5. A prova B5 inclui recusa durante extração protegida. |
| B5-O05 | PASS | Falha síncrona anterior ao movimento e falha de movimento já iniciado, OFF e ON. |
| B5-O06 | PASS | Coleta pessoal de madeira e pedra, construção, entrega física com contexto e entrega física sem contexto. A variante de alimento passa pelas suítes de permissões e coleta existentes. |
| B5-O07 | PASS | Formação e ordem de morador não consumida em B1 e troca individual em B5. |
| B5-T01 | PASS | Ausência de espera no movimento. Conclusões síncrona e física, timer de 10 s e expiração natural ao fim do intervalo simulado. |
| B5-T02 | PASS | Alterar preferência antes de chegada real, sem armar tempo durante deslocamento. Cobertura focal prioriza OFF → ON durante movimento. |
| B5-T03 | PASS | Desligar em espera, reativar ocioso, sem novo timer. |
| B5-T04 | PASS | Pausa testada no timer B5 e no fluxo B3 com intervalo técnico. |
| B5-T05 | PASS | Callback obsoleto e remoção/teardown, em conjunto com B3. |
| B5-T06 | PASS | Definição nula durante espera B5, mudanças de casa/idade nas provas B3. |
| B5-E01 | PASS | Lotes individuais antes/depois da interrupção, incluindo peso real, vaga, geração e dono. |
| B5-E02 | PASS | Callback de transferência com tentativa recusada, invariância durante toggle e regressão de retirada/transação. |
| B5-E03 | PASS | T1a com preferência ligada e retenção desligada em registro real, sem mutar custódia. |
| B5-E04 | PASS | T1b automático do próprio canteiro desligado com prova exata de ordem e revisão. |
| B5-E05 | PASS | Explícito autorizado durante espera em B3 e durante retenção em B5, com falsa admissão rejeitada por contrato F02. |
| B5-E06 | PASS | Interrupção de recuperação, verificação de `entry.manual` e recusa de retomada automática após alternância. |
| B5-E07 | PASS | Recusa de teardown com materiais pendentes, resolução autorizada e novo encerramento. |
| B5-D01 | PASS | Tarefa fica pendente com fundadores retidos. Precedência de exclusão legítima e inaptidão estrutural preservada pelas provas B3. |
| B5-D02 | PASS | Categoria final cancelada permanece encerrada na nova autorização. Bloqueio e reautorização real cobertos em B3/B3-R1 e OPT-4A. |
| B5-D03 | PASS | Toggle antes de instalar lease e callback depois da assunção, com ordem preservada, correlação e lease drenado. |
| B5-D04 | PASS | Callback de espera torna a unidade elegível no próximo despacho. OPT-2 cobre invalidações reentrantes históricas, incluindo aptidão e disponibilidade. |
| B5-D05 | PASS | Coalescência de OPT-1, eventos de fora da atribuição e duas expirações simultâneas. |
| B5-D06 | PASS | Histórico, FIFO, distância, leases e consulta da HUD sob carga em OPT-2 a OPT-4A. |
| B5-U01–U05, B5-N01 | PENDENTE | Reservados primariamente a B5.3 e B5.4. A B5.1 executa smoke de compatibilidade, sem equivaler a aceite visual ou benchmark. |

## Reconciliação dos testes anteriores

| Mudança | Objetivo preservado |
| --- | --- |
| Preparação em MainScene nas suítes afetadas R-03A, B1–B3 e OPT-1–4A, além da fixture unitária B2 | Habilitação explícita dos fundadores nas provas que já pressupunham trabalho disponível. A nova suíte mantém o padrão desligado sem alterar o setup. |
| Restauração de aptidão nas variantes B2-R2/B3 e criança apta na prova de precedência | Reaplicar a preferência após a perda de aptidão ou troca de identidade. Mantém as provas de causação, recusa tardia, timer e classificação estrutural. |
| Padrão do timer nas suítes unitária B3 e calibração B4 | Expectativa muda por D-05 R2 para 10 s. Os testes técnicos de 3, 8, 15 e duração zero continuam quando aplicáveis. |
| OPT-3 T10 | O lease passa pela instalação real da Unit antes do commit. As asserções de abort, commit e revoke e a identidade dos índices sob H acumulado continuam exercitadas. |
| Novo teste de integração B5.1 | Provas RED/GREEN e casos novos de preferência desligada, continuidade, custódia, reentrância e timer. |

Os 114 conjuntos, 841 testes, 40.389 asserções, 242 scripts e smoke 26/26 são dados históricos da B4-R2.5. A bateria integral segmentada e a aceitação humana pertencem às próximas etapas autorizadas. As provas OPT-1 a OPT-4A desta entrega são focais. Os casos de variabilidade gráfica de OPT2-R1-OBS04 e custo dos contadores de OPT-3 seguem com as limitações registradas na B4.

## Execuções finais e limites

| Execução | Suítes | Testes aprovados | Asserções | Exit |
| --- | ---: | ---: | ---: | ---: |
| Permissões, F01/F03 e causa comprometida | 6 | 28 | 935 | 0 |
| D-05, correlação, pausa e OPT-1 | 6 | 33 | 646 | 0 |
| OPT-2, OPT-3, OPT-4A e adversariais B4 | 4 | 49 | 4.489 | 0 |
| Matriz focal B5.1 | 1 | 14 | 275 | 0 |
| Recuperação, custódia, retirada reservada e teardown | 6 | 48 | 1.430 | 0 |
| R-03A, quatro suítes verdes da primeira rodada | 4 | 59 | 2.327 | 1 |
| R-03A, três suítes repetidas após ajuste de setup | 3 | 40 | 1.275 | 0 |
| Rechecagem dirigida do lease | 1 | 1 | 45 | 0 |

No recorte selecionado, **271/271 testes em 30 suítes distintas**, somando 11.377 asserções. A verificação dirigida de limpeza do lease e a última repetição de região e retomada ficam fora do total para evitar dupla contagem. A repetição de região e retomada passou em 30/30 testes de duas suítes, com 453 asserções. A última repetição de cancelamento reentrante passou em 46/46 testes de quatro suítes, com 1.091 asserções. Os eventos de materiais dessa execução compõem o arquivo de snapshots, acrescido do teste dirigido de reserva de estoque. Nesse caso, a reserva de 2 madeira e 6 pedra ficou igual ao alternar a preferência e foi baixada somente pelo cancelamento legítimo. A reexecução dirigida passou com 35 asserções. O exit 1 da primeira rodada R-03A veio das três suítes que ativavam a preferência antes de inserir seu viewport na árvore. A repetição moveu o opt-in para depois dessa inserção, sem alterar os resultados esperados.

Os comandos focais invocaram o runner canônico com seleção exata de suítes via `--suites=res://tests/…`. Os argumentos completos, códigos de saída, avisos e erros estão nos arquivos JSON pareados com cada log. Os testes iniciais RED/GREEN usaram `.\tools\run_tests.ps1 -Filter test_r_03b_b5_1_work_continuity`. As duas passagens gráficas usaram `.\tools\run_game.ps1 -Resolution <resolução> -QuitAfter 120 -FailOnWarnings` em 720p e 1080p, com exit 0 em ambas. O log gráfico confirmou GL Compatibility na Intel UHD Graphics 620. A abertura e o fechamento breve registram compatibilidade de cena. A coleta, o cancelamento, a pausa e a entrega foram exercitados separadamente pelas provas automatizadas com navegação e economia reais.

`.\tools\validate.ps1` terminou com exit 0, 243 scripts distintos, zero erros e zero avisos, incluindo o boot headless final da MainScene. As checagens isoladas do Board, do Dispatcher e da suíte B5.1 após os ajustes finais de revogação e cancelamento também saíram 0. [Validação estática](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_NUCLEO/logs/16_validate.log>)

[Resumo focal](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_NUCLEO/resumo_focal.json>) · [Snapshots econômicos](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_NUCLEO/snapshots_economicos.json>)

B4-A01 permanece **ABERTO E BLOQUEANTE**. B4-A02 conserva os custos residuais conhecidos. B4-A03 conserva a cobertura complementar anterior. B4-A04 conserva os instrumentos técnicos ainda necessários e B4-A05 mantém o resultado humano histórico da B4. OPT-4B permanece **ADIADA**, e R-03C permanece **BLOQUEADA**. Na B5.1 foram mantidas a interface, a construção legada e as regras de estoque e custódia. As provas automatizadas e o smoke medem compatibilidade técnica da candidata. Nenhum cenário humano novo está homologado.

Próximo incremento recomendável, após auditoria e autorização expressa, é B5.2 com ampliação adversarial de callbacks combinados, reentrância transacional e corridas de encerramento, preservando as provas desta entrega. [Relatório histórico B4-R2.5](R_03B_B4_R2_5_relatorio_consolidacao.md)

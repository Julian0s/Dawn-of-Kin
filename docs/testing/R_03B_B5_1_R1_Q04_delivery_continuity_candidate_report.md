# Dawn of Kin — R-03B B5.1-R1 — Retomada comunitária após entrega pessoal

**R-03B B5.1-R1 — CANDIDATA TÉCNICA PUBLICADA PARA AUDITORIA.**

B5.1-A01 foi registrado pela auditoria independente como achado de criticidade alta, bloqueante para a homologação da B5.1. Esta revisão corrige o caso de Q04 B na MainScene e retorna à auditoria independente.

## Base da correção e rastreabilidade

A candidata auditada foi `3b6544d61674800c8b13a7378bd19a90535c51b0`, descendente da B5.0 homologada `d792c462dae7fe1daa5e5f9c55d1e303eca77aeb`, da consolidação B4-R2.5 `87d27be6df1ef8ff2843d80fe81f82b598aa9fd1` e da referência executável `9b30206b49547e1581b06037f673186d5235f043`. A publicação usa `feat/r-03b-founding-house-control-mode` em `C:\Projetos\Dawn_of_Kin_wt_r_03b`. O [comprovante Git](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/publicacao_verificada.json>) registra o SHA final, a igualdade local/remota e a lista completa de arquivos alterados.

| Referência protegida | SHA |
| --- | --- |
| `develop` | `94c718024359dc7ff8360949313969b3ceaf9776` |
| `main` | `25e0a20f1d6a2f10a9e059afe69759fbe263db4a` |
| `t1-complete` | `3dcbba9386cbbee70025b47f4254ef097688a6e1` |
| `t2-complete` | `049ba9c7714c9b90b5515ae6ac30a28830454773` |
| `t3-3-complete` | `c7947c9630c102a9d77603cac0bae68678247c95` |

O checkout principal tem alterações preexistentes em `project.godot` e no ZIP local de `assets/Bestiario/`. A verificação compara o status e os SHA-256 desses dois arquivos. [Comprovante anterior ao push](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/pre_publicacao.json>)

## Reprodução e causa confirmada

1. A MainScene carregou economia com proveniência, navegação, Board e Dispatcher reais. LeaderA iniciou desligado. A prova ligou o retorno para obter uma atribuição comunitária e o desligou novamente durante a coleta, antes da primeira extração.
2. A ordem comunitária retirou madeira de `wood_tree_01`. A entrega pessoal passou pelos checkpoints de admissão, encerrou aquela ordem e liberou a vaga. LeaderA percorreu a distância até o acampamento e entregou fisicamente 1 unidade, de peso 2, com lote `FREE_GATHERED` de geração 0. O recibo regional identifica o mesmo lote. A árvore continuou utilizável e autorizada.
3. Na candidata original, `order_finished` observou `NONE`, seguido de `order_interruption_cause_committed(PERSONAL_OTHER)` para a mesma ordem. O Dispatcher gravou o UID em `excluded_unit_ids`. O contexto permaneceu madeira. Na descarga, a elegibilidade retornou `manually_overridden` e a tarefa ficou sem nova atribuição. O RED saiu 1 com 3 asserções funcionais falhando em 71. Não houve erro de compilação, erro de execução do motor ou aviso nessa rodada.
4. Na correção, recebeu `PERSONAL_DELIVERY`, preservou o contexto e a autorização, e voltou a disputar a fonte. A mesma tarefa foi atribuída por despacho normal com outra instância de ordem, a nova revisão e a vaga real. A primeira rodada GREEN saiu 0, com 75 asserções. As provas finais reiteraram o caminho também com retorno ligado.

[RED canônico](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/logs/02_red.log>) · [Fixture RED para a base auditada](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/fixture_red.patch>) · [GREEN pareado](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/logs/03_green.log>) · [Snapshots e sequência de eventos](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/snapshots_e_eventos.json>)

## Decisão e consumidores

A solução acrescenta `PERSONAL_DELIVERY = 5` em `UnitOrder.InterruptionCause`, mantendo os valores 0 a 4. A causa é calculada pelo tipo da ordem pessoal no commit já existente de admissão. `PERSONAL_DELIVERY` descreve a interrupção pela entrega admitida. A execução e o sucesso da viagem seguem sendo resultados da própria ordem de entrega. `PERSONAL_OTHER` continua representando o redirecionamento produtivo e mantém a exclusão individual.

Reutilizar `PERSONAL_MOVE` misturaria a entrega física com reposicionamento e seu diagnóstico `personal_move_interrupted`. Classificar em `order_finished` pela referência corrente perderia o tipo efetivo quando a ordem corrente está vazia ou é substituída por outro callback. Limpar uma exclusão depois da descarga também apagaria bloqueios legítimos. A causa específica usa o evento comprometido e a correlação por ordem, onde o tipo do sucessor admitido está disponível.

A descrição histórica de D03-09 incluía entrega manual entre as sobreposições produtivas. Q04 B passou a preservar a continuidade da entrega. A cobertura histórica de redirecionamento produtivo permanece e foi reexecutada. A R1 acrescenta a variante de entrega com retomada física e prioridade normal. [Matriz histórica B3-R1](R_03B_B3_R1_focal_event_correlation_and_d03_coverage_candidate_report.md)

| Causa | Classificação no Dispatcher |
| --- | --- |
| `PERSONAL_DELIVERY` | Preserva autorização e exclusões preexistentes. A vaga volta ao fluxo comum e a elegibilidade é avaliada pelos mesmos critérios. |
| `PERSONAL_OTHER` | Registra exclusão individual por redirecionamento produtivo. |
| `PERSONAL_MOVE` | Preserva autorização com o diagnóstico de reposicionamento já vigente. |
| `ADMIN_CANCEL` | Registra exclusão quando genuinamente excludente. Preserva as exceções estruturais e cooperativas. |
| `SYSTEM_RECOVERY` | Preserva a admissão econômica sob F02, sem exclusão manual. |
| `NONE` | Sinaliza causa pendente quando a interrupção ainda aguarda commit. |

A auditoria dos consumidores no código local encontrou a classificação e a correlação no Dispatcher e a checagem terminal da MainScene, que distingue `NONE` de uma causa comprometida. A guarda de escrita única da `UnitOrder`, os dois sinais, a validação por ordem, os epochs de autorização, os checkpoints e a revisão do sucessor seguem no mesmo caminho. O teste adversarial confirma recusa antes da admissão, recusa no segundo checkpoint e dois sentidos de sucessão por callback. Tentativas obsoletas de reescrever a causa ou reemitir os eventos preservaram o registro original e deixaram zero correlações pendentes.

O diff de produção se limita à classificação F03. A regressão inclui as admissões T1a, T1b e T1c, o registro de custódia e `entry.manual`, a transferência de proveniência, D-05 e o cache de elegibilidade. A entrega em teste usou materiais livres, com identidade do portador e origem rastreadas, chegada física, estoque inicialmente sem crédito e reserva de estoque constante. A mudança usa a mesma solicitação coalescida de despacho. O teste registrou no máximo um agendamento diferido durante a substituição, com as provas de OPT-1 e OPT-2 exercitando os caminhos históricos.

## Arquivos

| Arquivo | Alteração |
| --- | --- |
| [unit_order.gd](../../src/units/orders/unit_order.gd) | Acrescenta a causa específica com valor estável. |
| [unit.gd](../../src/units/unit.gd) | Identifica `DeliverToCampOrder` de origem pessoal no classificador do commit F03. |
| [community_task_dispatcher.gd](../../src/rts/community_task_dispatcher.gd) | Trata a entrega como interrupção sem nova exclusão. |
| [test_r_03b_b5_1_work_continuity.gd](../../tests/integration/test_r_03b_b5_1_work_continuity.gd) | Acrescenta as provas R1 na fixture MainScene existente e conserva os testes anteriores, inclusive a prova de entrega após coleta pessoal. |
| Este relatório | Vincula B5.1-A01 aos testes e à publicação. |

## Matriz focal

| Caso | Resultado | Evidência exercitada |
| --- | --- | --- |
| R1-T01 | PASS | Retorno desligado antes da extração, entrega física, elegibilidade e retomada da mesma tarefa com autorização original. |
| R1-T02 | PASS | Retorno ligado, nova atribuição e ausência de timer de movimento. |
| R1-T03 | PASS | Outro trabalhador esgota a árvore durante a entrega. LeaderA assume outro grupo de madeira e a tarefa antiga termina após a descarga final do outro trabalhador, que então recebe um movimento pessoal para isolar a prova. |
| R1-T04 | PASS | Movimento pessoal limpa o contexto com carga legítima. A entrega posterior não cria contexto ou trabalho automático. |
| R1-T05 | PASS | Coleta pessoal de pedra aplica `PERSONAL_OTHER` e exclusão na tarefa de madeira, mantendo o novo contexto. |
| R1-T06 | PASS | Dois cancelamentos administrativos reais preservam a exclusão de cada trabalhador. |
| R1-T07 | PASS | Cancelar a última autorização durante a entrega mantém a entrega, encerra o contexto e impede ressurreição da tarefa. |
| R1-T08 | PASS | O bloqueio e as duas exclusões sobrevivem à entrega. O comando explícito de reautorização muda o epoch e libera o despacho. |
| R1-T09 | PASS | Ordem recusada durante extração sob trava real, com snapshot, vaga, revisão, autorização e ausência de causa preservados. |
| R1-T10 | PASS | Trava introduzida pelo callback terminal recusa a entrega no checkpoint final, compromete `ADMIN_CANCEL` e conserva a carga. |
| R1-T11 | PASS | Entrega preterida por coleta e coleta preterida por entrega em callbacks adversariais. Revisão, ordem, contexto e causa seguem o sucessor. |
| R1-T12 | PASS | `order_finished` → causa comprometida para a mesma ordem. As duas variantes reentrantes mantêm emissão única e imutabilidade. |
| R1-T13 | PASS | Os dois fundadores estão elegíveis na descarga. O mais próximo assume a tarefa original no grupo mais antigo. LeaderA obtém outra vaga, sem prioridade particular. |
| R1-T14 | PASS | Snapshots antes do cancelamento, em trânsito e na descarga, com igualdade do lote, geração, peso, origem, região, destino e crédito no estoque. |

## Execução e limites

| Execução final | Suítes | Testes aprovados | Asserções | Exit |
| --- | ---: | ---: | ---: | ---: |
| [B5.1 original e matriz nova R1](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/logs/14_b51_e_matriz_r1_final.log>) | 1 | 26 | 762 | 0 |
| [B1, B2, B2-R1/R2/R3 e autoridade F03](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/logs/07_f03_autoridade.log>) | 6 | 23 | 859 | 0 |
| [B3/B3-R1, D-05, OPT-1 e OPT-2](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/logs/08_d05_e_otimizacoes.log>) | 7 | 54 | 989 | 0 |
| [R-03A, exclusões, reautorização, cancelamento e conservação regional](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/logs/09_exclusao_r03a.log>) | 5 | 68 | 2937 | 0 |
| [Recuperação, custódia, entrega seletiva e coleta com proveniência](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/logs/10_economia.log>) | 5 | 30 | 2866 | 0 |
| **Total sem duplicação** | **24** | **201** | **8413** | **0** |

A suíte B5.1, com as adições da R1, executou 14 testes preexistentes e 12 testes novos para R1-T01 a R1-T14. Os grupos usaram o runner canônico com seleções exatas de suítes via `--suites`. O RED e o GREEN também usaram `--filter=test_r1_t01`. O índice de resultados guarda as linhas de comando completas, a lista de suítes, asserções e códigos de saída.

`.\tools\validate.ps1` saiu 0, com 243 scripts distintos e zero erros e avisos. A MainScene também passou no boot headless do validador. [Validação estática](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/logs/06_validate.log>)

A MainScene abriu e fechou em 1280×720 e 1920×1080 na Godot 4.7.2 estável, GL Compatibility e Intel UHD 620. Cada passagem usou `-QuitAfter 120 -FailOnWarnings` e saiu 0. [Smoke 720p](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/logs/12_smoke_1280x720.log>) · [Smoke 1080p](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/logs/12_smoke_1920x1080.log>)

A regressão integral de 841 testes, a campanha comparativa pesada, a interface e o aceite humano pertencem a outras etapas. Os 271 testes, 30 suítes e 11.377 asserções reportados na B5.1 são históricos e separados dos números desta revisão. Os logs intermediários preservam a calibragem da captura do alvo de entrega ainda em trânsito, a troca de uma asserção inexistente no framework e os ajustes da prova T03 para aguardar a descarga final do trabalhador que esgotou a fonte e retê-lo por uma ordem pessoal após essa descarga. A concorrência é exercitada separadamente em T13. O alvo de navegação é limpo ao término por design. A tarefa esgotada pode continuar ativa enquanto o trabalhador despacha a carga final.

B5.1-A01 fica disponível para reauditoria após a correção técnica. **B4-A01 permanece ABERTO E BLOQUEANTE. OPT-4B permanece ADIADA. B5.2 e R-03C permanecem BLOQUEADAS.** A auditoria, a homologação pelo proprietário e qualquer integração são etapas distintas desta publicação.

[Índice de resultados e comandos](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/resumo_focal.json>) · [Manifesto SHA-256](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_1_R1_Q04/MANIFEST_SHA256.txt>)

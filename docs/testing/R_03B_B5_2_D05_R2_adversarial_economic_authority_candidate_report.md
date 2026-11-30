# Dawn of Kin — R-03B B5.2 — Segurança econômica, autoridade e reentrância

**R-03B B5.2 — CANDIDATA TÉCNICA PUBLICADA PARA AUDITORIA.**

A autorização do proprietário homologou **B5.1 e B5.1-R1** no commit `b323368b5eb02de02f762990c5d7e05667920403` e encerrou **B5.1-A01**. A B5.2 adiciona provas adversariais e corrige três defeitos demonstrados na base homologada. D-05 R2 e Q01–Q07 regem os resultados esperados. [Decisões D-05 R2](../architecture/R_03B_B5_1_D05_R2_authority_and_continuity.md) · [Relatório da B5.1-R1](R_03B_B5_1_R1_Q04_delivery_continuity_candidate_report.md)

## Referências e escopo

| Referência | SHA |
| --- | --- |
| Base homologada B5.1-R1 | `b323368b5eb02de02f762990c5d7e05667920403` |
| B5.1 original | `3b6544d61674800c8b13a7378bd19a90535c51b0` |
| B5.0 homologada | `d792c462dae7fe1daa5e5f9c55d1e303eca77aeb` |
| B4-R2.5 documental | `87d27be6df1ef8ff2843d80fe81f82b598aa9fd1` |
| Executável B4-R2.5 | `9b30206b49547e1581b06037f673186d5235f043` |
| `develop` | `94c718024359dc7ff8360949313969b3ceaf9776` |
| `main` | `25e0a20f1d6a2f10a9e059afe69759fbe263db4a` |
| `t1-complete` | `3dcbba9386cbbee70025b47f4254ef097688a6e1` |
| `t2-complete` | `049ba9c7714c9b90b5515ae6ac30a28830454773` |
| `t3-3-complete` | `c7947c9630c102a9d77603cac0bae68678247c95` |

Branch `feat/r-03b-founding-house-control-mode`, no worktree `C:/Projetos/Dawn_of_Kin_wt_r_03b`. O SHA final da entrega, a igualdade local/remota e o status dos checkouts são registrados no comprovante pós-publicação. O inventário também compara o projeto e o ZIP preexistentes no checkout principal, além dos manifestos e dos 102 artefatos anteriores. [Estado inicial](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/estado_inicial.txt>) · [Comprovante Git da publicação](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/publicacao_verificada.json>)

## Análise inicial de lacunas

A análise cruzou a [matriz B5.0 §11 e o recorte §14](../architecture/R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md), a [cobertura B5.1](R_03B_B5_1_D05_R2_nucleo_candidate_report.md), R1-T01–T14 e o código dos testes. O protocolo de criticidade segue [B0 §27](../architecture/R_03B_B0_founding_house_control_mode_PLAN.md#27-critérios-de-aceite-por-criticidade).

| Cobertura anterior | Recorte inicial e ação da B5.2 |
| --- | --- |
| Completa | ADV-01, ADV-02 e ADV-18 já tinham provas diretas de lease e continuidade. Reexecutadas em conjunto com a suíte B5.1/R1. |
| Parcial | ADV-03–06 e ADV-20/21 tinham transições e callbacks, mas deixavam combinações com mudança de preferência. Foram acrescentadas provas adversariais nos sinais efetivos. |
| Parcial | ADV-08/09/13–16/19/23/24 tinham carga, recuperação, região ou teardown em recortes separados. A ampliação combina estado individual, registro real e interferência síncrona ou diferida. |
| Indireta | ADV-10/11: revisão obsoleta, instância e domínio eram verificados nos contratos econômicos históricos. Faltava demonstrar ordem ou visual mudando entre o commit do cancelamento e a recuperação. |
| Ausente | ADV-07, ADV-12 com sucessor anterior ao listener, ADV-17 com nova coleta da mesma categoria e ADV-22 com mudanças opostas simultâneas. As provas foram escritas especificamente para essas combinações. |
| Reservada a outra etapa | B5-U01–U05, B5-N01, campanha de desempenho e aceite humano. |

Foram examinados `Unit`, `UnitControlState`, `UnitControlPermissions`, `CharacterDefinition`, as ordens `UnitOrder`, `MoveOrder`, `GatherResourceOrder`, `DeliverToCampOrder`, `ConstructOrder` e `RecoveryOrder`. A auditoria percorreu `CommunityTaskDispatcher`, `CommunityWorkBoard`, `WorkTask`, `CommandController`, `CancellationRecoveryDispatcher`, `SiteCancellationTransaction`, `CancellationRecoveryTransaction`, `ReservedWithdrawalCoordinator`, `UnitCarryLoad`, `CarryProvenanceLedger` e a `MainScene`. As referências de comportamento incluem [B2-R2](R_03B_B2_R2_committed_cause_and_terminal_teardown_candidate_report.md), [B2-R3](R_03B_B2_R3_terminal_teardown_failure_guard_candidate_report.md), [B3-R1](R_03B_B3_R1_focal_event_correlation_and_d03_coverage_candidate_report.md) e [B4-R2.5](R_03B_B4_R2_5_relatorio_consolidacao.md).

## Reprodução RED e correções focais

| Achado nesta rodada | Causa confirmada | Correção e prova |
| --- | --- | --- |
| Retry após sucessão pessoal, ADV-12 | Um callback anterior admitiu movimento síncrono e deixou a unidade disponível. O listener terminal regravou a revisão do registro com a do sucessor. A notificação de estoque enfileirou a recuperação mesmo sem flag de retry técnico. | O registro mantém a revisão da admissão. O evento seguro enfileira somente falhas técnicas reais, sem intervenção manual. A variante positiva retoma o mesmo registro enquanto OFF. O evento antigo deixa revisão e custódia do sucessor íntegras. |
| Cancelamento final com contexto novo, ADV-17 | A comparação tardia por categoria e região alcançava uma coleta pessoal de madeira iniciada durante `task_closed`. O cancelamento antigo limpava o contexto da ordem nova. | A atividade registra a revisão da ordem produtiva admitida. O Dispatcher captura, antes dos callbacks, as revisões preexistentes da categoria em cancelamento. A decisão final consulta tarefas ativas e encerra somente as continuidades daquela captura que ainda correspondem. Uma nova ordem da mesma categoria registra nova revisão sem publicar uma mudança de preferência redundante. |
| Handoff para visual incompatível, ADV-11 | A validação ativa aceitava o estado cancelado e o ID nominal. A prova exata de T1b já existia para o caminho diferido, mas a ordem de construção ativa podia passar pela guarda nominal. | A admissão ativa usa a mesma identidade de visual, mundo, geração e canteiro do registro. O vínculo é revalidado nos checkpoints F03 antes da instalação da recuperação. |

O RED combinado foi executado com os arquivos de produção da ponta homologada verificados por `git diff --exit-code -- src`. O teste não modificou custos, regras de estoque ou registros para simular o defeito. A referência visual estrangeira e a mudança tardia da geração são injeções adversariais identificadas. A ausência de navegação foi induzida apenas na ordem de recuperação, que chegou ao estado terminal pelos passos reais de retry. A perda de contexto foi reproduzida com ordem, janela de sinais e coleta reais. [RED na base homologada](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/logs/20_red_sem_vazamento.log>) · [GREEN pareado](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/logs/18_provas_novas.log>)

## Arquivos alterados

| Arquivo | Mudança |
| --- | --- |
| [community_task_dispatcher.gd](../../src/rts/community_task_dispatcher.gd) | Captura a revisão da continuidade anterior e reconcilia somente a autoridade válida, com tarefas ativas. |
| [unit.gd](../../src/units/unit.gd) | Associa continuidade à ordem produtiva admitida e aplica a identidade exata do handoff de construção. |
| [cancellation_recovery_dispatcher.gd](../../src/units/cancellation_recovery_dispatcher.gd) | Mantém revisão da admissão no retry e usa a prova T1b exata também no caminho ativo. |
| [test_r_03b_b5_1_work_continuity.gd](../../tests/integration/test_r_03b_b5_1_work_continuity.gd) | Amplia a fixture existente de MainScene para reusar comandos reais, navegação, economia, lease e despacho. |
| Este relatório | Registra a reconstrução de cobertura, correções, evidências e o estado de auditoria. |

## Matriz adversarial

O estado por ID refere-se ao invariante e às variantes listadas. Um cenário histórico pode contribuir quando o setup oferece a mesma autorização, ordem e fronteira de mutação.

| ID | Cobertura após validação | Prova e variantes |
| --- | --- | --- |
| ADV-01 | Completa | B5 D03 já muda a preferência depois da criação do lease e antes da instalação. A recusa verifica ausência de ordem, vaga, alteração de revisão e órfãos. ADV-22 complementa a leitura antes do lease. |
| ADV-02 | Completa | B5 D03 muda a preferência em state_changed depois que a Unit assume a ordem, antes do commit. O Board registra a ordem e a revisão esperadas e mantém a vaga. |
| ADV-03 | Completa | Novo ADV-03 combina task_updated, desligamento e sucessor via task_assigned. Verifica revisão, cancelamento da atribuição, vaga, feedback e correlação. |
| ADV-04 | Completa | Novo ADV-04 usa MoveOrder síncrona e desliga em control_mode_changed. B1-A04 reexecuta os resultados síncronos comunitários e o efeito sobre a conclusão do lease. |
| ADV-05 | Completa | Novo ADV-05 alterna em order_finished e order_interruption_cause_committed, com identidade e causa comprovadas por evento. |
| ADV-06 | Completa | Novo ADV-06 faz entrega admitida vencer movimento solicitado e mantém o mesmo lote até o recibo e a retomada. R1-T11/T12 exercitam a sucessão em ambos os sentidos e a escrita única. |
| ADV-07 | Completa | Novo ADV-07 instala a definição mais recente em capacity_changed e verifica capacidade, evento consolidado e ordem efetiva. |
| ADV-08 | Completa | Novo ADV-08 usa carga real de madeira durante mudança para criança, preserva o lote e rejeita troca de identidade com carga. B5 P03 cobre criança e bebê no controle individual. |
| ADV-09 | Completa | Duas novas variantes ADV-09 controlam a ordem temporal do tick da construção e do flush. A terminação anterior ao flush é o caminho físico normal de obra cancelada, com invalid_site. |
| ADV-10 | Completa | Novo ADV-10 instala movimento legítimo de conclusão síncrona antes do flush. A prova anterior é descartada com custódia intacta. |
| ADV-11 | Completa | Dois mundos têm ID nominal, geração e cancel_id iguais. A referência visual estrangeira é recusada. A geração é alterada por injeção no checkpoint tardio. B1 E01 verifica registro inexistente e obra diferente em atividade. |
| ADV-12 | Completa | Novo ADV-12 compara failure por navegação induzida com e sem sucessor no primeiro callback. Usa estoque real para despertar e verifica revisão original, identidade, registro e conservação. |
| ADV-13 | Completa | Novo ADV-13 interrompe recuperação física por movimento e dispara estoque real após alternar preferência. entry.manual impede o retry. |
| ADV-14 | Completa | Novo ADV-14 admite o portador retido por via explícita, com lote e registro reais. O outro fundador mantém contexto de madeira e sua tentativa direta sem admissão é recusada. |
| ADV-15 | Completa | Novos ADV-09/15 e ADV-15 atuam sobre cancelamento comprometido e retirada reservada. Comparam callbacks de estoque e carga, recibo individual e rollback induzido antes da publicação. |
| ADV-16 | Completa | Novo ADV-16 cancela durante o transporte com madeira residual, preserva outras autorizações e registra autorização nova no callback task_closed. |
| ADV-17 | Completa | Novo ADV-17 comprova cancelamento final com task_closed que inicia coleta pessoal da mesma categoria. A ordem, o contexto novo, a vaga e o lote sobrevivem. |
| ADV-18 | Completa | Reexecutado B5 C05–C08 e R1-T03. O retorno desligado preserva a madeira após esgotamento natural e permite outro grupo autorizado. Os testes exercitam a descarga antes de encerrar a tarefa antiga. |
| ADV-19 | Completa | Novos ADV-11/19 e ADV-19 isolam economias e Boards reais em mundos próprios com nomes repetidos, recusando membro, lease e fonte cruzados. D0-A04 reexecuta conservação entre regiões. |
| ADV-20 | Completa | B5 T01/T06 cobre OFF → ON durante movimento. Novo ADV-20 cobre ON → OFF em movimento físico e desligamento reentrante ao publicar o término síncrono. B5 T01 reexecuta os 10 segundos simulados. |
| ADV-21 | Completa | Novo ADV-21 invoca timeout antigo após ordem e definição mais recentes, durante movimento e espera nova. B3 cobre remoção e desconexão do timer. |
| ADV-22 | Completa | Novo ADV-22 alterna dois candidatos em sentidos opostos no mesmo task_waiting e verifica atribuição no próprio flush, publicação deduplicada e convergência sem polling. |
| ADV-23 | Completa | Novo ADV-23 combina exclusão administrativa real, fundador retido e trabalhador estruturalmente apto com rota impossível. A tarefa aguarda e despacha quando o fundador fica apto. |
| ADV-24 | Completa | Novo ADV-24 recusa teardown com custódia e timer ativos, resolve a obrigação fisicamente e conclui com lease e flush diferido pendentes. Verifica remoção de autoridade, timer, correlações, lease e fila. |

## Evidência individual, autoridade e encerramento

- **Retirada reservada.** O portador começa com a reserva física da obra e recebe um lote `SITE_RESERVED`. Na publicação da retirada, o estoque e a carga veem o mesmo recibo, ordem e revisão. As ordens conflitantes são recusadas pela guarda real. O rollback induzido no registro de cancelamento conserva lote, reserva, estoque e vaga.
- **Recuperação.** Os recortes T1b registram canteiro, geração, mundo, região, revisão capturada e identidade da ordem. A custódia passa pela reclassificação econômica normal do lote. O transporte preserva a identidade e o saldo material até o recibo/depósito. A edição da preferência mantém `entry.manual` e o vínculo econômico. A habilitação ou continuidade de madeira sozinha jamais constitui admissão.
- **Despacho e F03.** A causa segue o sucessor efetivamente admitido em correlação por ordem. Os callbacks registram `NONE` na notificação terminal e a causa comprometida logo depois. A entrega preserva a regra homologada em B5.1-R1. Os eventos de Board fecham a tarefa antiga sem transferir autoridade para referências nominais ou apagar trabalho pessoal atual.
- **Teardown.** A recusa conserva custódia e timer. Depois da recuperação real, o cancelamento dos sinais e timers, a revogação do lease, o esvaziamento das correlações, a remoção da autoridade regional e a saída da cena foram verificados no fluxo controlado.
- **Otimizações.** OPT-1 e OPT-2 verificam convergência, despacho por evento e precedência. OPT-3 e OPT-4A reexecutam índices e consultas sob histórico. A correção revisita unidades e tarefas ativas somente no cancelamento explícito. A matriz separa contadores funcionais de desempenho gráfico.

[Snapshots econômicos e eventos](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/snapshots_e_eventos.json>) · [Comandos e resultados por suíte](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/resumo_focal.json>)

## Reconciliação dos 45 casos B5.0

| ID | Classificação | Fundamentação |
| --- | --- | --- |
| B5-P01 | Integralmente comprovado | B5 P01 inspeciona os dois fundadores, autorização sem ordem e ausência de timers. |
| B5-P02 | Comprovado nas variantes focais | B5 P02/P05 e B1 A03/A06 cobrem moradores reais e ordem recusada. O ensaio B5 com moradores usa pedra. |
| B5-P03 | Parcial | B5 cobre criança e bebê diretamente. ADV-21 cobre jovem em configuração e espera. A matriz completa de cônjuge e criança comum sob a nova preferência permanece parcial. |
| B5-P04 | Comprovado nas variantes focais | Nula, inválida e filiação foram exercitadas nos contratos Unit e B3. Projeção pública pertence à B5.3. |
| B5-P05 | Integralmente comprovado | B5 P05 prova independência de duas Units com o mesmo Resource e publicação idempotente. ADV-22 prova convergência real. |
| B5-C01 | Integralmente comprovado | B5 C01 e ADV-02 mantêm ordem, revisão, vaga e autorização no corte/coleta. |
| B5-C02 | Integralmente comprovado | B5 C02 observa o transporte físico e o mesmo lote. ADV-16 cobre cancelamento parcial durante transporte. |
| B5-C03 | Comprovado nas variantes focais | B5 C03 alterna na publicação real de estoque da descarga. R1 T14 e ADV-05/06 validam recibo e nenhum crédito antecipado. A variante de toggle em load_changed foi direta para retirada reservada, não para a descarga. |
| B5-C04 | Comprovado nas variantes focais | B5 C04 cobre obra com suprimento, retirada real e conclusão da obra atual. ADV-15 amplia a prova durante suprimento, sem repetir todas as variantes de montagem. |
| B5-C05 | Integralmente comprovado | B5 C05 e R1 T03 comprovam esgotamento, entrega física e atribuição em novo grupo. |
| B5-C06 | Comprovado nas variantes focais | B5 C06 combina vaga ocupada, tarefas incompatíveis e retomada. ADV-22 e OPT-1 verificam ausência de polling. |
| B5-C07 | Comprovado nas variantes focais | B5 C05/C08, R1 T08 e ADV-16 demonstram novas fontes, liberação de vaga e reautorização explícita em recortes distintos. |
| B5-C08 | Integralmente comprovado | B5 C08, R1 T07 e ADV-16/17 cobrem parcial e final, carga residual e sucessor no callback. |
| B5-O01 | Comprovado nas variantes focais | R1 T04 e B5 O01 validam ordem pessoal com lote real e ausência de timer. B4-R2.5 Stage2A reexecuta o caminho de jogo e cargo individual. |
| B5-O02 | Comprovado nas variantes focais | B5 T01 expira 10 s reais da simulação; B3-R1 exercita retorno à mesma fonte com intervalo técnico. A campanha HB5 ainda vai exercitar a combinação em partida. |
| B5-O03 | Integralmente comprovado | B3 e B3-R1 exercitam sucessores de movimento. ADV-21 protege a revisão subsequente do timeout antigo. |
| B5-O04 | Integralmente comprovado | R1 T09/T10 e B2-R2 cobrem recusa inicial, bloqueio econômico e recusa tardia irreversível. ADV-15 inclui guardas de transação reais. |
| B5-O05 | Comprovado nas variantes focais | B5 O05 distingue falha síncrona e movimento já iniciado, ligado e desligado. A matriz completa de congestionamento e trajetos parciais permanece focal. |
| B5-O06 | Comprovado nas variantes focais | B5/R1 cobrem madeira, pedra, obra e entrega pelas APIs existentes. A variante específica de comando pessoal de alimento em continuidade depende das provas anteriores de permissão e coleta. |
| B5-O07 | Comprovado nas variantes focais | B1 A04 verifica seleção mista e formação; B5 P05 prova independência das preferências dos membros da Casa. |
| B5-T01 | Integralmente comprovado | B5 T01 mede espera inicial de 10 s simulados e expiração. B5 T06 e ADV-04/20 exercitam conclusões física e síncrona. |
| B5-T02 | Integralmente comprovado | OFF → ON em B5 T01/T06 e ON → OFF durante trajeto real em ADV-20. Durante deslocamento o timer permanece inativo. |
| B5-T03 | Integralmente comprovado | B5 T03 invalida o timer ao desligar e disponibiliza imediatamente ao ligar no ócio. ADV-04/20 prova revogação por callback. |
| B5-T04 | Comprovado nas variantes focais | B5 e B3 verificam congelamento e retomada cooperativa. A permanência física de mais de 10 s reais em pausa não foi repetida como campanha de jogo. |
| B5-T05 | Integralmente comprovado | ADV-21, ADV-24 e B3 testam callback antigo, ordem nova, timer rearmado, remoção e desconexão. |
| B5-T06 | Comprovado nas variantes focais | Nula, filiação, bebê em espera e mudança válida sob trajetória real. Invalidez com espera já ativa permanece variante parcial. |
| B5-E01 | Integralmente comprovado | R1 T14, ADV-05/06 e ADV-17 verificam carga real, vaga e identidade da ordem/lote. |
| B5-E02 | Integralmente comprovado | ADV-15 verifica os observadores de estoque e carga da retirada protegida, recibo, reserva e rollback. C2 reexecuta todos os sinais e estágios de rollback. |
| B5-E03 | Integralmente comprovado | B5 E03 cobre retido e ligado, e B1 recuperação cobre morador. Os cenários usam registros legítimos. |
| B5-E04 | Integralmente comprovado | ADV-09–11 e B1 distinguem a origem da construção, revisão, visual, geração e domínio. |
| B5-E05 | Comprovado nas variantes focais | B3 T1c, B5 e ADV-14 validam autoridade explícita em espera e retenção. Gesto visual de aceitação permanece futuro. |
| B5-E06 | Integralmente comprovado | B5 E06 e ADV-13 exercitam interrupção real com carga, estoque e toggle. entry.manual sobrevive e o gesto explícito reconcilia. |
| B5-E07 | Integralmente comprovado | ADV-24 e B2-R3 exercitam custódia, timer, filas, recusa e reconciliação real antes do término. |
| B5-D01 | Integralmente comprovado | ADV-23 distingue retenção, exclusão legítima e falha de rota. A tarefa continua despachável pelo fundador que aderiu. |
| B5-D02 | Integralmente comprovado | R1 T06–08, ADV-16/17 e B3-R1 cobrem ativa, bloqueada, cancelada e reautorização expressa. |
| B5-D03 | Integralmente comprovado | B5 D03 cobre os dois lados do commit. ADV-03 e B2-R1/R2 verificam a sucessão legítima e a revogação real. |
| B5-D04 | Integralmente comprovado | ADV-22 executa nos dois sentidos em uma rodada, com elegibilidade imediata e coalescência. |
| B5-D05 | Integralmente comprovado | OPT1-T13 exercita duas expirações e ADV-03/22 combinam a publicação do estado com os eventos de atribuição. |
| B5-D06 | Comprovado nas variantes focais | OPT-2, OPT-3, OPT-4A e R1-T13 reexecutados com FIFO, distância, índices, histórico e consultas da HUD. Os contadores têm o limite de interpretação da B4. |
| B5-U01 | Reservado para B5.3 | Interação, apresentação ou aceite visual do futuro controle. O smoke verifica abertura da MainScene. |
| B5-U02 | Reservado para B5.3 | Interação, apresentação ou aceite visual do futuro controle. O smoke verifica abertura da MainScene. |
| B5-U03 | Reservado para B5.3 | Interação, apresentação ou aceite visual do futuro controle. O smoke verifica abertura da MainScene. |
| B5-U04 | Reservado para B5.3 | Interação, apresentação ou aceite visual do futuro controle. O smoke verifica abertura da MainScene. |
| B5-U05 | Reservado para B5.3 | Interação, apresentação ou aceite visual do futuro controle. O smoke verifica abertura da MainScene. |
| B5-N01 | Reservado para B5.4 | Séries comparativas e envelope gráfico sob CA conforme protocolo normativo. |

## Execução, limites e próximo incremento

| Execução final | Suítes | Testes aprovados | Asserções | Exit |
| --- | ---: | ---: | ---: | ---: |
| [Matriz B5.1/R1 e provas adversariais novas](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/logs/19_matriz_integrada_final.log>) | 1 | 45 | 1337 | 0 |
| [F01, F03, permissões, correlação e D-05](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/logs/10_autoridade_f01_f03.log>) | 12 | 45 | 1473 | 0 |
| [F02, retirada reservada, recuperação, A04 e recibos](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/logs/11_f02_economia.log>) | 6 | 44 | 2601 | 0 |
| [Cancelamento comunitário, mundo/região e conservação](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/logs/12_cancelamento_regiao.log>) | 4 | 33 | 2001 | 0 |
| [OPT-1, OPT-2, OPT-3 e OPT-4A](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/logs/13_otimizacoes.log>) | 4 | 61 | 4451 | 0 |
| **Total único** | **27** | **228** | **11863** | **0** |

Foram escritos 19 testes e reexecutados 209 testes preexistentes. A suíte da MainScene contém 26 testes B5.1/R1 reexecutados. A contagem da matriz integrada separa esses casos dos novos ADV.

O runner canônico usou `--suites` com caminhos exatos. O RED e o GREEN iniciais usaram `--filter=test_adv`. O RED definitivo na ponta homologada saiu 1 com 16/19 testes passando e três falhando, sem avisos nem erros do motor, em 569 asserções totais. O GREEN pareado saiu 0 com 19/19 e 575 asserções. As reexecuções, o RED e o GREEN pareados ficam fora dos totais únicos. [Comandos, códigos e suítes](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/resumo_focal.json>)

`.\tools\validate.ps1` saiu 0, com 243 scripts distintos e zero erros e avisos. O boot headless da MainScene passou. O smoke em 1280×720 e 1920×1080 na Godot 4.7.2 estável abriu e fechou brevemente em GL Compatibility na Intel UHD 620, com exit 0 em ambas. [Log estático](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/logs/16_validate.log>) · [Comandos de smoke](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/logs/17_smoke.json>)

As contagens da B5.1 (271 testes/30 suítes) e B5.1-R1 (201 testes/24 suítes) são históricas. A bateria integral e a campanha de p95 pertencem à B5.4. As falhas intermediárias de fixture, compilação e origem do sinal foram arquivadas com as repetições. A calibragem incluiu manter a fonte utilizável durante a rota, tornar o alvo espacialmente inelegível e desconectar o callback de capacidade que retinha o próprio recurso de teste. As duas execuções pareadas definitivas usam a fixture com essa desconexão.

A lista de candidatos, a avaliação espacial e a verificação posterior de lease seguem o fluxo real do Dispatcher. As provas injetam alterações em pontos observáveis, como `task_waiting`, mudança de estado e notificações do Board. Uma intercalação artificial em cada linha sem callback permaneceu fora do recorte. As durações curtas nos testes históricos são técnicas. O caso B5-T01 observa a expiração integral de 10 s de simulação.

**B5.1-A01 ENCERRADO pelo proprietário. B4-A01 ABERTO E BLOQUEANTE. OPT-4B ADIADA. B5.3 e R-03C BLOQUEADAS.** Continuam registradas B4-A02, as evidências B4-A03 e B4-A05, a pausa provisória B4-A04, a causa inconclusiva OPT2-R1-OBS04 e as ressalvas dos contadores OPT-3. A meta de referência continua p95 ≤ 16,7 ms em CA e zero quadros acima de 100 ms. [Pendências históricas](R_03B_B4_R2_5_relatorio_consolidacao.md#estado-de-cada-pendência)

Após a auditoria independente e autorização expressa, a entrada recomendada da B5.3 é ligar o controle individual às APIs de leitura e mudança de preferência e verificar vínculos, foco e click-through conforme B5-U01–U05. O aceite humano deve percorrer despacho, retenção, pausa e carga legítima na MainScene. O estado atual da candidata mantém `use_d2_2_hud=false`.

[Manifesto SHA-256](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_2_VALIDACAO_ADVERSARIAL/MANIFEST_SHA256.txt>)

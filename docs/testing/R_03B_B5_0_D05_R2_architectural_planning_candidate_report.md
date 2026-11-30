# Dawn of Kin — R-03B B5.0 — Relatório de auditoria documental
## Planejamento arquitetural da revisão D-05 R2

**R-03B B5.0 — CANDIDATA DOCUMENTAL PUBLICADA PARA AUDITORIA.** Data de referência 30/11/2026. Escopo documental autorizado pelo proprietário, após os testes humanos parciais B4-R2.5 e a aprovação conceitual da D-05 R2.

## 1. Base e estado conferidos

| Item | Referência |
| --- | --- |
| Repositório | `Julian0s/Dawn-of-Kin` |
| Branch da candidata | `feat/r-03b-founding-house-control-mode` |
| Worktree ativo | `C:/Projetos/Dawn_of_Kin_wt_r_03b`, limpo na entrada |
| SHA inicial local e remoto | `87d27be6df1ef8ff2843d80fe81f82b598aa9fd1` |
| Executável B4-R2.5, ancestral confirmado | `9b30206b49547e1581b06037f673186d5235f043` |
| `develop` local e remota | `94c718024359dc7ff8360949313969b3ceaf9776` |
| `main` local e remota | `25e0a20f1d6a2f10a9e059afe69759fbe263db4a` |
| `t1-complete` | `3dcbba9386cbbee70025b47f4254ef097688a6e1` |
| `t2-complete` | `049ba9c7714c9b90b5515ae6ac30a28830454773` |
| `t3-3-complete` | `c7947c9630c102a9d77603cac0bae68678247c95` |
| Checkout principal | `C:/Projetos/Dawn of Kin`, em `develop`, com `project.godot` modificado e ZIP preexistente em `assets/Bestiario/` |
| SHA-256 protegido de `project.godot` | `AEEFDA2810DA5C4EDFA9BF5F2A47A5841F8597238C8DAB4C2E202FAF70307613` |

O executável instalado retornou `4.7.2.stable.official.ed1daf0bf`. O inventário do Windows lista Intel UHD Graphics 620 e NVIDIA GeForce GTX 1060. O projeto declara GL Compatibility e Jolt. A B5.0 consultou a versão e a configuração sem iniciar a MainScene. [Configuração do projeto](../../project.godot#L115-L121)

O SHA documental final, o estado limpo após a publicação, os hashes dos dois documentos e as referências locais e remotas ficam no comprovante pós-push. O relatório referencia esse comprovante para vincular seu próprio commit ao SHA exato. [Comprovante Git da B5.0](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_0_PLANEJAMENTO/validacao_publicacao.json>)

## 2. Documentos consultados

| Grupo | Documentos e aplicação |
| --- | --- |
| Normas | [AGENTS.md](../../AGENTS.md), [GDD único v1.3](../Dawn_of_Kin_GDD.md), [Roadmap Mestre](../ROADMAP_MESTRE.md), [D2.2](../design/DAWN_OF_KIN_VISUAL_DESIGN_SYSTEM.md), [UI-1.0 R1](../architecture/UI_1_0_R1_INTEGRATION_PLAN.md), [R-02B](../architecture/R_02B_WORKSPACE_CONSOLIDATION_REPORT.md) e [limitações conhecidas](../KNOWN_ISSUES.md). D-01–D-13, refinamentos, P-REC-1–4 e D-ERR-1 B/D-ERR-2 C definem fronteiras de trabalho, construção, economia, HUD, persistência e progressão. |
| R-03A | [Plano D0](../architecture/R_03A_D0_community_work_experience_revision_PLAN.md), [fechamento homologado](../architecture/R_03A_COMMUNITY_WORK_CLOSEOUT_REPORT.md), [D2-R1](R_03A_D2_R1_adversarial_cancellation_candidate_report.md), [D3.2](R_03A_D3_2_tree_gather_orders_candidate_report.md) e [D4-R2](R_03A_D4_R2_algorithmic_equivalence_candidate_report.md). Preservação de carga, cancelamento por escopo, autorização de corte, HD3-06 e equivalência em lote. |
| R-03B B0 e B1 | [Plano B0](../architecture/R_03B_B0_founding_house_control_mode_PLAN.md), [B0](R_03B_B0_architectural_planning_candidate_report.md), [B0-R1](R_03B_B0_R1_architectural_reconciliation_candidate_report.md), [B0-R2](R_03B_B0_R2_focal_contract_closure_candidate_report.md), [B1](R_03B_B1_founding_house_permissions_candidate_report.md) e [B1-R1](R_03B_B1_R1_focal_authority_and_coverage_candidate_report.md). Permissões, autoridade e critérios B0 §24/26/27/28/29. |
| R-03B B2 e B3 | [B2](R_03B_B2_control_mode_and_order_authority_candidate_report.md), [B2-R1](R_03B_B2_R1_focal_lifecycle_and_authority_candidate_report.md), [B2-R2](R_03B_B2_R2_committed_cause_and_terminal_teardown_candidate_report.md), [B2-R3](R_03B_B2_R3_terminal_teardown_failure_guard_candidate_report.md), [B3](R_03B_B3_personal_wait_and_automatic_return_candidate_report.md) e [B3-R1](R_03B_B3_R1_focal_event_correlation_and_d03_coverage_candidate_report.md). Revalidar antes de comprometer causa, tratar eventos antigos e distinguir espera e bloqueio de reautorização. |
| B4 e consolidação | [B4](R_03B_B4_consolidation_benchmarks_and_human_acceptance_candidate_report.md), [B4-R2.5](R_03B_B4_R2_5_relatorio_consolidacao.md) e [protocolo humano B4](R_03B_B4_R2_5_protocolo_aceite_humano.md). Âncora das medições, testes, status e limitações. |
| Otimizações | [OPT-1](R_03B_B4_R2_1_OPT1_dispatcher_coalescing_candidate_report.md), [OPT-2](R_03B_B4_R2_2_OPT2_structural_eligibility_cache_candidate_report.md), [OPT-2 R1](R_03B_B4_R2_2_R1_opt2_revision_and_ac_benchmarks_report.md), [OPT-3](R_03B_B4_R2_3_OPT3_active_task_indexing_candidate_report.md), [OPT-3 R1](R_03B_B4_R2_3_R1_opt3_validation_revision_report.md) e [OPT-4A](R_03B_B4_R2_4_OPT4_hud_refresh_candidate_report.md). Coalescência, cache efêmero, H acumulado e refresh da HUD. |

## 3. Código auditado e achados

A especificação contém mapa de arquivos e linhas, incluindo todas as entradas da Unit e pontos de fechamento, além de _cache_, permissões, cut authorization, custódia e teardown. Os caminhos auditados incluem `unit.gd`, `unit_control_state.gd`, `unit_control_permissions.gd`, `character_definition.gd`, `command_controller.gd`, controllers de entrada, `community_task_dispatcher.gd`, `community_work_board.gd`, `work_task.gd`, `UnitOrder`, `MoveOrder`, `GatherResourceOrder`, `ConstructOrder`, `DeliverToCampOrder`, `RecoveryOrder`, `cancellation_recovery_dispatcher.gd`, transações, ledger/carga, `main.gd`/`main.tscn`, `selected_unit_panel.gd`/`.tscn`, `hud_formatter.gd`, `ResourceHud` e pausa cooperativa. [Mapa de código e transições](../architecture/R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md#2-arquitetura-observada-na-base)

1. O fim de uma ordem pode ocorrer no próprio `start` ou durante física. Hoje o caminho comum volta a `COMMUNITY_FREE`. O modo comunica autoridade, estando também implicado em admissão de recuperação. Usá-lo sozinho como disponibilidade abriria retomadas indevidas. [Conclusão](../../src/units/unit.gd#L746-L779) · [Instalação](../../src/units/unit.gd#L978-L1046)
2. A ordem de coleta pode repetir o ciclo na mesma fonte e entregar antes de terminar. Após essa instância, outra tarefa exige autoridade do Board. O clique direito numa fonte usa ordem pessoal e autorização de corte própria para madeira. Autorizar pela barra comunitária tem outro caminho. O fluxo legado de obras carece de categoria de despacho de novas construções. [Coleta](../../src/units/orders/gather_resource_order.gd#L930-L958) · [Comando pessoal](../../src/rts/command_controller.gd#L312-L379) · [Tipos ativos](../../src/rts/work_task.gd#L5-L18)
3. Um contexto de atividade mudável por callback precisa ser lido ao vivo antes das admissões. Na instalação, distinguir preferência alterada antes da execução de preferência alterada quando a ordem já está assumida. A primeira pode impedir a admissão e a segunda deve preservar a atividade. Revalidações de ordem e lease mantêm os contratos B2-R2/B3-R1, inclusive eventos em ordem e causa imutável. [Revalidação](../../src/units/unit.gd#L923-L1046) · [Commit e abort](../../src/rts/community_task_dispatcher.gd#L1165-L1245)
4. Alterar definição para valor nulo atualmente retorna antes de `_sync_definition`. Um futuro card com preferência precisará ser atualizado também nesse caminho, sem depender de `control_mode_changed` nem ampliar a autoridade da HUD. Os dois resets de filtro da interface legada também precisam ser considerados para evitar click-through. [Definição](../../src/units/unit.gd#L24-L35) · [ResourceHud](../../src/ui/resource_hud.gd#L11-L18) · [Card](../../src/ui/selected_unit_panel.gd#L47-L51)
5. A recuperação por cancelamento da própria obra e a convocação de unidade ociosa passam por admissões distintas. O interruptor isolado não afeta transações ou registros. O risco é admitir recuperação automática nova por interpretar toda ociosidade como consentimento para sair do destino. A suspensão de uma convocação deve conservar a prova de custódia e preservar a resolução explícita. [Admissões Unit](../../src/units/unit.gd#L594-L687) · [Recuperação regional](../../src/units/cancellation_recovery_dispatcher.gd#L99-L205)

## 4. Recomendação e condições

A alternativa recomendada preserva os quatro modos. A Unit guarda a preferência e o contexto mínimo que permite à coleta continuar. Com retorno desligado, disponibilidade efetiva vem da compatibilidade com a atividade em continuidade. Após uma ordem pessoal legítima que retira o fundador da atividade, o fundador ocioso sem contexto permanece no destino. O modelo evita efeitos de um booleano global sobre as ordens, um quinto modo sem ganho de autoridade e uma fila paralela de trabalho. FIFO, distância, reserva, lease, autorizações, idade, identidade regional, revisão de ordem e custódia preservam seus donos atuais.

**Questões abertas do proprietário.** Escopo e duração da continuidade, inclusive novos grupos e canteiros. Início pelo clique pessoal, inclusive o efeito de uma entrega direta. Convocação para resolver custódia enquanto o fundador ficou no destino. Disponibilidade após falha do movimento já aceito. Edição coletiva de preferências. A seção de decisões traz situações jogáveis e recomendações para distinguir cada escolha. [Questões de gameplay](../architecture/R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md#10-decisões-de-gameplay-do-proprietário)

**Riscos principais.** Retomada involuntária, falsa exclusão/reautorização, perda de contexto em recusa tardia, revisão obsoleta, timer sem dono, hipersinalização, regressão de coalescência, mudança de custódia e click-through. A especificação vincula os riscos a evidências de aceitação. [Riscos e critérios](../architecture/R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md#15-riscos-e-critérios-de-encerramento)

## 5. Testes previstos e sequência

| Área | Prova futura |
| --- | --- |
| Permissão e atividade | 13 casos para padrão desligado, moradores, idades, independência de preferência, continuidade após descarga, cancelamento e esgotamento. |
| Ordens e tempo | 13 casos de opção ON/OFF, movimento real, falha/recusa, substituição, pausa, 10 s após chegada, remoção e mudança de definição. |
| Economia e despacho | 13 casos com lote individual real, custódia, retirada reservada, T1a/T1b/T1c, callback em cache/lease, exclusão legítima, FIFO e reautorização. |
| Interface e desempenho | Seis casos com card, seleção, vínculo, click-through, resoluções e comparação incremental em CA. |

As 45 entradas prospectivas incluem criticidade e resultado esperado por variante. A reconciliação identifica casos que continuam válidos, precisam de fundador explicitamente habilitado no setup, mudam expectativa, exigem expansão, são novos ou podem ser arquivados apenas na parte experimental substituída. Os resultados históricos B4-R2.5 foram 114 suítes, 841/841 testes, 40.389 asserções, 242 scripts verificados e smoke 26/26. O proprietário relatou aprovação de HB-01–04, rejeição da mecânica em HB-05 e suspensão de HB-06–08. O protocolo HB5-01–08 fica para execução futura pelo proprietário. [Matriz e reconciliação](../architecture/R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md#11-matriz-de-testes-futuros) · [Roteiro HB5](../architecture/R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md#13-protocolo-humano-b5--proposta-posterior-à-validação)

A próxima etapa recomendada, depois de auditoria e decisão, é B5.1 com núcleo e fronteiras econômicas mínimas atômicas no mesmo incremento. B5.2 amplia verificação adversarial, B5.3 integra o card transitório e B5.4 executa regressão e desempenho final. Cada transição exige avaliação e autorização expressa. [Condições de saída](../architecture/R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md#14-incrementos-futuros-e-condições-de-saída)

## 6. Pendências e limites

- **B4-A01 aberto e bloqueante.** A R2.5 teve quatro recortes D2-P01 e um sustentado B4-S04 acima de 16,7 ms na campanha principal. A comparação imediata com OPT-4A também trouxe p95 da R2.5 acima da meta no recorte complementar. O relato de fluidez e a rejeição de design de HB-05 têm escopos próprios. A exceção de R-03A é histórica e restrita àquele incremento.
- **B4-A02 parcialmente mitigada**, com identidade regional, revalidações legítimas, aproximações repetidas e crescimento do histórico. **B4-A03** tem evidência de cobertura complementar na B4, a preservar e expandir na B5. **B4-A04** mantém instrumentos provisórios até substituição autorizada. **B4-A05** conserva o protocolo histórico e o novo aceite depende da B5 validada.
- **OPT-4B adiada.** A causa gráfica histórica de OPT2-R1-OBS04 e o custo temporal exato dos contadores OPT-3 permanecem indeterminados. **R-03C bloqueada.** As aprovações anteriores de escopo, incluindo R-03A, B1–B3 e OPT-1 a OPT-4A conforme o histórico e suas ressalvas, foram preservadas.
- O trabalho consistiu em auditoria textual do executável da base, leitura de contratos, desenho e verificações documentais. A análise prospectiva não mede comportamento da futura B5, especialmente corridas durante admissão, temporização, mouse e recuperação. Os 841 testes, benchmarks e a sessão humana não foram repetidos nesta etapa. A auditoria independente permanece pendente. [R2.5](R_03B_B4_R2_5_relatorio_consolidacao.md)

## 7. Entrega e integridade

Foram criados a [especificação B5.0](../architecture/R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md) e este relatório em `docs/testing/`. A mudança é exclusivamente documental, sem implementação, novos testes, mudanças em cenas, regras permanentes ou alterações retrospectivas nos registros canônicos. O plano indica pontos de reconciliação futura sob autorização.

A conferência anterior ao push exige dois arquivos novos, diferença limpa, referências locais e remotas protegidas, ancestralidade do executável e do SHA inicial, referências de código/arquivo verificadas e o checkout principal com os arquivos do proprietário preservados. O comprovante pós-push registra a igualdade da branch local com o remoto e o estado dos dois worktrees. A execução termina na publicação para auditoria.

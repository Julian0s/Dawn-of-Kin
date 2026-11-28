# Dawn of Kin — Relatório Técnico da Candidata `R-03B B3-R1`

**Status normativo:** `CANDIDATA TÉCNICA B3-R1 — AGUARDANDO AUDITORIA INDEPENDENTE — NÃO HOMOLOGADA`  
**Incremento:** `R-03B B3-R1 — Fechamento Focal de Correlação e Cobertura`  
**Data de geração:** `2026-11-28`  
**Branch candidata:** `feat/r-03b-founding-house-control-mode`  
**SHA B3 auditado (ponto de partida):** `6bf27031b7dead11b23bcdf980c7646a55034386`  
**SHA B2-R3 homologado:** `4801a6dd95011e865c9eab3be68a3a713c417284`  
**Worktree candidato:** `C:\Projetos\Dawn_of_Kin_wt_r_03b`  
**Diretório de evidências externas:** `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B3\R1\`  
**Próxima etapa (`B4`):** `PLANEJADA — NÃO AUTORIZADA / BLOQUEADA` (aceite humano, campanha de desempenho e escolha definitiva do intervalo `D-05` **não executados** nesta revisão).

---

## 1. Identificação e Escopo Autorizado (`B3-A01` e `B3-A02`)

Sob autorização expressa do proprietário, a revisão **`R-03B B3-R1`** limita-se estritamente aos dois achados da auditoria independente da candidata `B3` (`6bf27031b7dead11b23bcdf980c7646a55034386`):

1. **`B3-A01 — Alto`:** fechamento focal da correlação entre `Unit.order_finished(order)` e `Unit.order_interruption_cause_committed(order, cause)` durante redistribuição comunitária reentrante no `CommunityTaskDispatcher` (`src/rts/community_task_dispatcher.gd`), garantindo identidade de geração por tarefa em todos os recursos suportados (madeira, pedra e alimento) sem enfraquecer `ControlMode`, `F03`, `D-05` ou `T1c`.
2. **`B3-A02 — Alto (Cobertura)`:** completude integral da matriz canônica `D03` (`D03-01` a `D03-10`) e criação de teste integrado em 6 fases na `MainScene` comprovando deslocamento pessoal real via `SelectionManager` + `CommandController` + `WorldNavigation`, chegada efetiva `SUCCEEDED`, entrada e expiração natural do `Timer` `D-05`, retorno automático à mesma tarefa ainda autorizada e retomada física efetiva de aproximação/vaga/trabalho com conservação regional `D0-A04`.

**Preservações obrigatórias cumpridas:**
- Implementação geral da `B3` preservada (inclusive padrão experimental provisório `personal_post_move_wait_sec = 8.0 s`).
- Contrato de dois eventos ratificado em `B2-R2` (`order_finished` vs `order_interruption_cause_committed`) preservado integralmente.
- Flags da `MainScene` preservadas (`use_provenance_economy = true`, `automatic_cancellation_recovery = true`, `use_d2_2_hud = false`).
- Documento histórico `docs/testing/R_03B_B3_personal_wait_and_automatic_return_candidate_report.md` preservado sem alteração.
- **`B4` permanece bloqueada**; sem merges, sem tags, sem alteração em `develop`/`main`/`C:\Projetos\Dawn of Kin\project.godot` e sem antecipação de aceite humano.

---

## 2. Verificações Git e Proteções de Base

| Item | Estado Verificado | Evidência |
|---|---|---|
| Base `feat/r-03b-founding-house-control-mode` pré-edição | Limpa em `6bf27031b7dead11b23bcdf980c7646a55034386` (`HEAD == origin`, pai `4801a6d...`) | `00_git_baseline/git_baseline.txt` |
| `develop` protegida (`C:\Projetos\Dawn of Kin`) | `94c718024359dc7ff8360949313969b3ceaf9776` (intacta) | `00_git_baseline/git_baseline.txt` |
| `main` protegida | `25e0a20f1d6a2f10a9e059afe69759fbe263db4a` (intacta) | `00_git_baseline/git_baseline.txt` |
| `C:\Projetos\Dawn of Kin\project.godot` | SHA-256 `AEEFDA2810DA5C4EDFA9BF5F2A47A5841F8597238C8DAB4C2E202FAF70307613` (intacto) | `00_git_baseline/git_baseline.txt` |
| Manifesto `B3` anterior | SHA-256 `3B04E52BF2754BFF92AADDA1AFB981A3C770DA374B8730A3FC7B7C63A034F1B4` (intacto) | `00_git_baseline/git_baseline.txt` |
| Flags `MainScene` (`use_provenance_economy`, `automatic_cancellation_recovery`, `use_d2_2_hud`) | `true`, `true`, `false` | `08_smoke/smoke_summary.json` (`S01`–`S03`) |
| `docs/design/` `.import` | `0` arquivos | Verificação pós-validação (`validate.ps1`) |

---

## 3. Achado `B3-A01`: Auditoria Focal de Fluxos Reentrantes

A auditoria detalhada está registrada em `01_focal_audit/b3_r1_focal_audit_notes.txt`, distinguindo com exatidão o que reproduziu falha real sobre `6bf2703` do que já possuía proteção e foi apenas endurecido defensivamente:

| Caminho / Cenário | Diagnóstico sobre `6bf2703` | Causa Raiz / Proteção | Ação em `B3-R1` |
|---|---|---|---|
| **Caminho 1 (`A01-R01`):** `GatherResourceOrder.cancel()` emite `source.worker_slot_released` **antes** de `super.cancel()` (`mark_cancelled()` / `order_finished()`). Handler externo executa `_flush_dispatch()` reentrante no meio da Etapa 2. | **DEFEITO REAL REPRODUZIDO (`RED-A01-D1`)** | Pass 1 de `_flush_dispatch()` via `order_still_valid == false` (pois `GatherResourceOrder._is_active` ou vaga havia caído antes de `order_finished()`) e chamava `task.clear_assignment()`, perdendo a correlação quando `order_finished()` chegava em seguida. Resultado: exclusões legítimas de `PERSONAL_OTHER` / `ADMIN_CANCEL` eram perdidas e outro trabalhador podia receber despacho simultâneo durante recusa Etapa 2A. | Adicionado acesso somente leitura `Unit.is_cancelling_order(order)` (`_cancelling_order == order`); Pass 1 preserva a atribuição enquanto `u.is_cancelling_order(assigned_ord)` e `not assigned_ord.is_finished()`, e encaminha ordens já terminadas via `_handle_assigned_order_finished()`. |
| **Caminho 2:** Falha ou conclusão síncrona na Etapa 4 de `Unit._install_admitted_order()` emite `control_mode_changed(COMMUNITY_FREE)` antes de `_emit_interruption_cause_committed_once(cause_target)`. O sinal `control_mode_changed` agenda/aciona `_flush_dispatch()`. | **DEFEITO REAL REPRODUZIDO (`RED-A01-D2`)** | No intervalo síncrono entre `order_finished` + `control_mode_changed(COMMUNITY_FREE)` e `order_interruption_cause_committed`, Pass 2 podia reatribuir a mesma unidade à mesma tarefa antes da entrega de `PERSONAL_OTHER`, contornando `excluded_unit_ids` futura. | Adicionada guarda de indisponibilidade temporária por correlação pendente (`_has_pending_classification_for_task_unit` -> `"pending_interruption_classification"`) e `_has_pending_classification_for_task`, além de reconciliação antecipada `_resolve_committed_pending_classifications()` no início de `_flush_dispatch()` e `_on_unit_control_mode_changed()`. |
| **Caminho 3 (`PROBE-3`):** `_on_board_task_updated` durante transição Etapa 2 com outra razão que dispare redistribuição. | **JÁ PROTEGIDO EM `6bf2703`** | `Unit._pending_transition_seq != 0` já bloqueava atribuição durante transição ativa (`has_pending_control_transition()` -> `"personal_control_active"`). | Mantida proteção + guarda complementar `pending_interruption_classification` como barreira de camada no dispatcher. |
| **Identidade de geração da tarefa (`A01-R06` / `A01-R07`):** reautorização, bloqueio ou fechamento em madeira, **pedra e alimento** (`tree_cut_authorization` é `null` fora de madeira). | **COMPLEMENTO DE ROBUSTEZ (`B3-A01`)** | Pedra e alimento não usavam `CutAuthorization`; apenas fechamento/reautorização da `WorkTask` invalidava gerações anteriores. | Adicionado `WorkTask.authorization_epoch: int = 1`, incrementado em `CommunityWorkBoard.reauthorize_gather_task()`, `block_for_reauthorization()` e `close_task()`, validado e purgado em `_is_pending_record_valid_for_task()` e `_on_board_task_updated()` para os 3 recursos. |

---

## 4. Reprodução RED Autêntica sobre `6bf2703` e Verificação GREEN

- **Reprodução RED pré-correção (`02_red/red_b3_a01_on_6bf2703.log`, `A01_RED_EXIT=1`):**
  - Executada no worktree limpo em `6bf27031b7dead11b23bcdf980c7646a55034386` com a sonda `b3_a01_red_probe.gd`.
  - Registrou exatamente: `RED-A01-D1`, `RED-A01-D2` e `PROBE-3 OK`.
- **Verificação GREEN pós-correção (`03_event_correlation/green_b3_a01_probe.log`, `A01_GREEN_PROBE_EXIT=0`):**
  - Resultado: `B3_A01_PROBE=NO_DEFECTS` (zero falhas nos dois defeitos reproduzidos).

---

## 5. Alterações Cirúrgicas Aplicadas (`git diff --stat`)

Apenas **4 arquivos de produção** receberam ajustes focais (somando `113 insertions(+), 20 deletions(-)`):

| Arquivo | Modificação Focal |
|---|---|
| `src/rts/work_task.gd` | Adiciona `var authorization_epoch: int = 1` como identidade geracional agnóstica a tipo de recurso (madeira, pedra e alimento). |
| `src/rts/community_work_board.gd` | Incrementa `task.authorization_epoch += 1` em `reauthorize_gather_task()`, `block_for_reauthorization()` e `close_task()`. |
| `src/units/unit.gd` | Adiciona accessor puro de consulta `is_cancelling_order(order: UnitOrder) -> bool`. |
| `src/rts/community_task_dispatcher.gd` | Adiciona `_is_pending_record_valid_for_task()`, `_has_pending_classification_for_task()`, `_has_pending_classification_for_task_unit()`, `_resolve_committed_pending_classifications()`, `task_auth_epoch` no registro pendente e na purga em `_on_board_task_updated()`, guarda em Pass 1 para `u.is_cancelling_order(assigned_ord)` e encaminhamento de `assigned_ord.is_finished()`, além do motivo temporário `"pending_interruption_classification"` em `_check_task_specific_eligibility()`, `_check_pre_nav_eligibility()` e `_evaluate_unassigned_task()`. |

E **2 novas suítes integradas** (mais seus respectivos `.uid` gerados por `validate.ps1`):
- `tests/integration/test_r_03b_b3_r1_correlation_and_d03_matrix.gd`
- `tests/integration/test_r_03b_b3_r1_real_movement_and_return.gd`

Nenhuma função de `UnitControlState`, máquina de estados `ControlMode`, temporizador `D-05`, recuperação `T1c`, `HudFormatter`, `SelectedUnitPanel` ou compartimentos econômicos foi modificada.

---

## 6. Matriz Final de Cobertura (`A01-R01`–`R07` e `D03-01`–`D03-10` + Ciclo Real)

### 6.1 Cobertura `B3-A01` (`test_r_03b_b3_r1_correlation_and_d03_matrix.gd`)

| Cenário | Descrição Verificada | Natureza da Evidência | Status |
|---|---|---|---|
| `A01-R01` | Sinal intermediário `worker_slot_released` dentro de `GatherResourceOrder.cancel()` dispara `_flush_dispatch()` reentrante; ordem pessoal `PERSONAL_OTHER` exclui o trabalhador corretamente, sem reatribuição indevida. | **Defeito real reproduzido em RED e corrigido** | **PASS** |
| `A01-R02` | Despacho manual concorrente + sinal `task_updated` durante suspensão de correlação mantém pendência protegida até commit de causa sem despacho duplo. | **Correlação defensiva + RED-A01-D2** | **PASS** |
| `A01-R03` | `request_dispatch()` disparado durante transição entre `order_finished` e `order_interruption_cause_committed` resolve causa já comprometida e aplica `PERSONAL_OTHER` antes de Pass 2. | **Defeito real reproduzido em RED (`RED-A01-D2`) e corrigido** | **PASS** |
| `A01-R04` | Sucessor `GatherResourceOrder` reentrante não duplica nem contamina atribuição de terceiro trabalhador concorrente no mesmo instante. | **Proteção validada em suite** | **PASS** |
| `A01-R05` | Ordem `GatherResourceOrder` que recusa cancelamento (Etapa 2A) mantendo `is_cancelling_order == false` ou durante cancelamento preserva a unidade original sem despachar colega simultaneamente. | **Protegido no Pass 1** | **PASS** |
| `A01-R06` | Identidade geracional `authorization_epoch` impede contaminação pós-reautorização/bloqueio/fechamento em **madeira, pedra e alimento**. | **Complemento geracional verificado** | **PASS** |
| `A01-R07` | Purga integral sem órfãos em `teardown()` e `configure()` (`_config_epoch`) durante fila pendente. | **Proteção B3 + verificação explícita** | **PASS** |

### 6.2 Matriz Canônica `D03` Completa (`D03-01` a `D03-10`)

| Caso | Escopo | Onde Está Provado | Status |
|---|---|---|---|
| `D03-01` | Retorno automático à mesma tarefa ainda autorizada após `MoveOrder SUCCEEDED` + expiração de `D-05` (madeira, pedra e alimento). | `test_r_03b_b3_q05_return_and_event_correlation.gd` + `test_r_03b_b3_r1_real_movement_and_return.gd` | **PASS** |
| `D03-02` | Outra tarefa autorizada preferida por FIFO normal / menor distância quando aplicável após `D-05`. | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd::test_b3_a02_d03_02_other_task_preferred_by_normal_fifo_and_distance` | **PASS** |
| `D03-03` | Outro trabalhador assumiu a tarefa original durante a espera `D-05` do primeiro trabalhador -> posse do colega preservada após expiração do timer. | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd::test_b3_a02_d03_03_another_worker_takes_over_during_wait_preserved` + `S20` | **PASS** |
| `D03-04` | Fonte esgota durante a espera `D-05` -> retorno não reabre fonte esgotada e conserva inventário regional `D0-A04`. | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd::test_b3_a02_d03_04_source_depletes_during_wait_no_return_and_conservation` | **PASS** |
| `D03-05` | Tarefa cancelada seletivamente durante `D-05` nunca é reaberta (`state == CANCELLED`). | `test_r_03b_b3_q05_return_and_event_correlation.gd::test_d03_automatic_return_to_same_task_across_all_resources_and_boundaries` | **PASS** |
| `D03-06` | Tarefa em `BLOCKED_REAUTHORIZATION` não é desbloqueada pelo fim natural da espera `D-05`. | `test_r_03b_b3_q05_return_and_event_correlation.gd::test_d03_automatic_return_to_same_task_across_all_resources_and_boundaries` | **PASS** |
| `D03-07` | Tarefa reautorizada explicitamente pelo jogador durante `D-05` limpa exclusões antigas e admite retorno após expiração. | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd::test_b3_a02_d03_07_and_08_explicit_reauth_during_wait_and_non_duplication` | **PASS** |
| `D03-08` | Nova autorização durante `D-05` não duplica tarefa ativa para a mesma fonte e respeita seleção comunitária. | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd::test_b3_a02_d03_07_and_08_explicit_reauth_during_wait_and_non_duplication` + `S21` | **PASS** |
| `D03-09` | Sobreposição por `PERSONAL_OTHER` (construção, coleta direta ou entrega manual) mantém bloqueio após troca de permissão/ordem. | `test_r_03b_b3_q05_return_and_event_correlation.gd::test_d03_automatic_return_to_same_task_across_all_resources_and_boundaries` | **PASS** |
| `D03-10` | `cancel_current_order()` administrativo durante trabalho ou durante `D-05` exclui conforme `ADMIN_CANCEL`. | `test_r_03b_b3_q05_return_and_event_correlation.gd::test_d03_automatic_return_to_same_task_across_all_resources_and_boundaries` | **PASS** |

### 6.3 Prova Integrada Completa de Deslocamento Real + Espera Natural + Retorno (`B3-A02`)

`tests/integration/test_r_03b_b3_r1_real_movement_and_return.gd::test_real_command_controller_move_arrival_d05_wait_and_automatic_same_task_resumption` (`1/1 PASS`, `46` asserções, `exit=0`):
1. **Fase 1 (Trabalho comunitário):** `LeaderA` autorizado legitimamente em `wood_tree_01` (`COMMUNITY_WORKING`, corte iniciado, captura baseline `D0-A04`).
2. **Fase 2 (Comando real do jogador):** via `SelectionManager` + `CommandController.command_at(PickResult.from_ground(nav_dest))` (com `nav_dest = nav.snap_to_navmesh(...)` distinto `> 2.5 m`). Comprovado `MoveOrder` não terminado sincronamente na origem, modo `PERSONAL_ACTIVE`, causa `PERSONAL_MOVE`, temporizador `D-05` **não iniciado ao emitir o comando**, zero exclusão `Q05`.
3. **Fase 3 (Navegação real por múltiplos frames):** aguarda caminhada física real pela `WorldNavigation` até `move_ord.is_succeeded()`, verificando deslocamento `> 2.5 m` e garantindo que a espera `D-05` nunca iniciou antes da chegada.
4. **Fase 4 (Entrada pós-chegada no modo de espera):** `PERSONAL_POST_MOVE_WAIT`, timer `D-05` armado estritamente após chegada, rótulo discreto sem contagem numérica e zero reatribuição comunitária prematura.
5. **Fase 5 (Expiração natural do `Timer`):** aguarda expiração natural do timer (`0.35 s`) **sem jamais chamar `_on_personal_wait_timeout()` manualmente** e retorna à mesma `task_id` / `group_id` / `CutAuthorization`.
6. **Fase 6 (Retomada física real + conservação):** comprova aproximação física até o raio de interação (`<= interaction_radius + 0.10`, `< 3.0 m`), obtenção real de vaga (`has_worker_slot`) e avanço contínuo do corte/coleta com conservação regional `D0-A04` e `0` correlações pendentes órfãs.

---

## 7. Campanha de Validação Proporcional Executada

**Justificativa da proporcionalidade:** as mudanças de produção da `B3-R1` restringiram-se à camada de correlação/identidade geracional em `WorkTask`, `CommunityWorkBoard` e `CommunityTaskDispatcher` (mais o accessor de consulta de 2 linhas `Unit.is_cancelling_order()`), sem alterações na UI/layout, economia, construção ou física. Consequentemente, executou-se a campanha completa abaixo após a última edição:

| Verificação | Escopo Executado | Resultado Exato Observado | Evidência |
|---|---|---|---|
| **Sonda RED pré-fix (`6bf2703`)** | Reprodução `B3-A01` (Caminhos 1, 2 e Probe 3) | `A01_RED_EXIT=1` (`RED-A01-D1`, `RED-A01-D2`, `PROBE-3 OK`) | `02_red/red_b3_a01_on_6bf2703.log` |
| **Sonda GREEN pós-fix** | Mesma sonda sobre código corrigido | `A01_GREEN_PROBE_EXIT=0` (`B3_A01_PROBE=NO_DEFECTS`) | `03_event_correlation/green_b3_a01_probe.log` |
| **Nova Suíte `B3-R1` Correlação & `D03`** | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd` | **`6/6 PASS`, `141` assertions, `exit=0`** | `04_d03_coverage/b3_r1_correlation_and_d03_matrix.log` |
| **Nova Suíte `B3-R1` Movimento Real** | `test_r_03b_b3_r1_real_movement_and_return.gd` | **`1/1 PASS`, `46` assertions, `exit=0`** | `05_real_movement_return/b3_r1_real_movement_and_return.log` |
| **Todas as Suítes `R-03B` (`-Filter test_r_03b_b`)** | `14` suítes (`B1`+`B2`+`B3`+`B3-R1`) | **`14/14` suítes, `51/51` testes, `1.629` assertions, `0` falhas, `72.789,8 ms`, `exit=0`** | `06_green/r03b_all_suites.log` |
| **Todas as Suítes Unitárias** | `31/31` suítes sob `res://tests/unit/` | **`31/31` suítes, `205/205` testes, `4.653` assertions, `0` falhas, `18.349,8 ms`, `exit=0`** | `06_green/unit_all.log` |
| **12 Suítes de Integração Correlatas (4 lotes de 3)** | `R-03A` (`D1`, `D2`, `D2-R1`, `D3.2`, `D3.3`, `D4-R2`, `community_work_main_scene`), `RUX-2A`, `RUX-2B`, `T3.6.2 C3.5`, `T2 HUD`, `UnitMovement` | **`12/12` suítes, `139/139` testes, `5.705` assertions, `0` falhas, `exit=0`** | `06_green/related_integration_suites.log` |
| **Smoke Estendido 22 Pontos (`MainScene`)** | `S01`–`S17` originais + `S18`–`S22` (`B3-R1`) | **`22/22 PASS`, `SMOKE_EXIT=0`, `0` erros, `0` warnings** | `08_smoke/smoke.log`, `08_smoke/smoke_summary.json` |
| **Validação Estática (`validate.ps1`)** | Import, `--check-only`, startup headless `--quit-after 3` | **`PASSED` (`237` scripts, `0` erros, `0` warnings, `VALIDATE_EXIT=0`)** | `07_validation/validate.log` |
| **Higiene Git / `.import`** | `git diff --check` + contagem `docs/design/*.import` | **`DIFF_CHECK_EXIT=0`, `DOCS_DESIGN_IMPORT_COUNT=0`** | Console / `09_git_final/git_final_state.txt` |

**Escopo explicitamente NÃO reexecutado em `B3-R1` (justificado pela ausência de mudança em UI/render/física e registrado sem simulação):**
- A regressão segmentada global completa de `109` suítes (`107` da `B3` + `2` novas `B3-R1`, em que `107/107` passaram integralmente na `B3` com `768/768` testes / `35.492` asserções, aqui recoberta proporcionalmente em **54 suítes únicas executadas pós-edição** = `31` Unit (`205` testes) + `11` `R-03B` integração (`39` testes) + `12` integração correlatas (`139` testes), totalizando **`383` testes únicos** e **`11.731` asserções únicas** pós-última edição com `0` falhas, considerando que as 3 suítes unitárias `R-03B` — 12 testes / 256 asserções — constam em ambos os recortes `-Unit` e `-Filter test_r_03b_b`).
- Novas capturas visuais GPU (`12_visual/` da `B3` já cobriu `1280×720` e `1920×1080` sem alterações de UI em `B3-R1`).
- Aceite humano, campanha completa de desempenho (`1080p` CA / DC) e definição final do intervalo `D-05` (`3 / 8 / 15 s`), que pertencem exclusivamente à futura etapa **`B4` (`BLOQUEADA`)**.

---

## 8. Conclusão Normativa e Critério de Parada

A candidata **`R-03B B3-R1`** corrige integralmente os dois achados residuais da auditoria independente da `B3` (`B3-A01` e `B3-A02`) mantendo intactos todos os contratos homologados de `B1`, `B2-R3` e `B3`.

- **Estado:** **`CANDIDATA TÉCNICA B3-R1 — AGUARDANDO AUDITORIA INDEPENDENTE — NÃO HOMOLOGADA`**
- **Próxima ação possível:** revisão independente da candidata no GitHub pelo proprietário; **`B4` permanece bloqueada** até homologação expressa.

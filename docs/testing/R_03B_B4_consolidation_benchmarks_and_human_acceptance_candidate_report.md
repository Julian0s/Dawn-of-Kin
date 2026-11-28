# Dawn of Kin — Relatório Técnico da Candidata `R-03B B4`
## Consolidação Técnica, Validação Integral, Desempenho em CA e Preparação do Aceite Humano

**Status normativo:** **`CANDIDATA TÉCNICA B4 — AGUARDANDO AUDITORIA INDEPENDENTE E ACEITE HUMANO`**  
**Incremento:** `R-03B B4 — Consolidação técnica, validação integral, desempenho e preparação do aceite humano`  
**Data de geração:** `2026-11-28`  
**Repositório:** `https://github.com/Julian0s/Dawn-of-Kin`  
**Branch candidata:** `feat/r-03b-founding-house-control-mode`  
**SHA inicial (`B3-R1` homologado):** `dd3bd4309712c7fa1c5e0270c9196109d0bbb678`  
**SHA executável efetivamente testado (`SHA_TESTED`):** `2aa57cb82a76492086eee4bd90f4a879dafca15f`  
**Worktree candidato (mantido ativo para auditoria e testes humanos):** `C:\Projetos\Dawn_of_Kin_wt_r_03b`  
**Checkout principal permanente e protegido:** `C:\Projetos\Dawn of Kin` (`develop` @ `94c718024359dc7ff8360949313969b3ceaf9776`)  
**Diretório de evidências externas:** `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B4\`  
**Etapas posteriores (`R-03C`, `R-03D`, `R-04A`, `T3.7+`, `T4+`):** **`PLANEJADAS — NÃO AUTORIZADAS / BLOQUEADAS`**

---

## 1. Resumo Executivo

A subetapa **`R-03B B4`** foi executada sobre a base homologada **`B3-R1` (`dd3bd4309712c7fa1c5e0270c9196109d0bbb678`)**, cumprindo integralmente o escopo autorizado:

1. **Fechamento das três ressalvas não bloqueantes da auditoria `B3-R1` (`OBS01`–`OBS03`):**
   - **`OBS01` (Reserva efetiva de vaga):** `test_r_03b_b3_r1_real_movement_and_return.gd` fortalecido de `46` para `62` asserções, substituindo `has_worker_slot()` por `tree.is_worker_reserved(leader_a)` nas Fases 1–6 e comprovando reserva prévia, liberação na interrupção, ausência durante deslocamento e espera `D-05`, reaquisição efetiva no retorno, alcance de trabalho (`<= interaction_radius + 0.05`) e avanço real de corte/extração. **Natureza verificada:** deficiência exclusiva de evidência (nenhum defeito de produção revelado).
   - **`OBS01` complementar (Cobertura adversarial comportamental da Etapa 2A):** preservada a sonda sintética defensiva existente e criada nova suíte permanente `test_r_03b_b4_stage2a_adversarial_and_d03_reconciliation.gd` (`3` testes, `137` asserções) percorrendo APIs reais (`Unit.issue_community_order`, `DispatchLease`, `issue_personal_order`, `cancel_current_order`, `CommunityTaskDispatcher`) para os casos **A–E**. **Natureza verificada:** fortalecimento de cobertura sobre comportamento de produção já correto.
   - **`OBS02` (Reconciliação canônica `D03-01`–`D03-10`):** reconciliados integralmente `D03-09` (exclusão administrativa persistente até reautorização explícita) e `D03-10` (preservação de `CutAuthorization` e progresso de corte durante espera, pausa e retorno) conforme §26.3 do plano `B0-R2`, mantendo `PERSONAL_OTHER` coberto em separado (`B0-Q05 B`) e corrigindo divergências de comentário/distância (`D03-04`: `4.0 s`; movimento real: `> 2.5 m`).
   - **`OBS03` (Evidências históricas e integridade):** verificação criptográfica direta dos manifestos `B3` (`3B04E52B...`) e `B3-R1` (`402487E6...`, `13/13` entradas íntegras, `R1_VERIFY_FAIL=0`), logs RED/GREEN, erro estritamente instrumental `S22` (`previously freed` no script auxiliar de smoke) vs reexecução `22/22`, e registro de continuidade do handoff original de 28/11/2026 (`30` arquivos, `9` docs, `20` fontes históricas, `1` manifesto com `29` entradas verificadas).
2. **Validação estática e regressão segmentada integral (`SHA_TESTED = 2aa57cb82a76492086eee4bd90f4a879dafca15f`):**
   - `.\tools\validate.ps1`: **`PASSED` (`238` scripts, `0` erros, `0` avisos, boot headless OK, `exit=0`)**.
   - `.\tools\run_tests.ps1 -Segmented -MaxIntegrationPerGroup 1 -GroupTimeoutSeconds 240`: **`80/80` lotes PASS**, **`110/110` suítes**, **`778/778` testes**, **`35.831` asserções**, `Discovered=110 == ExecutedUnique=110`, `Duplicates=0`, `Missing=0`, `Failed=0`, `SuiteErrors=0`, `SEGMENTED_EXIT=0`.
3. **Smoke estendido e teardown controlado (`26/26 PASS`, `exit=0`):** comprova startup limpo, flags protegidas (`use_provenance_economy=true`, `automatic_cancellation_recovery=true`, `use_d2_2_hud=false`), padrão provisório `8.0 s`, spawn/remoção segura de `Worker3`/`Worker4`, recusa legítima de teardown sob obrigação material (`reason=pending_material_obligation`, zero falso sucesso) e encerramento limpo pós-entrega (`B2-R3`).
4. **Benchmarks gráficos reais em CA (`Intel(R) UHD Graphics 620`, `Godot 4.7.2`, `gl_compatibility`, `VSync OFF`, `IS_AC=True` contínuo):**
   - **Todos os `9/9` cenários representativos steady-state (`B4-S01`–`B4-S09`) passaram abaixo de `16,7 ms` com `0` quadros `> 100 ms`** em `1280×720` (`p95 = 4,47–10,13 ms`) e `1920×1080` (mediana de 3 rodadas: **`p95 = 8,20–13,59 ms`**).
   - **Não conformidade sintética residual submetida ao supervisor e proprietário (NÃO aceita unilateralmente):** no microbenchmark sintético histórico `D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE` (`run_d2_p01_benchmark.gd`, que isola o quadro único de cancelamento em lote + redistribuição imediata de 8 tarefas remanescentes), `5/6` cenários ficaram `< 16,7 ms` em ambas as resoluções, mas `6_TREES_KEEPING_STONE_FOOD_ACTIVE` marcou `18,553–29,031 ms` (`720p`) e `22,033–24,885 ms` (`1080p`) — reprodução amplificada da limitação histórica `R-03A D2-P01` (`16,445 / 19,879 ms` na `D4-R2`), detalhada na Seção 15/22.
5. **Validação visual real via GPU (`8/8` PNGs em `720p` e `1080p`):** inspecionados visualmente confirmando rótulos discretos, ausência de cronômetro regressivo, `"Morador — somente leitura"`, feedback breve de recusa e zero sobreposição.
6. **Calibração experimental `D-05` (`3 / 8 / 15 s`) e protocolo humano `HB-01`–`HB-08`:** prontos para execução pelo proprietário via comandos PowerShell verificados (`run_game.ps1 -PostMoveWaitSec <3|8|15>` e `-EnableTestPauseKey` para `HB-06`), mantendo **`8,0 s` como padrão provisório inalterado** e todos os 8 cenários humanos em estado **`PENDENTE`**.

---

## 2. Base Git, SHAs e Proteções Verificadas

| Referência | SHA / Valor Verificado | Estado |
|---|---|---|
| Branch candidata | `feat/r-03b-founding-house-control-mode` | Preservada e ativa |
| SHA inicial (`B3-R1` homologado) | `dd3bd4309712c7fa1c5e0270c9196109d0bbb678` | Ancestral direto |
| SHA executável testado (`SHA_TESTED`) | `2aa57cb82a76492086eee4bd90f4a879dafca15f` | Commit exclusivo de código/testes/runner validados |
| SHA final publicado (`SHA_FINAL`) | Commit exclusivamente documental imediatamente posterior a `2aa57cb...` (registrado em `10_git_final/git_final_state.txt`; `git diff --name-only <SHA_TESTED> <SHA_FINAL>` contendo apenas este relatório `.md`, `EXECUTABLE_DIFF_NON_DOC_COUNT=0`) | Verificado no push final |
| `develop` protegida (`C:\Projetos\Dawn of Kin`) | `94c718024359dc7ff8360949313969b3ceaf9776` | Intacta (`ANCESTOR_OF_HEAD_IS_DEVELOP=True`) |
| `main` protegida | `25e0a20f1d6a2f10a9e059afe69759fbe263db4a` | Intacta |
| Tags preservadas | `t1-complete`, `t2-complete`, `t3-3-complete` | Intactas (nenhuma tag nova criada) |
| `C:\Projetos\Dawn of Kin\project.godot` | SHA-256 `AEEFDA2810DA5C4EDFA9BF5F2A47A5841F8597238C8DAB4C2E202FAF70307613` | Intacto |
| Manifesto `B3` | SHA-256 `3B04E52BF2754BFF92AADDA1AFB981A3C770DA374B8730A3FC7B7C63A034F1B4` | Intacto |
| Manifesto `B3-R1` (`13` entradas) | SHA-256 `402487E64EDFE28448E1097F6130F9326D2698F225035E5E16A112E95AEF92B9` | Intacto (`R1_VERIFY_FAIL=0`) |
| Flags `MainScene` | `use_provenance_economy = true`, `automatic_cancellation_recovery = true`, `use_d2_2_hud = false` | Preservadas (`S01`–`S03`, `S26`) |

---

## 3. Escopo Efetivamente Executado e Classificação de Artefatos (A–H)

| Classe (§16) | Arquivo / Caminho | Finalidade e Justificativa | Condição de Remoção / Preservação |
|---|---|---|---|
| **A. Código de produção / instrumentação opt-in** | `src/main/main.gd` | Sincroniza `set_experimental_personal_post_move_wait_sec()` com `experimental_personal_post_move_wait_sec` e unidades inseridas posteriormente em `_units_root`; lê `--experimental-post-move-wait-sec=<val>` (CLI, padrão `8.0 s` intacto) e o gancho estritamente opt-in `--b4-test-pause-hotkey` (`P` via `D2SimulationPauseController`, inativo por padrão) para `HB-06`. | `experimental_personal_post_move_wait_sec` / propagação: manter até escolha definitiva de `D-05`; gancho `--b4-test-pause-hotkey`: **temporário de aceite `B4`**, remover no closeout `R-03B` ou no cutover `R-05B`. |
| **B. Teste automatizado permanente** | `tests/integration/test_r_03b_b3_r1_real_movement_and_return.gd` | Fortalece `OBS01` (`tree.is_worker_reserved(leader_a)` em todas as fases, alcance `<= interaction_radius + 0.05`, avanço estrito de corte/extração) e reconcilia distâncias (`> 2.5 m`) para `OBS02`. | **Permanente** (protege `R-03B`). |
| **B. Teste automatizado permanente** | `tests/integration/test_r_03b_b3_r1_correlation_and_d03_matrix.gd` | Preserva 100% das asserções e sonda defensiva; reconcilia comentários `D03-04` (`4.0 s`) conforme `OBS02`. | **Permanente** (protege `R-03B`). |
| **B. Teste automatizado permanente** | `tests/integration/test_r_03b_b4_stage2a_adversarial_and_d03_reconciliation.gd` (+ `.uid`) | Fecha `OBS01` complementar (Etapa 2A comportamental A–E via APIs reais), `OBS02` (`D03-09` e `D03-10` canônicos §26.3) e coerência de calibração `D-05` (`3 / 8 / 15 s` + pausa cooperativa). | **Permanente** (protege `R-03B`). |
| **C. Ferramenta permanente / CLI opt-in** | `tools/run_game.ps1` | Adiciona parâmetros opcionais validados `-PostMoveWaitSec` (`3 / 8 / 15`) e `-EnableTestPauseKey` (`HB-06`), preservando comportamento idêntico quando omitidos. | `-PostMoveWaitSec`: útil até escolha definitiva; `-EnableTestPauseKey`: **temporário de `B4`**, remover após `R-05B` ou closeout `R-03B`. |
| **D. Documentação versionada** | `docs/testing/R_03B_B4_consolidation_benchmarks_and_human_acceptance_candidate_report.md` | Este relatório técnico consolidado e protocolo humano `HB-01`–`HB-08`. | **Permanente** (histórico do projeto). |
| **E. Evidências externas** | `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B4\` | Logs, JSONs de benchmark, PNGs reais, auditorias e `MANIFEST_SHA256.txt` fora do checkout principal. | **Permanente** no acervo externo. |
| **F. Scripts instrumentais temporários** | `<appDataDir>/brain/<conv-id>/scratch/b4_*.gd` (`b4_main_scene_smoke_and_teardown.gd`, `b4_gpu_benchmarks.gd`, `b4_visual_capture.gd`) | Scripts auxiliares fora do repositório (zero arquivos soltos no worktree) para smoke, benchmarks e capturas visuais. | Fora do repositório Git; dispensáveis após encerramento da sessão/homologação `R-03B`. |
| **G/H. Capturas/logs temporários e cenas transitórias** | Nenhum dentro do repositório | Zero logs, PNGs, cenas temporárias ou `.import` sob `docs/design/` dentro do worktree. | N/A (zero resíduos no repositório). |

---

## 4. Fechamento Individual de `OBS01`, `OBS02` e `OBS03`

### 4.1 `OBS01` — Reserva Efetiva de Vaga e Retomada Física
- **Arquivo:** `tests/integration/test_r_03b_b3_r1_real_movement_and_return.gd` (`1/1 PASS`, `62` asserções, `0` falhas).
- **Substituição aplicada:** `tree.has_worker_slot(leader_a)` (que também retorna `true` quando há capacidade ociosa) foi substituído por **`tree.is_worker_reserved(leader_a)`** em toda a prova integrada:
  - Fase 1: confirma `tree.is_worker_reserved(leader_a) == true` durante corte inicial e `task.assigned_order_revision == first_rev`.
  - Fase 2: confirma `tree.is_worker_reserved(leader_a) == false` imediatamente após `cmd.command_at(PickResult.from_ground(nav_dest))`.
  - Fase 3: monitora a cada physics frame que `tree.is_worker_reserved(leader_a)` permanece `false` durante todo o trajeto real (`> 2.5 m`, tolerância de chegada `< 0.85 m`).
  - Fase 4: confirma `tree.is_worker_reserved(leader_a) == false` antes e depois de `disp._flush_dispatch()` durante `PERSONAL_POST_MOVE_WAIT`.
  - Fase 5: expiração natural do `Timer` (`0.35 s`, sem chamada manual) despacha nova `GatherResourceOrder` com revisão monotônica coerente (`task.assigned_order_revision == leader_a.get_order_revision()`).
  - Fase 6: exige simultaneamente `resumed_order.is_active()`, posse efetiva **`tree.is_worker_reserved(leader_a)`**, alcance físico `<= tree.get_interaction_radius() + 0.05` (`1.65 m`), continuidade de `task_id`/`group_id`/`CutAuthorization`, conservação `D0-A04` e avanço estrito de corte (`> cut_at_resume_start + 0.05` sem alternativa permissiva `or` enquanto `stage < FELLING`).
- **Classificação:** **deficiência exclusiva de evidência** — o comportamento de produção já adquiria e liberava corretamente a reserva.

### 4.2 `OBS01` Complementar — Cobertura Adversarial Comportamental da Etapa 2A
- **Sonda sintética preservada:** o teste defensivo original em `test_r_03b_b3_r1_correlation_and_d03_matrix.gd` (`L299–315`) foi preservado intacto e rotulado explicitamente como sonda sintética.
- **Nova cobertura comportamental real:** `test_r_03b_b4_stage2a_adversarial_and_d03_reconciliation.gd::test_obs01_stage2a_adversarial_real_apis_cases_a_to_e` (`73` asserções, `PASS`).
- **O que foi controlado vs efetivamente executado:** utilizou-se uma subclasse controlada `Stage2AAdversarialGatherOrder extends GatherResourceOrder` instalada exclusivamente pelas APIs reais (`CommunityWorkBoard.begin_task_dispatch()` → `Unit.issue_community_order(adv_ord, lease)` → `commit_task_dispatch(lease)`), preservando 100% da autoridade real de `Unit`, `CommunityWorkBoard` e `CommunityTaskDispatcher` (nenhum mock permissivo de `Unit`):
  - **Caso A (`can_cancel_now() == false`):** recusa no Estágio 0 para `issue_personal_order(MoveOrder)` e `cancel_current_order()`; `cancel()` nunca chamado; `_order_revision`, `task.assigned_order_revision`, `tree.is_worker_reserved(leader_a)`, `CutAuthorization`, `COMMUNITY_WORKING` 100% preservados; zero `D-05`; zero `excluded_unit_ids`; zero lease/classificação órfã.
  - **Caso B + C + E (recusa tardia Etapa 2A + flush reentrante + `LeaderB` ocioso ao lado):** `can_cancel_now()` retorna `true`, `Unit` entra no Estágio 2, `cancel()` aciona `disp._flush_dispatch()` reentrante e retorna sem concluir (`not is_finished()`); verificado tanto em `issue_personal_order(MoveOrder)` quanto em `cancel_current_order()` que `_order_revision` permanece inalterado, `task.assigned_unit == leader_a`, `LeaderB` **não** recebe despacho duplo (`leader_b.get_current_order() == null`, `not tree.is_worker_reserved(leader_b)`), `tree.is_worker_reserved(leader_a) == true`, zero `InterruptionCause` comprometida, zero `D-05`, zero exclusão, zero órfãos.
  - **Caso D + E (cancelamento real Etapa 2B com `worker_slot_released` precedendo `order_finished` + tomada legítima de `LeaderB`):** testado em `PERSONAL_MOVE` (madeira) e `PERSONAL_OTHER` (pedra), comprovando liberação efetiva da reserva anterior, preservação de causa comprometida e exclusão conforme contrato, preservação da sucessora pessoal de `LeaderA`, tomada legítima e reserva efetiva por `LeaderB` e conservação `D0-A04`.
- **Classificação RED/GREEN:** fortalecimento de cobertura comportamental sobre proteção de produção já correta (zero falhas fabricadas).

### 4.3 `OBS02` — Reconciliação Canônica da Matriz `D03-01`–`D03-10` (§26.3)

| ID | Contrato Canônico (§26.3) | Crit. | Arquivo de Teste | Função de Teste | Asserções Chave | Evidência / Resultado | Limitações |
|---|---|---|---|---|---|---|---|
| **`D03-01`** | Retorno à mesma tarefa ainda autorizada (madeira, pedra e alimento) + ciclo físico real | Crítico | `test_r_03b_b3_q05_return_and_event_correlation.gd` + `test_r_03b_b3_r1_real_movement_and_return.gd` | `test_d03_automatic_return_to_same_task_across_all_resources_and_boundaries` + `test_real_command_controller_move_arrival_d05_wait_and_automatic_same_task_resumption` | `task_id`/`group_id`/`CutAuthorization` preservados, `tree.is_worker_reserved(leader_a)`, alcance `<= 1.65 m`, avanço real de corte, `D0-A04` | `PASS` (`62` + `62` asserções, `exit=0`) | Nenhuma |
| **`D03-02`** | Escolha legítima de outra tarefa elegível (FIFO / menor distância sem apego artificial) | Crítico | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd` | `test_b3_a02_d03_02_other_task_preferred_by_normal_fifo_and_distance` | `task_new.assigned_unit == leader_a`, `task_old.assigned_unit == null`, zero duplicação | `PASS` (`10` asserções) | Nenhuma |
| **`D03-03`** | Outro trabalhador assume durante a espera sem posterior sequestro | Crítico | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd` | `test_b3_a02_d03_03_another_worker_takes_over_during_wait_preserved` | `task_tree.assigned_unit == leader_b`, `assigned_order`/`revision` intactos, `LeaderA` assume `rock1` | `PASS` (`14` asserções) + `S20` | Nenhuma |
| **`D03-04`** | Fonte esgotada durante a espera (`4.0 s` acelerado, comentário reconciliado) | Crítico | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd` | `test_b3_a02_d03_04_source_depletes_during_wait_no_return_and_conservation` | `bush.is_depleted()`, `task.state == COMPLETED`, `COMMUNITY_FREE` ocioso, zero recriação, `D0-A04` | `PASS` (`13` asserções) | Usa `Engine.time_scale = 3.0` sobre espera real `4.0 s` |
| **`D03-05`** | Tarefa cancelada durante a espera nunca é reativada | Crítico | `test_r_03b_b3_q05_return_and_event_correlation.gd` | `test_d03_automatic_return_to_same_task_across_all_resources_and_boundaries` | `task_c.state == CANCELLED`, `COMMUNITY_FREE`, `get_current_order() == null` | `PASS` | Nenhuma |
| **`D03-06`** | Tarefa bloqueada (`BLOCKED_REAUTHORIZATION`) não é desbloqueada automaticamente | Crítico | `test_r_03b_b3_q05_return_and_event_correlation.gd` | `test_d03_automatic_return_to_same_task_across_all_resources_and_boundaries` | `task_p.is_blocked_reauthorization() == true`, `assigned_unit == null` após `D-05` | `PASS` | Nenhuma |
| **`D03-07`** | Reautorização explícita durante a espera limpa exclusões e preserva espera ativa | Crítico | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd` | `test_b3_a02_d03_07_and_08_explicit_reauth_during_wait_and_non_duplication` | `excluded_unit_ids.is_empty()`, `wait_token` intacto durante espera, retorno pós-expiração | `PASS` (`27` asserções) | Nenhuma |
| **`D03-08`** | Ausência de duplicação de tarefas no Board e zero leases/classificações órfãs | Crítico | `test_r_03b_b3_r1_correlation_and_d03_matrix.gd` | `test_b3_a02_d03_07_and_08_explicit_reauth_during_wait_and_non_duplication` | `_count_tasks_for_source == 1` (ativas e totais), `has_pending_dispatch_lease == false` | `PASS` + `S21` | Nenhuma |
| **`D03-09`** | **Exclusão administrativa permanece através de `D-05` até reautorização legítima** *(reconciliado §26.3)* | Crítico | `test_r_03b_b4_stage2a_adversarial_and_d03_reconciliation.gd` | `test_obs02_canonical_d03_09_admin_exclusion_and_d03_10_cut_auth_preservation` | `cancel_current_order(REASON_CANCELLED)` persiste pós-`MoveOrder` + pós-`D-05`; só limpa com `authorize_selected_category(&"wood")` explícita (`PERSONAL_OTHER` verificado em separado per `B0-Q05 B`) | `PASS` (`38` asserções) | Nenhuma |
| **`D03-10`** | **Preservação de `CutAuthorization` (e progresso de corte) durante espera, pausa e retorno legítimo** *(reconciliado §26.3)* | Crítico | `test_r_03b_b4_stage2a_adversarial_and_d03_reconciliation.gd` + `test_r_03b_b3_q05_return_and_event_correlation.gd` | `test_obs02_canonical_d03_09_admin_exclusion_and_d03_10_cut_auth_preservation` | Mesma instância `CutAuthorization`, `is_valid_for(tree)`, `tree_cut_progress_sec` congelado durante espera/pausa e mantido no retorno com `is_worker_reserved(leader_a)` | `PASS` | Nenhuma |

*Inconsistências reconciliadas em `OBS02`:* (1) `D03-04` agora documenta fielmente `4.0 s` (eliminando referência incorreta a `0.35 s`); (2) `test_r_03b_b3_r1_real_movement_and_return.gd` agora exige `> 2.5 m` tanto no destino (Fase 2) quanto no deslocamento percorrido (Fase 3) e `<= interaction_radius + 0.05` (`1.65 m`) na Fase 6; (3) relatórios históricos (`B3`, `B3-R1`) preservados sem reescrita.

### 4.4 `OBS03` — Evidências Históricas e Integridade
Registro integral salvo em `evidencias\R-03B\B4\01_auditoria_obs\obs03_historical_evidence_audit.txt`:
- Manifesto `B3`: SHA-256 `3B04E52BF2754BFF92AADDA1AFB981A3C770DA374B8730A3FC7B7C63A034F1B4` (`MATCH=True`).
- Manifesto `B3-R1` (`13` entradas): SHA-256 `402487E64EDFE28448E1097F6130F9326D2698F225035E5E16A112E95AEF92B9` (`MATCH=True`, `R1_VERIFY_FAIL=0`).
- Logs `RED` (`RED-A01-D1`, `RED-A01-D2`, `PROBE-3 OK`) e `GREEN` (`NO_DEFECTS`) confirmados byte a byte.
- Tentativa inicial travada do smoke `B3-R1` auditada: defeito **estritamente instrumental** no script auxiliar `b3_r1_main_scene_smoke.gd:154` (`S22` chamou `disp.get_pending_interruption_classification_count()` após `vp.queue_free()` -> `'previously freed'`, sem watchdog), **não** defeito de produção; correção preservou 100% das asserções materiais (`22/22 PASS`).
- Registro de continuidade do handoff original de 28/11/2026: `30` arquivos totais (`9` docs de orientação, `20` fontes históricas, `1` manifesto SHA-256 com `29` entradas verificadas) — distinto do manifesto externo `B3-R1` de `13` entradas; ZIP e manifestos históricos preservados intactos.

---

## 5. Matriz Consolidada de Contratos por Criticidade (`A01`–`H01`)

| ID | Contrato | Crit. | Suítes / Evidências Comprobatórias (`SHA_TESTED`) | Status Técnico |
|---|---|---|---|---|
| **A01** | Protagonistas originais (`leader_a/b.tres`) | Crítico | `test_r_03b_b1_founding_house_permissions.gd` (`test_a01`, `28` ass.) | **PASS** |
| **A02** | Descendente direto e cônjuge externo (`is_original_founder == false`) | Crítico | `test_r_03b_b1_founding_house_permissions.gd` (`test_a02`, `14` ass.) | **PASS** |
| **A03** | Inspeção somente leitura de morador comum (`B0-Q01 A`) | Crítico | `test_r_03b_b1_authority_and_dispatch_lease.gd` (`test_a03_a06`, `35` ass.) + `S14` + PNGs GPU | **PASS** |
| **A04** | Seleção mista pré-planejamento (`B0-Q02 A`) | Crítico | `test_r_03b_b1_authority_and_dispatch_lease.gd` (`test_a04`, `17` ass.) | **PASS** |
| **A05** | Barreira direta em `Unit` + negação default restritiva (`B0-A02`/`B1-A03`) | Crítico | `test_r_03b_b1_authority_and_dispatch_lease.gd` (`test_a05`, `20` ass.) + `test_b1_a03` (`30` ass.) | **PASS** |
| **A06** | `Worker3`/`Worker4` como moradores comuns temporários (`B0-Q03 B`) | Crítico | `test_r_03b_b1_authority_and_dispatch_lease.gd` (`test_a03_a06`) + `S14`/`S25` | **PASS** |
| **A07** | `DispatchLease` no `CommunityWorkBoard` (`F01`/`B1-A02`) | Crítico | `test_r_03b_b1_authority_and_dispatch_lease.gd` (`test_a07`, `45` ass. + `test_b1_a02`, `28` ass.) | **PASS** |
| **B01** | `BABY` bloqueado em todas as 3 camadas (`DEC-04`) | Crítico | `test_r_03b_b1_founding_house_permissions.gd` + `test_b01_b02` (`10` ass.) | **PASS** |
| **B02** | `CHILD` (`MOVE`/`GATHER_FOOD`/`DELIVER` ok se Fundadora; pesadas recusadas, `B0-A01`) | Crítico | `test_r_03b_b1_founding_house_permissions.gd` (`46` ass.) + `test_b01_b02` + `test_strict_four_category` | **PASS** |
| **B03** | `YOUTH`/`ADULT` + invariantes cruzados `is_valid()` | Alto | `test_r_03b_b1_founding_house_permissions.gd` (`test_character_definition_defaults...`, `16` ass.) | **PASS** |
| **C01** | Soberania pessoal + 4 modos `ControlMode` | Crítico | `test_r_03b_b2_control_mode_and_f03_unit.gd` + `test_r_03b_b2_control_mode_f03_and_reentrancy.gd` | **PASS** |
| **C02** | Protocolo `F03`, 12 cenários reentrância, contrato ratificado `B2-R2`, Etapa 2A adversarial (`OBS01`) | Crítico | `test_r_03b_b2_*` + `test_r_03b_b2_r1_*` + `test_r_03b_b2_r2_*` + `test_r_03b_b3_r1_correlation_*` + `test_r_03b_b4_stage2a_*` | **PASS** |
| **D01** | Espera `D-05` somente após `MoveOrder` pessoal `SUCCEEDED` (`B0-Q04 A`) | Crítico | `test_r_03b_b3_d05_wait_timer_and_pause.gd` (`test_d01`, `65` ass.) | **PASS** |
| **D02** | Pausa cooperativa, durações `3/8/15 s`, callbacks obsoletos, zero timer em `COMMUNITY` (`B0-Q06 A`) | Crítico | `test_r_03b_b3_d05_wait_timer_and_pause.gd` (`test_d02`, `36` ass.) + `test_b4_d05_calibration...` (`26` ass.) | **PASS** |
| **D03** | Matriz completa `D03-01`–`D03-10` + movimento real + reserva efetiva (`OBS01`/`OBS02`) | Crítico | `test_r_03b_b3_q05_*` + `test_r_03b_b3_r1_*` + `test_r_03b_b4_stage2a_*` | **PASS** |
| **E01-B1** | Autoridade real de recuperação `F02` (`T1a`/`T1b`, bloqueio transacional, `entry.manual`) | Crítico | `test_r_03b_b1_recovery_authority.gd` (`4/4`, `105` ass.) + `test_r_03b_b2_r3_*` (`59` ass.) | **PASS** |
| **E01-B3** | Recuperação explícita `T1c` em espera, recusa auto/forjada, `entry.manual` pós-`D-05` | Crítico | `test_r_03b_b3_recovery_t1c_and_hud.gd` (`test_e01_b3`, `41` ass.) | **PASS** |
| **E02** | Conservação econômica regional `D0-A04` nos 8 compartimentos | Crítico | `test_r_03a_d3_3_regional_conservation.gd` (`1.147` ass.) + `test_r_03b_b3_*` + `test_r_03b_b4_*` + `S16` | **PASS** |
| **F01** | Teardown controlado, recusa por obrigação material, reconciliação `B2-R3`, remoção/reconfiguração | Crítico | `test_r_03b_b2_r2_*` + `test_r_03b_b2_r3_*` + `test_r_03b_b3_d05_*` (`test_f01`) + `S17`/`S22`/`S23`/`S24` | **PASS** |
| **G01** | HUD discreta sem cronômetro/polling, coexistência de banners (`720p`/`1080p`) | Alto | `test_r_03b_b3_recovery_t1c_and_hud.gd` (`test_g01`) + `test_t3_6_4_cancellation_ui.gd` + `8/8` PNGs GPU | **PASS (técnico; aguarda aceite humano `HB-08`)** |
| **H01** | Validação estática, regressão integral `110/110` e benchmarks CA UHD 620 | Crítico / Alto | `validate.ps1` (`238/238`), `-Segmented` (`110/110`, `778/778`), benchmarks `B4` (`9/9` steady-state `< 16.7 ms` CA, `0 > 100 ms`), ressalva sintética `D2-P01` submetida | **PASS (regressão e steady-state) / RESSALVA SUBMETIDA (`D2-P01` quadro único)** |

---

## 6. Regressão Automatizada Integral, Validação Estática e Smoke (`SHA_TESTED`)

### 6.1 Validação Estática (`04_validation/validate.log`)
- **Comando:** `.\tools\validate.ps1`
- **Resultado:** **`Validation PASSED (0 errors, 0 warnings, 238 scripts checked)`**, `VALIDATE_EXIT=0`, `DIFF_CHECK_EXIT=0`, `DOCS_DESIGN_IMPORT_COUNT=0`.

### 6.2 Regressão Segmentada Integral Deduplicada (`05_full_regression/full_segmented_regression.log`)
- **Comando:** `.\tools\run_tests.ps1 -Segmented -MaxIntegrationPerGroup 1 -GroupTimeoutSeconds 240`
  *(Justificativa operacional de `-GroupTimeoutSeconds 240`: igual à `R-03A D4-R2` e `R-03B B3` para acomodar suítes de integração com múltiplos rebakes de NavMesh e ciclos físicos reais sem falsos timeouts.)*
- **Resultado exato:**
  - **Lotes:** **`80/80 PASS`** (`unit` + `integration-01`..`integration-79`)
  - **Suítes descobertas / executadas únicas:** **`Discovered=110 | ExecutedUnique=110 | Duplicates=0 | Missing=0`** *(+1 suíte permanente `B4` sobre as `109` da `B3-R1`)*
  - **Testes:** **`778/778 PASS` (`Failed=0 | SuiteErrors=0`)**
  - **Asserções:** **`35.831`**
  - **Duração:** `SumGodotElapsed = 1.687.898,8 ms` (~28,1 min) | `TotalWallElapsed = 1.806.582,2 ms` (~30,1 min)
  - **`SEGMENTED_EXIT = 0`**
- **Tentativa anterior malsucedida registrada com transparência:** na verificação focal pré-regressão (`task-2899`), `test_b4_d05_calibration_values_propagation_and_pause_instrument` detectou chamada inexistente `toggle_hud_pause()` em `D2SimulationPauseController` (o método real é `request_pause`/`release_pause(REASON_HUD_PAUSE)`). Corrigido em `src/main/main.gd` e na suíte antes da validação final e da regressão integral `110/110`.

### 6.3 Smoke Estendido de 26 Pontos e Teardown Controlado (`06_smoke/smoke.log` & `smoke_summary.json`)
- **Resultado:** **`26/26 PASS` (`SMOKE_B4_OK=True`, `EXIT=0`, `ERR=False`, `WARN=False`, `STRAY_GODOT_PROCESSES=0`)**:
  - `S01`–`S22`: preservados integralmente de `B3-R1` com adição de `tree.is_worker_reserved(leader_a)` em `S08`/`S09`/`S12`.
  - `S23`: recusa legítima de `preflight_economic_teardown()` e `request_controlled_teardown()` quando `LeaderA` carrega alimento (`ok=false`, `reason="pending_material_obligation"` — zero falso sucesso).
  - `S24`: entrega física ao acampamento seguida de `request_controlled_teardown()` aprovado (`ok=true`, `0` classificações pendentes — `B2-R3`).
  - `S25`: `Worker3`/`Worker4` removidos com segurança via `remove_temporary_workers_safely()`.
  - `S26`: padrão provisório `8.0 s` e `use_d2_2_hud == false` preservados intactos.

---

## 7. Benchmarks Gráficos Reais em CA (`07_benchmarks/`)

### 7.1 Ambiente e Condições Verificadas
- **Hardware / GPU efetivamente utilizada pela Godot:** `Intel(R) UHD Graphics 620` (`OpenGL API 3.3.0 - Build 30.0.101.1339 - Compatibility`), `Intel(R) Core(TM) i7-8650U CPU @ 1.90GHz`.
- **Engine / Renderer:** `Godot 4.7.2.stable.official.ed1daf0bf`, `gl_compatibility`, `Jolt Physics`.
- **Alimentação:** **`CA` contínua confirmada** (`POWER_BEFORE: Status=2 (58%/86%)`, `POWER_AFTER: Status=2 (60%/87%)`, `POWER_END: Status=2 (61%/88%)`, esquema `Equilibrado`).
- **Parâmetros:** janela real (`1280×720` e `1920×1080`), **`VSYNC_DISABLED`**, zero `--fixed-fps`, `Engine.time_scale = 1.0`, aquecimento `3,0 s` (cold boot `228,8–299,5 ms` separado do steady state), `3,5–4,0 s` por cenário.

### 7.2 Matriz de 10 Cenários Representativos `B4` (`bench_b4_*.json`, `bench_b4_all.log`)

#### A. `1280×720` (CA — 2 execuções)
| Cenário | Amostras (R1 / R2) | FPS Médio | `p50` (ms) | `p95` (ms) R1 / R2 | `max` (ms) | `>16,7 ms` | `>100 ms` | `phys` / `nav` (ms) | Draw Calls | Meta `<= 16,7 ms` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| `B4-S01` MainScene ociosa | `1143 / 1136` | `285,6 / 283,8` | `3,34 / 3,29` | **`5,037 / 4,913`** | `7,94 / 6,24` | `0 / 0` | **`0 / 0`** | `1,82/1,22` · `0,93/0,24` | `206,0` | **PASS** |
| `B4-S02` Fundadores + Workers temp. | `967 / 1071` | `241,4 / 267,7` | `3,97 / 3,48` | **`5,923 / 4,983`** | `8,50 / 7,47` | `0 / 0` | **`0 / 0`** | `1,66/0,26` · `1,49/0,22` | `288,5` | **PASS** |
| `B4-S03` Múltiplas fontes/categorias | `863 / 945` | `215,7 / 236,2` | `4,37 / 3,71` | **`6,890 / 6,620`** | `29,45 / 9,51` | `1 / 0` | **`0 / 0`** | `2,64/0,31` · `2,69/0,20` | `306,1` | **PASS** |
| `B4-S04` 6 árvores c/ pedra & alimento | `820 / 821` | `204,9 / 205,1` | `4,04 / 3,97` | **`9,786 / 10,134`** | `35,26 / 31,93` | `24 / 23` | **`0 / 0`** | `14,46/0,22` · `12,12/3,35` | `294,7` | **PASS** |
| `B4-S05` Interrupção pessoal e retorno | `872 / 931` | `217,9 / 232,7` | `4,23 / 3,97` | **`6,800 / 6,188`** | `33,23 / 30,61` | `1 / 1` | **`0 / 0`** | `2,85/0,22` · `2,22/0,25` | `281,8` | **PASS** |
| `B4-S06` Expirações simultâneas `D-05` | `896 / 766` | `255,9 / 218,8` | `3,67 / 4,45` | **`5,427 / 6,376`** | `10,74 / 9,92` | `0 / 0` | **`0 / 0`** | `2,11/0,21` · `2,43/0,67` | `281,7` | **PASS** |
| `B4-S07` Cancelamento seletivo c/ outras | `835 / 717` | `238,5 / 204,6` | `3,80 / 4,39` | **`5,780 / 7,327`** | `15,66 / 20,62` | `0 / 5` | **`0 / 0`** | `2,62/0,21` · `4,04/1,67` | `297,6` | **PASS** |
| `B4-S08` Construção e recuperação legada | `887 / 855` | `253,3 / 244,1` | `3,57 / 3,81` | **`6,068 / 6,096`** | `8,64 / 10,57` | `0 / 0` | **`0 / 0`** | `2,72/0,24` · `2,97/0,36` | `258,3` | **PASS** |
| `B4-S09` Pausa e retomada | `1009 / 809` | `288,2 / 231,1` | `3,38 / 4,06` | **`4,469 / 6,104`** | `7,29 / 38,64` | `0 / 1` | **`0 / 0`** | `0,91/0,21` · `1,22/0,24` | `255,0` | **PASS** |
| `B4-S10` Teardown controlado *(separado)* | — | — | — | `call: 0,138 / 0,157 ms` | `total: 15,87 / 16,05 ms` | — | — | `ok=false (pending_material_obligation)`* | — | **Registrado** |

#### B. `1920×1080` (CA — 3 execuções + Mediana)
| Cenário | `p95` R1 / R2 / R3 (ms) | **Mediana `p95` (ms)** | FPS Médio (R1–R3) | `max` pior (ms) | `>100 ms` | `phys` med (ms) | Draw Calls | Meta `<= 16,7 ms` |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| `B4-S01` MainScene ociosa | `8,122 / 8,204 / 8,476` | **`8,204`** | `153,8–155,6` | `14,775` | **`0`** | `0,951` | `206,0` | **PASS** |
| `B4-S02` Fundadores + Workers temp. | `10,289 / 10,776 / 7,258` | **`10,289`** | `132,5–168,0` | `15,788` | **`0`** | `3,093` | `288,4` | **PASS** |
| `B4-S03` Múltiplas fontes/categorias | `14,310 / 9,159 / 8,971` | **`9,159`** | `123,9–157,9` | `35,959` | **`0`** | `3,006` | `306,1` | **PASS** |
| `B4-S04` 6 árvores c/ pedra & alimento | `16,766 / 13,592 / 12,866` | **`13,592`** | `124,2–159,3` | `70,326` | **`0`** | `10,614` | `294,7` | **PASS (mediana)** |
| `B4-S05` Interrupção pessoal e retorno | `11,281 / 10,252 / 8,964` | **`10,252`** | `141,3–159,5` | `18,433` | **`0`** | `3,339` | `281,9` | **PASS** |
| `B4-S06` Expirações simultâneas `D-05` | `10,805 / 11,796 / 8,911` | **`10,805`** | `134,5–157,4` | `23,013` | **`0`** | `2,901` | `281,8` | **PASS** |
| `B4-S07` Cancelamento seletivo c/ outras | `12,614 / 13,582 / 8,131` | **`12,614`** | `114,0–164,9` | `53,168` | **`0`** | `5,043` | `297,6` | **PASS** |
| `B4-S08` Construção e recuperação legada | `11,496 / 8,518 / 9,111` | **`9,111`** | `136,2–158,1` | `32,566` | **`0`** | `4,647` | `258,3` | **PASS** |
| `B4-S09` Pausa e retomada | `10,528 / 9,609 / 8,431` | **`9,609`** | `136,0–157,1` | `16,791` | **`0`** | `1,764` | `255,0` | **PASS** |
| `B4-S10` Teardown controlado *(separado)* | `call: 0,240 / 0,126 / 0,268 ms` | `total: 24,595 ms` | — | `36,227` | — | `ok=false (pending_material_obligation)`* | — | **Registrado** |

*\*Nota metodológica `B4-S10`: no encadeamento de cenários do benchmark, trabalhadores ainda retinham carga coletada de `B4-S02..S07`, fazendo `request_controlled_teardown()` recusar legitimamente com `pending_material_obligation` em `0,13–0,27 ms`; o encerramento limpo completo (`ok=true`) foi validado em `Smoke S17` e `S24`.*

### 7.3 Comparação Direta com Baseline `R-03A D4-R2` (`run_d2_p01_benchmark.gd`, CA)

| Subcenário `D2-P01` (`cancel_frame p95`) | Baseline `R-03A D4-R2` (`720p` / `1080p`) | **`R-03B B4` R1 (`720p` / `1080p`)** | **`R-03B B4` Repro 2 (`720p` / `1080p`)** | Diagnóstico |
|---|---:|---:|---:|---|
| `STEADY_BEFORE` / `STEADY_AFTER` | `~4–6 ms` / `~6–8 ms` | `6,02 / 5,09 ms` · `8,00 / 8,63 ms` | `4,71 / 4,83 ms` · `7,26 / 9,83 ms` | Equivalente (`< 10 ms`) |
| `1_TREE_SINGLE` | `< 16,7 ms` | `8,584 ms` / `9,034 ms` | — | **PASS** |
| `6_TREES_LARGEST_BATCH` | `< 16,7 ms` | `11,967 ms` / `13,977 ms` | — | **PASS** |
| `4_ROCKS_BATCH` | `< 16,7 ms` | `13,369 ms` / `15,737 ms` | — | **PASS** |
| `4_BUSHES_BATCH` | `< 16,7 ms` | `15,661 ms` / `10,922 ms` | — | **PASS** |
| `6_TREES_IN_HETEROGENEOUS_14SEL` | `< 16,7 ms` | `10,954 ms` / `13,230 ms` | — | **PASS** |
| **`6_TREES_KEEPING_STONE_FOOD_ACTIVE`** | **`16,445 ms` / `19,879 ms`** *(exceção exclusiva `R-03A`)* | **`29,031 ms` / `22,033 ms`** (`sync: 6,66 / 5,85 ms`, `hud_refreshes=1`) | **`18,553 ms` / `24,885 ms`** (`sync: 5,13 / 6,25 ms`, `hud_refreshes=1`) | **NÃO CONFORME `> 16,7 ms` (transiente de quadro único reproduzido — SUBMETIDO ao supervisor e proprietário; NÃO aceito unilateralmente)** |

**Análise de causa raiz (`D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE`):** o quadro isolado combina cancelamento síncrono em lote de 6 árvores (`5,1–6,7 ms`, `hud_refreshes=1` ótimo) + redistribuição imediata diferida no mesmo quadro das 8 tarefas remanescentes de pedra/alimento, somando ~`+1,8–2,5 ms` das verificações de autoridade `R-03B` (`UnitControlPermissions`, `DispatchLease`, `ControlMode`) sobre a limitação histórica de `16,4–19,9 ms` já existente na `R-03A`. No uso contínuo (`B4-S04` steady state), a mediana em `1080p` CA permanece em **`13,592 ms` (`< 16,7 ms`, `0 > 100 ms`)**. Otimização arquitetural de amortização multi-frame do dispatcher está fora do escopo focal `B4`, sendo o achado formalmente submetido ao proprietário.

---

## 8. Validação Visual Real via GPU (`08_visual/`)

Executada em janela real na `Intel(R) UHD Graphics 620` (`OpenGL 3.3.0`, `use_d2_2_hud = false` preservado), **`8/8` PNGs gerados e inspecionados visualmente**:
1. `b4_1280x720_01_founder_community_working.png` / `b4_1920x1080_01_founder_community_working.png`: `Leader A` com rótulo `"Trabalho comunitário"`, banner superior `"Leader A indo cortar madeira."`, laje contextual `[Machado 1 ✓]` + selo `×`.
2. `b4_1280x720_02_founder_personal_active.png` / `b4_1920x1080_02_founder_personal_active.png`: `Leader A` com rótulo `"Ordem pessoal"`, marcador de destino no terreno e banner `"Aguardando trabalhador disponível."`.
3. `b4_1280x720_03_founder_post_move_wait.png` / `b4_1920x1080_03_founder_post_move_wait.png`: `Leader A` com rótulo discreto **`"Aguardando retorno"`** e **zero contagem regressiva / dígitos numéricos**, coexistindo com banner superior sem sobreposição.
4. `b4_1280x720_04_community_readonly_and_denial.png` / `b4_1920x1080_04_community_readonly_and_denial.png`: `Worker3` com rótulo **`"Morador — somente leitura"`** e feedback breve superior **`"Moradores da comunidade não recebem comandos diretos."`**.

*(Homologação visual permanece **PENDENTE** até inspeção presencial do proprietário em `HB-08`.)*

---

## 9. Comandos PowerShell Prontos para o Proprietário e Calibração Experimental `D-05` (`3 / 8 / 15 s`)

> **Onde abrir o PowerShell:** abra o PowerShell do Windows (ou terminal VS Code) e execute sempre primeiro o `Set-Location` abaixo. **Não** é necessário editar nenhum código, `.tscn`, `.tres` ou `project.godot`.

### 9.1 Conferência da Candidata antes de Jogar
```powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
git branch --show-current
git rev-parse HEAD
git status --short
```
- **O que esperar:** branch `feat/r-03b-founding-house-control-mode`, SHA publicado da candidata `B4`, saída de `git status --short` vazia.

### 9.2 Execução Padrão (`8 s` provisório — `HB-01`, `HB-02`, `HB-03`, `HB-04`, `HB-07`, `HB-08`)
- **Em `1280×720`:**
```powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
.\tools\run_game.ps1 -Resolution '1280x720'
```
- **Em `1920×1080`:**
```powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
.\tools\run_game.ps1 -Resolution '1920x1080'
```

### 9.3 Calibração Experimental `D-05` (`HB-05`: `3 s`, `8 s` e `15 s`)
Todos os três comandos executam a **`MainScene` real** sem alterar arquivos do projeto e exibem no terminal a confirmação `[R-03B D-05] experimental_personal_post_move_wait_sec = X.0 s (CLI)`. Para trocar de intervalo, feche a janela do jogo pelo botão **`X`** (ou `Alt+F4`) e cole o comando seguinte:

- **Experiência A — `3 segundos`:**
```powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
.\tools\run_game.ps1 -Resolution '1280x720' -PostMoveWaitSec 3
```
- **Experiência B — `8 segundos`:**
```powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
.\tools\run_game.ps1 -Resolution '1280x720' -PostMoveWaitSec 8
```
- **Experiência C — `15 segundos`:**
```powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
.\tools\run_game.ps1 -Resolution '1280x720' -PostMoveWaitSec 15
```
*(Substitua `'1280x720'` por `'1920x1080'` se desejar testar em Full HD.)*

### 9.4 Teste de Pausa durante Espera (`HB-06` — Instrumento Temporário Opt-In)
> **Transparência obrigatória (`HB-06`):** como a HUD ativa preserva `use_d2_2_hud = false` até `R-05B`, ainda **não existe botão de pausa na HUD legada**. Para permitir testar `HB-06` sem antecipar `R-05B` nem alterar a HUD padrão, o parâmetro opt-in `-EnableTestPauseKey` habilita a tecla **`P`** ligada ao controlador cooperativo homologado `D2SimulationPauseController` (somente quando este comando é usado).

```powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
.\tools\run_game.ps1 -Resolution '1280x720' -PostMoveWaitSec 8 -EnableTestPauseKey
```
- **Confirmação no terminal:** `[R-03B HB-06] B4 test pause hotkey enabled (P key -> cooperative D2SimulationPauseController)`. Ao pressionar **`P`**, aparece o aviso superior `"Simulação pausada (pressione P para retomar — teste HB-06)"`.

---

## 10. Protocolo de Aceite Humano `HB-01`–`HB-08` (Todos `PENDENTE`)

> **Importante:** não é necessário repetir os `8` cenários `M1`–`M8` já homologados da `R-03A`. Todos os cenários abaixo estão inicialmente **`PENDENTE`** e podem ser executados gradualmente.

### `HB-01` — Fundadores (`LeaderA`/`LeaderB`) × Moradores Comuns (`Worker3`/`Worker4`)
- **Criticidade:** Crítica (`B0-Q01 A`, `B0-Q03 B`).
- **Objetivo:** Comprovar controle pessoal exclusivo dos fundadores, inspeção somente leitura de moradores comuns e trabalho comunitário contínuo.
- **Pré-condições:** Jogo aberto em `1280×720` via `.\tools\run_game.ps1 -Resolution '1280x720'`.
- **Passos:**
  1. Selecione `LeaderA` (clique esquerdo) e clique com o botão direito no chão para movê-lo.
  2. Pressione `F8` se a barra inferior direita temporária não estiver visível e clique em **`+ Workers C4`** para criar `Worker3` e `Worker4`.
  3. Clique esquerdo em `Worker3` e observe o painel inferior esquerdo.
  4. Com `Worker3` selecionado, clique com o botão direito no chão (e depois numa árvore).
  5. Selecione `2` árvores com `Shift+clique` e autorize madeira na barra central inferior (`[Machado 2]`). Observe `Worker3`/`Worker4` trabalhando.
- **Resultado esperado:** `LeaderA` obedece normalmente; `Worker3` é inspecionável com rótulo **`Morador — somente leitura`**; clique direito em `Worker3` é recusado com aviso breve **`"Moradores da comunidade não recebem comandos diretos."`** sem mover `Worker3`; `Worker3` e `Worker4` participam normalmente da coleta comunitária autorizada.
- **Falha:** `Worker3`/`Worker4` obedecerem clique direito pessoal; não poderem ser selecionados para leitura; ou não trabalharem em tarefas comunitárias.
- **Reiniciar cenário:** Fechar a janela (`X`) e rodar novamente o comando.
- **Observações:** `______________________________________________________________`

### `HB-02` — Seleção Mista (Fundador + Morador Comum)
- **Criticidade:** Alta (`B0-Q02 A`).
- **Objetivo:** Comprovar que numa seleção mista apenas fundadores se movem e moradores comuns mantêm sua tarefa comunitária intacta.
- **Pré-condições:** `Worker3` criado (`+ Workers C4`) e trabalhando em uma árvore/rocha autorizada.
- **Passos:**
  1. Arraste uma caixa de seleção (sem `Shift`) englobando **`LeaderA` e `Worker3`** ao mesmo tempo.
  2. Clique com o botão direito em uma área livre do terreno.
- **Resultado esperado:** Apenas `LeaderA` se desloca até o ponto clicado; `Worker3` **não** interrompe sua coleta comunitária nem entra na formação de movimento.
- **Falha:** `Worker3` parar de trabalhar ou caminhar até o destino; ou `LeaderA` ser bloqueado por `Worker3` estar na seleção.
- **Reiniciar cenário:** Autorizar nova fonte se necessário ou reiniciar o jogo.
- **Observações:** `______________________________________________________________`

### `HB-03` — Interrupção de Coleta, Preservação de Carga e Retorno à Mesma Árvore
- **Criticidade:** Crítica (`B0-Q05 B`, `OBS01`).
- **Objetivo:** Comprovar interrupção imediata, preservação da mochila, espera `D-05` pós-chegada e retorno automático à mesma árvore ainda autorizada.
- **Pré-condições:** Jogo recém-aberto (`8 s` padrão); somente `LeaderA` e `LeaderB` no mapa (envie `LeaderB` para longe se quiser observar `LeaderA` sozinho).
- **Passos:**
  1. Selecione **uma única árvore** e clique em `[Machado 1]` para autorizar madeira.
  2. Espere `LeaderA` iniciar o corte (ou derrubar e pegar madeira na mochila — observe o painel inferior esquerdo).
  3. Selecione `LeaderA` e clique com o botão direito em um ponto distante no chão.
  4. Observe `LeaderA` durante a caminhada e após chegar ao destino.
  5. Aguarde ~`8 segundos` sem clicar em novas ordens para `LeaderA`.
- **Resultado esperado:**
  - *Observável pelo jogador:* resposta imediata (`Ordem pessoal`), carga na mochila preservada, ao chegar ao destino muda para **`Aguardando retorno`** (sem cronômetro numérico), permanece parado ~`8 s` e retorna automaticamente à **mesma árvore** retomando o corte/coleta.
  - *Garantias internas já comprovadas nos testes automatizados (`test_r_03b_b3_r1_real_movement_and_return.gd`):* liberação real da vaga (`is_worker_reserved == false`) na interrupção, zero reserva prematura durante caminhada/espera, reaquisição efetiva (`is_worker_reserved == true`) no retorno e conservação econômica regional `D0-A04`.
- **Falha:** Carga sumir; `Aguardando retorno` aparecer antes de chegar; aparecer contagem regressiva de segundos; ou `LeaderA` nunca retornar à árvore ainda autorizada após ~`8 s`.
- **Reiniciar cenário:** Fechar a janela (`X`) e abrir novamente.
- **Observações:** `______________________________________________________________`

### `HB-04` — Cancelamento Seletivo e Nova Ordem Pessoal Durante a Espera
- **Criticidade:** Crítica (`B0-Q04 A`, `B0-Q05 B`).
- **Objetivo:** Confirmar que tarefa cancelada nunca ressuscita após `D-05` e que nova ordem pessoal cancela a espera imediatamente.
- **Pré-condições:** Jogo aberto (`8 s` padrão).
- **Passos:**
  1. Autorize uma árvore, deixe `LeaderA` ir até ela, e envie `LeaderA` para longe com botão direito até entrar em **`Aguardando retorno`**.
  2. **Durante** os `8 s` de espera, clique na árvore e clique no selo **`×`** acima do ícone de madeira para cancelar a tarefa.
  3. Aguarde passar mais de `8 s` observando `LeaderA`.
  4. Em seguida, autorize outra fonte, interrompa `LeaderA` com botão direito até entrar em **`Aguardando retorno`** novamente e, após ~`2 s` de espera, dê um **segundo** clique direito em outro ponto do terreno.
- **Resultado esperado:** Na parte 1, ao fim dos `8 s` `LeaderA` volta a `Trabalho comunitário` (ocioso) e **não** reativa a árvore cancelada; na parte 2, o segundo clique direito cancela a espera na hora (`Ordem pessoal`), `LeaderA` caminha ao novo destino e só inicia nova espera de `8 s` ao chegar lá.
- **Falha:** Árvore cancelada voltar a ser cortada; ou a primeira espera expirar no meio da segunda caminhada puxando `LeaderA` de volta.
- **Reiniciar cenário:** Fechar e reabrir o jogo.
- **Observações:** `______________________________________________________________`

### `HB-05` — Calibração Empírica de `D-05` (`3 s`, `8 s` e `15 s`)
- **Criticidade:** Média (decisão de design exclusiva do proprietário — `B0-Q06 A`).
- **Objetivo:** Experimentar e comparar a sensação de ritmo com `3 s`, `8 s` e `15 s` em condições equivalentes, sem escolha prévia.
- **Comandos PowerShell:** usar os 3 comandos da Seção 9.3 (`-PostMoveWaitSec 3`, `8` e `15`), fechando a janela entre cada rodada.
- **Passos (repetir em cada um dos 3 valores):**
  1. Autorize múltiplas fontes (ex.: `2` árvores + `1` pedra + `1` alimento).
  2. Dê movimentos curtos e longos para `LeaderA` e `LeaderB` com botão direito.
  3. Observe quanto tempo o fundador fica sob sua disposição após chegar e quão natural é o retorno automático ao trabalho comunitário.
  4. Experimente dar uma nova ordem antes de o intervalo acabar.
- **Critérios de avaliação pessoal:** liberdade de controle, sensação de interferência, fluidez, produtividade comunitária e naturalidade do retorno.
- **Observações `3 s`:** `______________________________________________________________`
- **Observações `8 s`:** `______________________________________________________________`
- **Observações `15 s`:** `______________________________________________________________`
- **Preferência final do proprietário (`PENDENTE`):** `[ ] 3 s` · `[ ] 8 s` · `[ ] 15 s` · `[ ] Outro/Ajuste`

### `HB-06` — Pausa durante a Espera `D-05`
- **Criticidade:** Alta (`B0-Q06 A`).
- **Objetivo:** Comprovar que a pausa congela o tempo restante de `D-05` sem deixá-lo expirar enquanto pausado.
- **Comando PowerShell:**
```powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
.\tools\run_game.ps1 -Resolution '1280x720' -PostMoveWaitSec 8 -EnableTestPauseKey
```
- **Passos:**
  1. Autorize `1` árvore, deixe `LeaderA` trabalhar e envie `LeaderA` para longe com botão direito.
  2. Assim que `LeaderA` chegar ao destino e o painel mostrar **`Aguardando retorno`**, pressione **`P`** para pausar a simulação.
  3. Mantenha o jogo pausado por **mais de `10 segundos`** (superior aos `8 s` configurados).
  4. Pressione **`P`** novamente para despausar e observe `LeaderA`.
- **Resultado esperado:** Durante os `10+ s` pausado, `LeaderA` permanece em `Aguardando retorno` sem expirar; ao despausar, ainda aguarda os segundos restantes (~`6–8 s`) antes de retornar à árvore.
- **Falha:** `LeaderA` retornar imediatamente no primeiro segundo após despausar (indicando que o tempo correu durante a pausa).
- **Reiniciar cenário:** Fechar (`X`) e rodar novamente o comando.
- **Observações:** `______________________________________________________________`

### `HB-07` — Coexistência com Construção Legada e Recuperação (`P-REC-1`)
- **Criticidade:** Crítica (`B0-A03`, `P-REC-1`). *(Nota: preserva as pendências históricas `D3-04`/`D3-07` até `R-04C`; não homologa construção legada definitivamente.)*
- **Objetivo:** Confirmar que construção do Abrigo Básico, cancelamento, recuperação `T1b` e respeito à interrupção pessoal (`entry.manual`) continuam funcionando sem perda de recursos.
- **Pré-condições:** Jogo aberto em `1280×720`.
- **Passos:**
  1. Colete madeira/pedra suficientes até o acampamento ter recursos para um **Abrigo Básico** (ou use o fluxo de colocação **`[Construir]` / `F6`**).
  2. Posicione o canteiro do **Abrigo Básico** e clique com botão direito no canteiro com `LeaderA` selecionado para construir/transportar.
  3. Enquanto `LeaderA` estiver levando material ou construindo, selecione o canteiro e cancele a obra.
  4. Observe `LeaderA` iniciando a recuperação automática (`Trabalho comunitário · Recuperação`) para devolver materiais ao acampamento.
  5. Interrompa `LeaderA` durante a recuperação com um clique direito no chão e observe que ele respeita sua ordem pessoal sem perder a carga e sem forçar recuperação automática contra sua vontade.
- **Resultado esperado:** Construção funciona para fundadores; cancelamento aciona recuperação limpa; ordem pessoal interrompe e mantém mochila/custódia sem perda ou duplicação de recursos.
- **Falha:** Travamento ao cancelar canteiro; sumiço de madeira/pedra; ou recuperação automática sequestrar `LeaderA` após interrupção manual.
- **Observações:** `______________________________________________________________`

### `HB-08` — Interface (`720p` e `1080p`), Remoção de Workers Temporários e Encerramento Limpo
- **Criticidade:** Alta (`B0-Q07 A`, `B0-A05`).
- **Objetivo:** Verificar legibilidade visual em `720p` e `1080p`, ausência de cronômetro regressivo, câmera, `Esc`, remoção segura de `Worker3`/`Worker4` e saída sem erros.
- **Comandos PowerShell:** testar em `1280x720` e `1920x1080` (Seção 9.2).
- **Passos:**
  1. Verificar painéis, rótulos discretos (`Trabalho comunitário`, `Ordem pessoal`, `Aguardando retorno`, `Morador — somente leitura`), banners superiores e ausência total de contagem regressiva numérica em `720p` e `1080p`.
  2. Testar câmera (WASD/zoom/arraste) e tecla `Esc` (limpa seleção sem cancelar tarefas).
  3. Com `Worker3` e `Worker4` ociosos e de mochila vazia, clicar em **`- Workers C4`** para removê-los com segurança.
  4. Fechar a janela do jogo pelo botão **`X`** e confirmar que o PowerShell retorna sem mensagens de erro (`SCRIPT ERROR` / `ERROR:`) nem processos Godot remanescentes.
- **Resultado esperado:** Interface nítida sem sobreposições em ambas as resoluções, zero cronômetro regressivo, remoção segura funcionando e saída 100% limpa.
- **Falha:** Sobreposição de painéis/banners; contagem numérica de segundos na HUD; erro ao remover workers; ou erro no console ao fechar.
- **Observações:** `______________________________________________________________`

---

## 11. Matriz Inicial de Resultados Humanos (Para Formulário Interativo do Supervisor)

| Cenário | Descrição Resumida | Criticidade | Resultado (`PASS` / `FAIL` / `PENDENTE` / `NÃO VERIFICADO`) | Observações do Proprietário |
|---|---|---|---|---|
| **`HB-01`** | Fundadores × `Worker3`/`Worker4` somente leitura | Crítica | **`PENDENTE`** | |
| **`HB-02`** | Seleção mista pré-planejamento | Alta | **`PENDENTE`** | |
| **`HB-03`** | Interrupção, mochila e retorno à mesma árvore | Crítica | **`PENDENTE`** | |
| **`HB-04`** | Cancelamento seletivo e nova ordem na espera | Crítica | **`PENDENTE`** | |
| **`HB-05`** | Calibração empírica `D-05` (`3 s` / `8 s` / `15 s`) | Média | **`PENDENTE`** | `3s:` ___ / `8s:` ___ / `15s:` ___ / Preferência: **`PENDENTE`** |
| **`HB-06`** | Pausa durante espera `D-05` (`-EnableTestPauseKey`) | Alta | **`PENDENTE`** | |
| **`HB-07`** | Construção legada e recuperação (`P-REC-1`) | Crítica | **`PENDENTE`** | |
| **`HB-08`** | Integridade visual `720p`/`1080p` e encerramento limpo | Alta | **`PENDENTE`** | |

---

## 12. Limitações, Ressalvas, Bloqueadores e Organização Física

### 12.1 Limitações e Ressalvas Registradas Transparentemente
1. **Ressalva de desempenho sintético submetida (NÃO aceita unilateralmente):** `D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE` (quadro único de cancelamento em lote de 6 árvores mantendo 8 tarefas de pedra/alimento ativas) mediu `18,553–29,031 ms` (`720p`) e `22,033–24,885 ms` (`1080p`) em CA, versus `16,445 / 19,879 ms` na `R-03A D4-R2`. Todos os demais `5/6` cenários `D2-P01` e todos os `9/9` cenários steady-state `B4` ficaram abaixo de `16,7 ms` em `720p` e `1080p` (mediana `1080p` `8,20–13,59 ms`, `0` quadros `> 100 ms`). Submetida para deliberação do supervisor e do proprietário.
2. **Pausa interativa na HUD legada (`HB-06`):** como `use_d2_2_hud = false` permanece preservado até `R-05B`, a HUD ativa não possui botão de pausa; utilizou-se instrumento opt-in `-EnableTestPauseKey` (tecla `P` via `D2SimulationPauseController`), inativo na execução padrão e inventariado para remoção futura.
3. **Pendências históricas preservadas:** `T3.6.4-R1` (`D3-04`/`D3-07`) e aposentadoria de `P-REC-1` reservadas à `R-04C`; ativação de `use_d2_2_hud = true` reservada à `R-05B`; escolha definitiva da duração `D-05` pendente de `HB-05`.
4. **Testes humanos `HB-01`–`HB-08`:** todos **`PENDENTE`** (aguardando execução presencial pelo proprietário).

### 12.2 Estado Atual da Organização Física (`C:\Projetos`)
Elementos do *Dawn of Kin* verificados em `C:\Projetos`:
- `C:\Projetos\Dawn of Kin` — checkout principal permanente (`develop` @ `94c718024359dc7ff8360949313969b3ceaf9776`, `project.godot` protegido intacto).
- `C:\Projetos\Dawn_of_Kin_wt_r_03b` — único worktree temporário ativo da `R-03B` (**preservado disponível** para auditoria e testes humanos).
- `C:\Projetos\Backups` — backups e evidências externas (`evidencias\R-03B\B4\`).
- Zero clones extras, zero worktrees extras, zero processos Godot abandonados, zero `.import` em `docs/design/`.

### 12.3 Plano de Organização Posterior ao Futuro Encerramento Integral da `R-03B` *(NÃO EXECUTADO AGORA)*
A ser executado **somente após** auditoria independente, testes humanos `HB-01`–`HB-08`, definição do intervalo `D-05`, homologação expressa do proprietário e autorização específica de closeout/integração:
1. Homologação definitiva autorizada pelo proprietário (incluindo decisão sobre `D-05` e eventual tratamento de `D2-P01`).
2. Integração autorizada (preferencialmente fast-forward) à `develop`.
3. Atualização segura do checkout principal `C:\Projetos\Dawn of Kin` (preservando `project.godot` local).
4. Validação pós-integração na `develop` (`validate.ps1` + regressão segmentada + smoke).
5. Arquivamento consolidado das evidências finais em `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\CLOSEOUT\`.
6. Classificação e remoção dos artefatos temporários inventariados (`--b4-test-pause-hotkey` / `-EnableTestPauseKey` conforme decisão, scripts scratch).
7. Preservação integral de todas as suítes permanentes de regressão (`tests/unit/` e `tests/integration/`).
8. Remoção controlada e autorizada do worktree dispensável `C:\Projetos\Dawn_of_Kin_wt_r_03b` (sem `--force`).
9. Conferência final da estrutura física em `C:\Projetos` (retornando exclusivamente a `Dawn of Kin` + `Backups`, demais projetos do proprietário intocados).
10. Confirmação de ausência de resíduos e registro normativo final de `R-03B` como `ENCERRADO`.

---

## 13. Critério de Parada Obrigatório (§19)

- **Estado máximo desta entrega:** **`CANDIDATA TÉCNICA B4 — AGUARDANDO AUDITORIA INDEPENDENTE E ACEITE HUMANO`**.
- Nenhuma homologação foi declarada; `develop`, `main` e tags não foram alteradas; o worktree `C:\Projetos\Dawn_of_Kin_wt_r_03b` permanece disponível; `D-05` permanece provisoriamente em `8,0 s` aguardando `HB-05`; **`R-03C`, `R-03D`, `R-04A` e todas as etapas posteriores permanecem bloqueadas.**

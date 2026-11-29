# Dawn of Kin — Relatório Técnico da Candidata `R-03B B4-R2.2 / OPT-2`

**Estado normativo:** `IMPLEMENTADO` · `VALIDADO TECNICAMENTE` · `CANDIDATA TÉCNICA B4-R2.2 / OPT-2 — AGUARDANDO AUDITORIA INDEPENDENTE.`  
*(NÃO auditada, NÃO homologada, NÃO integrada à `develop`/`main`; `R-03C` permanece `BLOQUEADA`.)*

---

## 1. Identificação, Rastreabilidade Git e Referências Protegidas

- **Repositório:** `https://github.com/Julian0s/Dawn-of-Kin`
- **Worktree autorizado:** `C:\Projetos\Dawn_of_Kin_wt_r_03b`
- **Branch candidata existente:** `feat/r-03b-founding-house-control-mode`
- **SHA inicial (`OPT-1` homologada):** `e9d0cefcecc280fe04ed2133fc9228b922b1d131`
- **SHA executável testado (`OPT-2`):** `f29c256f2fb97f45e4c150008e301a0c67ca6e95`
- **SHA remoto final:** commit exclusivamente documental publicado sobre `f29c256f2fb97f45e4c150008e301a0c67ca6e95`, contendo exclusivamente este relatório (`EXECUTABLE_DIFF_NON_DOC_COUNT = 0`, registrado em `10_git_final/git_final_state.json`).
- **Referências protegidas preservadas intactas:**
  - `develop`: `94c718024359dc7ff8360949313969b3ceaf9776`
  - `main`: `25e0a20f1d6a2f10a9e059afe69759fbe263db4a`
  - Tags: `t1-complete` (`2808799`), `t2-complete` (`f7c2459`), `t3-3-complete` (`3c6fc0b`)
  - Checkout principal protegido `C:\Projetos\Dawn of Kin` (`project.godot` SHA-256 `AEEFDA2810DA5C4EDFA9BF5F2A47A5841F8597238C8DAB4C2E202FAF70307613`)
  - Manifestos históricos preservados intactos: B4 (`B37F9D87...406B2C`), B4-R1 Antigravity (`0EA4763A...2FE7DED`), OPT-1 (`12AB88B6...CDE4EF`).

---

## 2. Baseline Residual Medido Pós-`OPT-1` (`e9d0cefcecc280fe04ed2133fc9228b922b1d131`)

Medido via profiler nativo da Godot (`EngineDebugger.profiler_enable("servers", true, [384, false])` em `--headless --fixed-fps 60`, reutilizando `funcoes_contagem.gd` sem alterar código de produção):

| Função (`D2-P01 [2, 6, 4, 4]`, 1 flush, 2 atribuições, 8 tarefas remanescentes) | Chamadas pós-`OPT-1` | `own_ms` (profiler) | `total_ms` (profiler) |
|---|---:|---:|---:|
| `_check_unit_structural_eligibility` | **`22`** | `0,391` | `5,606` |
| `_validate_unit_identity_in_domain` / `validate_unit_identity_in_domain_readonly` | **`26`** | `2,068` | `3,665` |
| `_evaluate_unassigned_task` | `6` | `0,205` | `4,939` |
| `_check_unit_temporary_eligibility` | `22` | `0,104` | `0,835` |
| `_check_task_structural_eligibility` | `25` | `0,172` | `1,509` |
| `_is_economy_busy` | `19` | `0,179` | `2,131` |

### Causa exata da repetição residual
Das `26` chamadas residuais de `_validate_unit_identity_in_domain` pós-`OPT-1` (já reduzidas de `58` na B4 original):
- `6` pertencem a fronteiras de autoridade irredutíveis (`2` em `_try_dispatch_unit_to_task` + `2` em `CommandController._inspect_economic_command` + `2` em `Unit`).
- `6` pertencem às 3 iterações do loop `while` do grupo `stone`, separadas pelos 2 dispatches reais com emissão de sinais.
- **`14` (`63,6%` das 22 chamadas do Dispatcher; `53,8%` das 26 totais)** eram 100% redundantes dentro de um segmento **inteiramente livre de sinais e mutações** entre o fim do `while` do grupo `stone`, as `2` avaliações `_evaluate_unassigned_task` de `stone`, a entrada do grupo `food` (`2` chamadas) e as `4` avaliações `_evaluate_unassigned_task` de `food` (`8` chamadas). Em escala ($W$ trabalhadores, $T_u$ tarefas não atribuídas), esse padrão crescia em $O((G + T_u) \cdot W)$ chamadas ($O((G + T_u) \cdot W^2)$ varreduras internas em `validate_unit_identity`).

---

## 3. Arquivos Alterados no Commit Executável (`f29c256f2fb97f45e4c150008e301a0c67ca6e95`)

| Arquivo | Tipo | Alteração |
|---|---|---|
| `src/rts/community_task_dispatcher.gd` | Produção (único) | `+273 / -30` linhas — cache efêmero local por segmento livre de mutação (`_create_eval_cache`, `_invalidate_eval_cache`, wrappers `*_cached`) + contadores leves somente leitura |
| `tests/integration/test_r_03b_b4_r2_2_opt2_structural_eligibility_cache.gd` | Teste permanente | `+981` linhas — 18 testes de integração (`OPT2-T01` a `OPT2-T18`) |
| `tests/integration/test_r_03b_b4_r2_2_opt2_structural_eligibility_cache.gd.uid` | Metadado Godot | `+1` linha — UID gerado pela Godot |

*Nenhuma alteração* foi feita em `ReservedWithdrawalCoordinator`, `Unit`, `UnitCarryLoad`, `CarryProvenanceLedger`, `CommunityWorkBoard`, `CommandController`, `ConstructionSite`, navegação ou HUD.

---

## 4. Solução Implementada, Prova de Validade/Invalidação e Revalidações Vivas

1. **Cache efêmero estritamente local (`_create_eval_cache()`):** instanciado dentro de `_flush_dispatch()` (variável local; nunca persistido entre frames, nunca armazenado em variável global ou autoridade econômica) e passado explicitamente a `_dispatch_group_tasks()` e `_evaluate_unassigned_task()`.
2. **Entradas armazenadas (chaves puras inteiras, sem alocações de string):**
   - `unit_structural[world_id][uid] -> String` (mundos distintos jamais colidem)
   - `unit_temporary[uid] -> String`
   - `task_structural[uid][(kind << 20) | weight] -> String` (apenas para `ResourceDefinition` válido)
   - `economy_busy[source_id] -> bool` e `region_tx_active[world_id] -> bool`
   - `units: Array[Unit]` (snapshot do segmento; `_collect_sorted_candidates` ordena sempre uma cópia independente por distância euclidiana + `character_id` + `instance_id`)
3. **Preservação rigorosa da precedência em 4 categorias (§6):** `unit_structural` → `task_structural` → `manually_overridden` → `pending_interruption_classification` → `unit_temporary` → `no_worker_slot` → elegível para navegação. Em nenhum ponto `busy` ou qualquer estado temporário é verificado antes da elegibilidade estrutural ou exclusão manual.
4. **Invalidação conservadora total (`_invalidate_eval_cache()`):** limpa 100% do cache em toda fronteira capaz de invocar código externo ou mutar qualquer uma das 18 dependências do §8:
   - Após todo `_try_dispatch_unit_to_task()` (sucesso ou falha).
   - Em `_mark_task_waiting()` sempre que `changed == true` e existir pelo menos 1 listener conectado em `task_waiting` ou (quando `not feedback_text.is_empty()`) em `task_feedback` (verificação capturada **antes** do `emit()`).
   - Em `_mark_task_blocked_reauthorization()`.
   - Após qualquer `_board.close_task()` ou `task_feedback.emit()`.
   - Ao término de `_flush_dispatch()` (descarte automático do escopo local).
5. **Revalidações vivas inalteradas (§9):** `_try_dispatch_unit_to_task()` chama `_check_pre_nav_eligibility(chosen_unit, task)` **sempre ao vivo sem cache** (`_authority_revalidation_count += 1`), seguido integralmente de `DispatchLease` (`begin_task_dispatch`, `validate_dispatch_lease_for_installation`, `commit_task_dispatch`), `CommandController._inspect_economic_command`, `Unit.issue_community_order`, `ReservedWithdrawalCoordinator`, `B2-R2`, `B2-R3`, `B3-R1` e `OPT-1`.
6. **Prova completa das 18 dependências:** registrada em `03_prova_validade/PROVA_VALIDADE_E_INVALIDACAO_OPT2.md`.

---

## 5. Evidência RED → GREEN e Matriz `OPT2-T01` a `OPT2-T18`

- **RED autêntico sobre `OPT-1` (`e9d0cef`):** `18` testes, `244` asserções, **`15 PASS / 3 FAIL`** (`T01`, `T16`, `T17`), `0` SuiteErrors, `0` erros/avisos/vazamentos (`02_red_green/red_run_clean.log`).
- **GREEN final sobre `OPT-2` (`f29c256`):** **`18/18 PASS`**, `257` asserções, `0` falhas, `0` erros, `0` avisos, `0` vazamentos (`02_red_green/green_run_clean.log`).

| ID | Cenário | RED (`OPT-1`) | GREEN (`OPT-2`) |
|---|---|---:|---:|
| `OPT2-T01` | Redução comprovada de validações repetidas em estado estável (`2` unidades, `8` tarefas) | FAIL (sem reuso) | **PASS (`evals=2`, `hits>=18`, `invals=0`)** |
| `OPT2-T02` | Equivalência de classificação estrutural vs temporária (BABY/CHILD/ADULT) | PASS | **PASS** |
| `OPT2-T03` | Exclusão manual (`manually_overridden`) antes de indisponibilidade temporária | PASS | **PASS** |
| `OPT2-T04` | Alteração de permissões/aptidão (`age_stage -> BABY`) durante processamento | PASS | **PASS (`invals>=1`)** |
| `OPT2-T05` | Alteração de proveniência / substituição de `UnitCarryLoad` durante processamento | PASS | **PASS** |
| `OPT2-T06` | Introdução reentrante de `provenance_unit_id` duplicado mid-flush | PASS | **PASS** |
| `OPT2-T07` | Compartilhamento indevido de `UnitCarryLoad` entre unidades/domínios | PASS | **PASS** |
| `OPT2-T08` | Alterações regionais (`region_id`), `World3D` distinto e validade da unidade | PASS | **PASS** |
| `OPT2-T09` | Mudanças em `ConstructionSite` (`_transit_claims`) invalidando identidade regional | PASS | **PASS** |
| `OPT2-T10` | Reautorização, bloqueio e cancelamento durante avaliação (`task_waiting`) | PASS | **PASS (`invals>=1`)** |
| `OPT2-T11` | Revalidação viva de autoridade antes da instalação da ordem | PASS | **PASS (`authority_revals=1`)** |
| `OPT2-T12` | Callback reentrante durante atribuição comunitária preservando sucessor pessoal | PASS | **PASS** |
| `OPT2-T13` | `teardown()` e `configure(new_board)` reentrantes durante `_flush_dispatch()` | PASS | **PASS** |
| `OPT2-T14` | Equivalência determinística de FIFO, distância, desempate, revisões e leases | PASS | **PASS** |
| `OPT2-T15` | Conservação econômica regional `D0-A04` | PASS | **PASS** |
| `OPT2-T16` | `D2-P01`: 6 árvores canceladas mantendo pedra e alimento ativos | FAIL (`22` evals) | **PASS (`evals<=8`, `hits>=14`, `auth=2`, `1` flush)** |
| `OPT2-T17` | Escalabilidade determinística (`W=8`, `T=14`, `G=3` → `evals=8`, `hits>=128`) | FAIL (`136` evals) | **PASS (`evals=8`, `hits>=128`, `invals=0`)** |
| `OPT2-T18` | Preservação integral da coalescência homologada `OPT-1` e zero-polling | PASS | **PASS (`1` callback, `1` flush, `0` steady)** |

---

## 6. Validação Estática, Regressão Focal (37 Suítes) e Smoke 26 Pontos

| Verificação | Resultado | Evidência |
|---|---|---|
| `.\tools\validate.ps1` | **PASS** — `0 errors, 0 warnings, 240 scripts checked` | `04_validacao/validate.log` |
| `git diff --check` | **PASS** (`exit 0`) | `04_validacao/git_diff_check.log` |
| `.import` sob `docs/design/` | **`0`** | `04_validacao/focal_37_suites.log` |
| **Regressão focal relacionada** (`4` unit + `33` integ, `FailOnWarnings`) | **`37/37` suítes PASS · `302/302` testes PASS · `0` falhas · `0` erros · `9.062` asserções** | `04_validacao/focal_37_suites.log` |
| Smoke executável `MainScene` (`b4_main_scene_smoke_and_teardown.gd`) | **`26/26 PASS` · `0` falhas** (`D0-A04`, `B2-R3`, `D-05=8.0 s`, `use_d2_2_hud=false`) | `04_validacao/smoke.log`, `smoke_summary.json` |

> **Cobertura declarada com rigor:** a regressão acima é **focal abrangente (37 suítes relacionadas)** e **não** a regressão integral das 112 suítes do repositório (reservada à consolidação conforme §13).

---

## 7. Comparativo Determinístico `OPT-1` vs `OPT-2`, Escalabilidade e Limitação de Tomada CA

### 7.1 Profiling determinístico em `D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE` (headless `--fixed-fps 60`)

| Função | `OPT-1` chamadas | `OPT-2` chamadas | Delta chamadas | `OPT-1` `prof_ms` | `OPT-2` `prof_ms` |
|---|---:|---:|---:|---:|---:|
| `_check_unit_structural_eligibility` | `22` | **`8`** | **`-63,6%`** | `5,606` | **`0,788`** |
| `_validate_unit_identity_in_domain` | `26` | **`12`** | **`-53,8%`** | `3,389` | **`0,845`** |
| `_check_unit_temporary_eligibility` | `22` | **`8`** | **`-63,6%`** | `0,835` | **`0,255`** |
| `_check_task_structural_eligibility` | `25` | **`9`** | **`-64,0%`** | `1,509` | **`0,216`** |
| `_evaluate_unassigned_task` | `6` | `6` | `0,0%` | `4,939` | **`0,791`** |
| `_flush_dispatch` (coalescência OPT-1) | `1` | `1` | `0,0%` | `35,398` | **`12,000`** |

*(Os tempos `prof_ms` são tempos de CPU sob instrumentação do profiler headless, não tempos gráficos de quadro em tomada CA.)*

### 7.2 Matriz de escalabilidade determinística (`W = 2, 4, 8, 16, 32` × `T = 4, 8, 14` + misto)

| Modo | `W` | `T` | `OPT-1` `struct` | `OPT-2` `struct` | Delta | `OPT-1` `id` | `OPT-2` `id` | `OPT-2` hits | `OPT-1` flush (ms) | `OPT-2` flush (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `UNASSIGNED_STABLE` | `2` | `4` | `12` | **`2`** | **`-83,3%`** | `12` | **`2`** | `10` | `1,86` | `1,95` |
| `UNASSIGNED_STABLE` | `2` | `14` | `34` | **`2`** | **`-94,1%`** | `34` | **`2`** | `32` | `6,29` | `5,31` |
| `UNASSIGNED_STABLE` | `4` | `14` | `68` | **`4`** | **`-94,1%`** | `68` | **`4`** | `64` | `18,11` | `5,84` |
| `UNASSIGNED_STABLE` | `8` | `14` | `136` | **`8`** | **`-94,1%`** | `136` | **`8`** | `128` | `35,90` | `8,85` |
| `UNASSIGNED_STABLE` | `16` | `14` | `272` | **`16`** | **`-94,1%`** | `272` | **`16`** | `256` | `99,73` | `17,52` |
| `UNASSIGNED_STABLE` | `32` | `14` | `544` | **`32`** | **`-94,1%`** | `544` | **`32`** | `512` | `395,95` | **`43,36`** |
| `MIXED_2FREE_14TASKS` | `2` | `14` | `36` | `30` | `-16,7%` | `40` | `34` | `6` | `23,36` | `20,34` |
| `MIXED_2FREE_14TASKS` | `4` | `14` | `70` | `38` | `-45,7%` | `74` | `42` | `32` | `57,34` | `22,93` |
| `MIXED_2FREE_14TASKS` | `8` | `14` | `138` | `58` | `-58,0%` | `142` | `62` | `80` | `40,28` | `32,95` |
| `MIXED_2FREE_14TASKS` | `16` | `14` | `274` | **`50`** | **`-81,8%`** | `278` | **`54`** | `224` | `72,75` | **`26,43`** |
| `MIXED_2FREE_14TASKS` | `32` | `14` | `546` | **`98`** | **`-82,1%`** | `550` | **`102`** | `448` | `164,66` | **`99,70`** |

*(Tabela completa de 20 cenários em `06_escalabilidade/scalability_matrix_OPT1_vs_OPT2.csv`.)*

- **Análise assintótica honesta (§15):** dentro de segmentos livres de mutação, `OPT-2` obtém **melhoria assintótica real no fator de tarefas/grupos**, reduzindo $(G + T_u) \cdot W \to W$ chamadas (custo $O((G + T_u) \cdot W^2) \to O(W^2)$). Porém, o fator $W^2$ interno de `_validate_unit_identity_in_domain` (sem registro global), o custo $O(K \cdot W^2)$ quando há $K$ atribuições efetivas com emissão de sinais e o fator histórico $H$ (reservado à `OPT-3`) permanecem presentes por segurança.

### 7.3 Limitação explícita de benchmarks gráficos em tomada CA (§14)
- Durante a execução desta rodada, a máquina operou em **bateria (`PowerLineStatus = Offline`, `83%–100%`)**.
- Cumprindo rigorosamente o §14 (**"Não misture resultados em bateria e tomada. Se alimentação CA estiver indisponível, registre a limitação. Contagens determinísticas headless poderão ser utilizadas para avaliar trabalho computacional, mas não para comprovar desempenho gráfico."**), os benchmarks gráficos GPU em `1280×720` e `1920×1080` (`controlled_opt2.gd`, `run_d2_p01_benchmark.gd`, `b4_gpu_benchmarks.gd`) foram **omitidos** (`ac_unavailable_battery_only = true` em `05_benchmarks/benchmark_opt2_summary.json`) e permanecem pendentes de medição em tomada CA (podendo ser executados de forma imediata com o harness já pronto em `06_escalabilidade/run_opt2_campaigns.py` assim que a alimentação CA estiver conectada).

---

## 8. Estado Residual dos Achados e Pendências Preservadas para Consolidação (§18)

| Item | Estado após `B4-R2.2 / OPT-2` |
|---|---|
| **`B4-A01`** | **PARCIALMENTE MITIGADO — ABERTO** (redução estrutural/CPU comprovada em `D2-P01`: `-63,6%` estrutural / `-53,8%` identidade; porém medição gráfica em tomada CA `p95 <= 16,7 ms` não executada por ausência de alimentação CA nesta sessão e custos de navegação/HUD permanecem fora de escopo até `OPT-4`). |
| **`B4-A02`** | **PARCIALMENTE MITIGADO — ABERTO** (fator $(G + T_u)$ eliminado em segmentos estáveis com `-83,3%` a `-94,1%` menos validações; permanecem $O(W^2)$ interno em `validate_unit_identity`, $K$ reavaliações pós-dispatch e fator histórico $H$ reservado à `OPT-3`). |
| **`B4-A03`** | **PRESERVADO PARA CONSOLIDAÇÃO** — cobertura adversarial adicional da Etapa 2A. |
| **`B4-A04`** | **PRESERVADO PARA CONSOLIDAÇÃO** — remoção futura do mecanismo experimental de pausa. |
| **`B4-A05`** | **PRESERVADO PARA CONSOLIDAÇÃO** — revisão dos protocolos humanos. |
| **`OPT1-OBS01`** | **PRESERVADO PARA CONSOLIDAÇÃO** — prova específica de atualização reentrante externa da mesma tarefa durante notificação interna de atribuição. |
| **`OPT1-OBS02`** | **PRESERVADO PARA CONSOLIDAÇÃO** — reconciliação documental da matriz `OPT1-T01–T15`. |

---

## 9. Trilha de Evidências Externas e Organização Física

- **Diretório externo:** `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B4\R2_2_OPT2\` (`00_preflight/` a `10_git_final/` + `MANIFEST_SHA256.txt` autoverificado).
- **Organização física:** apenas 1 checkout principal permanente (`C:\Projetos\Dawn of Kin`, intacto) e 1 worktree candidato temporário ativo (`C:\Projetos\Dawn_of_Kin_wt_r_03b`, limpo e preservado para auditoria; snapshot temporário `_tmp_snap_opt1` removido automaticamente após o comparativo).

---

**CANDIDATA TÉCNICA B4-R2.2 / OPT-2 — AGUARDANDO AUDITORIA INDEPENDENTE.**

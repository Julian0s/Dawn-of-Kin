# Dawn of Kin — Relatório Técnico da Candidata `R-03B B4-R2.1 / OPT-1`

**Estado normativo:** `IMPLEMENTADO` · `VALIDADO TECNICAMENTE` · `CANDIDATA TÉCNICA B4-R2.1 / OPT-1 — AGUARDANDO AUDITORIA INDEPENDENTE.`  
*(NÃO auditada, NÃO homologada, NÃO integrada à `develop`/`main`; `R-03C` permanece `BLOQUEADA`.)*

---

## 1. Identificação, Escopo Autorizado e Proteção de Referências

- **Repositório:** `https://github.com/Julian0s/Dawn-of-Kin`
- **Worktree autorizado:** `C:\Projetos\Dawn_of_Kin_wt_r_03b`
- **Branch candidata existente:** `feat/r-03b-founding-house-control-mode`
- **SHA inicial da rodada (`B4 publicada`):** `e48f7355b6e7447e246bd226989542df9b701884`
- **SHA executável testado (`OPT-1`):** `8628484606d97cb479fa42ba208653f473778be1`
- **Referências comparativas utilizadas:**
  - `B4 executável` (snapshot verificado `R1_DIAGNOSTICO\temporario\B`): `2aa57cb82a76492086eee4bd90f4a879dafca15f`
  - `R-03A homologada` (referência histórica do diagnóstico `B4-R1`): `7c77e49d491f70c1867254f1a76a023050815431`
- **Referências protegidas preservadas integralmente (inalteradas):**
  - `develop`: `94c718024359dc7ff8360949313969b3ceaf9776`
  - `main`: `25e0a20f1d6a2f10a9e059afe69759fbe263db4a`
  - Tags: `t1-complete` (`2808799`), `t2-complete` (`f7c2459`), `t3-3-complete` (`3c6fc0b`)
  - Checkout principal protegido: `C:\Projetos\Dawn of Kin` (`project.godot` SHA-256 `AEEFDA2810DA5C4EDFA9BF5F2A47A5841F8597238C8DAB4C2E202FAF70307613`)
  - Manifesto histórico B4 (32 entradas): `B37F9D8720E291C3C980D4DEA6374EE75F5293B4DD5A69817FBE52172A406B2C`
  - Manifesto histórico B4-R1 Antigravity (24 entradas): `0EA4763A82BB8190E01AB7FB60B46E51AB996DA594723C1D67E05BA962FE7DED`

### Escopo estritamente cumprido
- **Autorizado e entregue:** exclusivamente **`OPT-1`** — eliminação segura de agendamentos e passagens comprovadamente redundantes do `CommunityTaskDispatcher` por coalescência orientada a eventos, acompanhada de suíte permanente de testes `OPT1-T01` a `OPT1-T15`, validação técnica, benchmarks comparativos A/B em tomada CA e evidências externas.
- **Explicitamente NÃO tocado (fora de escopo):** `OPT-2` (cache de elegibilidade estrutural), `OPT-3` (indexação de tarefas), `OPT-4` (otimizações de navegação/HUD), `OPT-6` (amortização entre frames), resolução de `B4-A03`, `B4-A04`, `B4-A05`, decisão definitiva de `D-05` (mantido provisoriamente em `8,0 s`), homologação, integração à `develop`/`main` ou etapas `R-03C`+.

---

## 2. Arquivos Alterados no Commit Executável (`8628484606d97cb479fa42ba208653f473778be1`)

| Arquivo | Tipo | Alteração |
|---|---|---|
| `src/rts/community_task_dispatcher.gd` | Produção (único) | `+72 / -6` linhas — máquina de estados de agendamento/coalescência orientada a eventos + guarda one-shot de auto-notificação + contadores leves somente leitura |
| `tests/integration/test_r_03b_b4_r2_1_opt1_dispatcher_coalescing.gd` | Teste permanente | `+775` linhas — 15 testes de integração (`OPT1-T01` a `OPT1-T15`) |
| `tests/integration/test_r_03b_b4_r2_1_opt1_dispatcher_coalescing.gd.uid` | Metadado Godot | `+1` linha — UID gerado na importação headless |

*Nota:* este relatório em `docs/testing/R_03B_B4_R2_1_OPT1_dispatcher_coalescing_candidate_report.md` é publicado em commit exclusivamente documental sobre `8628484606d97cb479fa42ba208653f473778be1`, garantindo diff executável rigorosamente nulo entre `SHA_TESTED` e o `HEAD` publicado.

---

## 3. Causa Raiz Confirmada e Solução Cirúrgica (`OPT-1`)

### 3.1 Causa raiz reproduzida (RED)
Em `D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE` (e em qualquer despacho com tarefas pendentes remanescentes), o `CommunityTaskDispatcher` original executava **3 passagens completas no mesmo quadro** (`[2, 0, 0]` atribuições por passagem):
1. Durante o **Flush #1**, `_try_dispatch_unit_to_task()` consolidava a atribuição e chamava `owner_board.notify_task_updated(task)`.
2. `_on_board_task_updated(task)` invocava `request_dispatch()`, que marcava `_flush_queued = true` **e** agendava `call_deferred("_flush_dispatch")` mesmo com `_dispatching == true` (**Flush #2**, ocioso).
3. Ao término do Flush #1, `_flush_dispatch()` lia `if _flush_queued: call_deferred("_flush_dispatch")`, agendando um **segundo callback diferido duplicado** (**Flush #3**, também ocioso).

### 3.2 Invariantes implementados em `src/rts/community_task_dispatcher.gd`
1. **Separação entre demanda pendente, callback diferido agendado e execução em curso:**
   - `_flush_queued: bool` (nome preservado por compatibilidade com probes existentes em `test_r_03a_community_work_main_scene.gd` e `test_r_03a_d1_selection_and_authorization.gd`) representa exclusivamente **demanda pendente**.
   - `_deferred_flush_scheduled: bool` garante **no máximo 1 callback diferido pendente por `_config_epoch`**.
   - `request_dispatch()` incrementa `_dispatch_request_count`, marca `_flush_queued = true` e só invoca `_schedule_deferred_flush()` quando `_cancelling_batch_depth == 0 and not _dispatching`.
2. **Descarte seguro de épocas obsoletas e coexistência com `_flush_dispatch()` direto:**
   - `_schedule_deferred_flush()` agenda `call_deferred("_on_deferred_flush_dispatch", _config_epoch)` e incrementa `_deferred_flush_schedule_count`.
   - `_on_deferred_flush_dispatch(scheduled_epoch: int)` descarta imediatamente callbacks de épocas antigas (`scheduled_epoch != _config_epoch`), `teardown` ou fora da árvore **sem** limpar `_deferred_flush_scheduled` da nova época. Quando vigente, limpa `_deferred_flush_scheduled = false` e retorna em *no-op* se `_flush_queued` já foi consumido por um `_flush_dispatch()` síncrono/direto; se uma nova demanda legítima chegar após o flush direto e antes do callback diferido já agendado, `_flush_queued == true` reutiliza esse callback sem perder a demanda (`OPT1-T12B`).
3. **Eliminação segura da auto-reativação ociosa do próprio commit (`one-shot`):**
   - Em `_try_dispatch_unit_to_task()`, `owner_board.notify_task_updated(task)` é envolvido por `_internal_assignment_notify_task = task` ... `= null`.
   - Em `_on_board_task_updated(task)`, se `task == _internal_assignment_notify_task and _dispatching and _cancelling_batch_depth == 0 and task.state == WorkTask.State.IN_PROGRESS and task.assigned_unit != null`, a guarda é **consumida imediatamente** (`_internal_assignment_notify_task = null`), toda a purga de correlações pendentes continua executando normalmente, e apenas o auto-`request_dispatch()` redundante é suprimido. Qualquer atualização reentrante externa sobre a mesma tarefa (ex.: listener de `task_updated` alterando estado ou reautorizando) já encontra `_internal_assignment_notify_task == null` e dispara `request_dispatch()` normalmente (`OPT1-T04`).
4. **Reagendamento pós-flush seguro inclusive sob `configure()` reentrante (`A01-R02`):**
   - Ao fim de `_flush_dispatch()`, após `dispatch_batch_finished.emit()` e `_dispatching = false`, chama `_schedule_deferred_flush()` se `_flush_queued and not _is_tearing_down and _cancelling_batch_depth == 0 and is_inside_tree()`.
   - *Achado capturado e corrigido na regressão focal:* inicialmente havia `and _config_epoch == flush_epoch` nessa condição; `test_b1_a01_dispatcher_teardown_and_reconfigure_reentrancy` (`A01-R02`) provou que, quando `configure(new_board)` é chamado reentramente dentro de um callback do flush, `_unbind_all()` já zera `_flush_queued` e `_deferred_flush_scheduled` da época antiga e `request_dispatch()` marca `_flush_queued = true` para a nova época enquanto `_dispatching == true`. Remover `and _config_epoch == flush_epoch` faz o reagendamento pós-flush agendar exatamente 1 callback para o novo `_config_epoch`, preservando descarte de `teardown()` (`_is_tearing_down == true` e `_flush_queued == false`).
5. **Contadores leves somente leitura:** `get_dispatch_request_count()`, `get_deferred_flush_schedule_count()` e `get_flush_execution_count()` sem alocação de strings ou polling.

### 3.3 Contratos não negociáveis integralmente preservados
- Contrato de 2 eventos da causa de interrupção (`B2-R2`: `order_finished` → `order_interruption_cause_committed`), verificado em `OPT1-T09` e suítes `B2-R2`/`B3-R1`.
- Autoridade única da `Unit`, barreira de admissão `DispatchLease` e matriz de elegibilidade em 4 categorias (`B1`).
- Conservação econômica regional `D0-A04`, `T1a/T1b/T1c`, `entry.manual` e recuperação controlada (`OPT1-T07`, `OPT1-T13`, `OPT1-T15`, smoke S16–S26).
- Flags vigentes na `MainScene`: `use_provenance_economy = true`, `automatic_cancellation_recovery = true`, `use_d2_2_hud = false`, `D-05` provisório `= 8,0 s`, Cláusula Pétrea D2.2 intacta.

---

## 4. Evidência Autêntica RED → GREEN (`OPT1-T01` a `OPT1-T15`)

- **RED autêntico antes do código de produção** (`02_red_green/red_run_clean.log`): `15` testes, `150` asserções, **`4 PASS / 11 FAIL`**, `0` erros de script.
  - Comprovou `3` flushes (`[2, 0, 0]`) em `T01`, `T02`, `T05`, `T06`, `T08`, `T13`, `T15 (D2-P01)`; `5` flushes (`[1, 1, 0, 0, 0]`) em `T03` e `T04`; `4` flushes em `T11` e `T12A`; `6` flushes em `T12B`.
  - Contratos sadios preservados sem RED artificial: `T07`, `T09`, `T10`, `T14`.
- **GREEN final sobre o código consolidado** (`02_red_green/green_run_clean.log`): **`15/15 PASS`, `151` asserções, `0` falhas, `0` erros, `0` avisos, `0` vazamentos de ObjectDB**.

| Teste | Cenário verificado | RED (B4) | GREEN (OPT-1) |
|---|---|---:|---:|
| `OPT1-T01` | Múltiplos `request_dispatch()` no mesmo quadro → 1 callback e 1 flush | FAIL (`3` flushes) | **PASS (`1` flush, `[2]`)** |
| `OPT1-T02` | `task_registered` em rajada + `task_updated` do próprio commit sem reentrada ociosa | FAIL (`3` flushes) | **PASS (`1` flush, `[2]`)** |
| `OPT1-T03` | Evento real durante `_flush_dispatch()` (novo task) dispara 1 único re-flush útil | FAIL (`5` flushes) | **PASS (`2` flushes, `[1, 1]`)** |
| `OPT1-T04` | `task_updated` externo reentrante sobre a mesma tarefa durante flush não é suprimido | FAIL (`5` flushes) | **PASS (`2` flushes, `[1, 1]`)** |
| `OPT1-T05` | Cancelamento em lote (`_cancelling_batch_depth > 0`) sem flush intermediário e retomada única pós-lote | FAIL (`3` flushes) | **PASS (`1` flush, `[2]`)** |
| `OPT1-T06` | Cancelamento seletivo com transferência/carga residual + preservação de ordem pessoal | FAIL (`3` flushes) | **PASS (`1` flush, `[1]`)** |
| `OPT1-T07` | Recusa em `Stage 2A` durante cancelamento mantém ordem e `D0-A04` íntegros | PASS (saudável) | **PASS** |
| `OPT1-T08` | Retorno de `PERSONAL_WAIT` (`D-05`) / `COMMUNITY_FREE` coalescido em 1 flush | FAIL (`3` flushes) | **PASS (`1` flush, `[2]`)** |
| `OPT1-T09` | Contrato `B2-R2` de 2 eventos (`order_finished` + `order_interruption_cause_committed`) preservado | PASS (saudável) | **PASS (`1` flush)** |
| `OPT1-T10` | `teardown()` com callback diferido pendente executa `0` flushes limpos | PASS (saudável) | **PASS (`0` flushes)** |
| `OPT1-T11` | `configure(new_board)` com callback obsoleto pendente descarta época antiga e despacha novo board | FAIL (`4` flushes) | **PASS (`1` flush, `[1]`)** |
| `OPT1-T12` | `_flush_dispatch()` direto coexistindo com callback diferido (A: no-op pós-direto; B: nova demanda antes do diferido) | FAIL (`4`/`6` flushes) | **PASS (`1` / `2` flushes)** |
| `OPT1-T13` | Conservação econômica `D0-A04` + equivalência funcional de atribuições em carga mista | FAIL (`3` flushes) | **PASS (`1` flush, `[2]`)** |
| `OPT1-T14` | Zero polling (`is_processing() == false`, `is_physics_processing() == false`) e `0` flushes em steady-state | PASS (saudável) | **PASS (`0` flushes)** |
| `OPT1-T15` | Reprodução integral de `D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE` (14 fontes, cancela 6 árvores) | FAIL (`3` flushes, `[2, 0, 0]`) | **PASS (`1` flush, `[2]`, `1` callback)** |

---

## 5. Validação Estática, Regressão Focal (34 Suítes) e Smoke 26 Pontos

| Verificação | Resultado | Evidência |
|---|---|---|
| `.\tools\validate.ps1` (`--check-only` + import + startup) | **PASS** — `0 errors, 0 warnings, 239 scripts checked` | `03_validacao/validate.log` |
| `git diff --check` | **PASS** (`exit 0`) | `03_validacao/git_diff_check.log` |
| `.import` sob `docs/design/` | **`0`** (`docs/design/.gdignore` preservado) | `03_validacao/focal_34_suites.log` |
| **Regressão focal relacionada** (`4` unitárias + `30` integração, `FailOnWarnings`) | **`34/34` suítes PASS · `276/276` testes PASS · `0` falhas · `0` erros · `8.521` asserções** | `03_validacao/focal_34_suites.log` |
| Smoke executável `MainScene` (`b4_main_scene_smoke_and_teardown.gd`) | **`26/26 PASS` · `0` falhas** (`D0-A04`, teardown `B2-R3`, `D-05=8.0 s`, `use_d2_2_hud=false`) | `03_validacao/smoke.log`, `smoke_summary.json` |

> **Distinção explícita de cobertura:** a bateria acima constitui **regressão focal abrangente das 34 suítes diretamente relacionadas** (trabalho comunitário, Dispatcher, WorkBoard, `DispatchLease`, `ControlMode`, `D-05`, `B2-R2`/`B2-R3`/`B3-R1`/`B4`, conservação `D0-A04`, cancelamento seletivo e recuperação física), e **não** a regressão automatizada integral das 111 suítes do repositório.

---

## 6. Benchmarks Comparativos A/B em Tomada CA (`B4 2aa57cb` vs `OPT-1`)

- **Ambiente verificado:** Intel Core i7-8650U, Intel UHD Graphics 620, 16 GB RAM, Windows, Godot `4.7.2.stable`, `gl_compatibility`, `Jolt Physics`, `VSync OFF`, **tomada CA contínua (`all_ac_continuous = true`, bateria `100%`)**, sem workloads concorrentes.

### 6.1 Cenário controlado `D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE` (5 pares intercalados AB/BA por resolução — 50 eventos por braço)

#### Tabela consolidada A/B (`controlled_opt1.gd`)

| Métrica | `1280×720` B4 | `1280×720` OPT-1 | Delta `720p` | `1920×1080` B4 | `1920×1080` OPT-1 | Delta `1080p` |
|---|---:|---:|---:|---:|---:|---:|
| `request_dispatch()` / evento | n/d | `13,0` | — | n/d | `13,0` | — |
| Callbacks diferidos / evento | n/d | `1,0` | — | n/d | `1,0` | — |
| Flushes executados / evento | `3,0` | **`1,0`** | **`-66,7%`** | `3,0` | **`1,0`** | **`-66,7%`** |
| Flushes ociosos (50 eventos) | `100` | **`0`** | **`-100%`** | `100` | **`0`** | **`-100%`** |
| Atribuições / evento | `2,0` | `2,0` | `0` (idêntico) | `2,0` | `2,0` | `0` (idêntico) |
| Tempo de flush do Dispatcher (med) | `8,813 ms` | **`6,421 ms`** | **`-2,392 ms (-27,1%)`** | `11,381 ms` | **`7,752 ms`** | **`-3,629 ms (-31,9%)`** |
| `p50` agregado (N=50) | `16,276 ms` | **`13,585 ms`** | **`-2,691 ms (-16,5%)`** | `21,276 ms` | **`16,312 ms`** | **`-4,965 ms (-23,3%)`** |
| `p95` mediana das 5 runs | `16,869 ms` | **`15,521 ms`** | **`-1,348 ms (-8,0%)`** | `24,365 ms` | `26,411 ms`* | `+2,046 ms`* |
| Delta pareado mediano de `p95` | — | — | **`-1,348 ms`** | — | — | **`-4,535 ms`** |
| `p95` agregado (N=50) | `24,582 ms` | **`20,879 ms`** | **`-3,703 ms (-15,1%)`** | `43,460 ms` | **`27,953 ms`** | **`-15,507 ms (-35,7%)`** |
| `p99` agregado (N=50) | `29,739 ms` | `24,702 ms` | `-5,037 ms` | `51,257 ms` | `45,962 ms` | `-5,295 ms` |
| `max` (N=50) | `31,640 ms` | `31,280 ms` | `-0,360 ms` | `69,208 ms` | `50,464 ms` | `-18,744 ms` |
| Eventos `> 16,7 ms` | `22/50 (44%)` | **`7/50 (14%)`** | **`-68,2%`** | `50/50 (100%)` | **`22/50 (44%)`** | **`-56,0%`** |
| Eventos `> 100 ms` | `0` | `0` | `0` | `0` | `0` | `0` |
| Recuperação pós-evento (quadros) | `[1]` | `[1]` | preservado | `[1]` | `[1]` | preservado |

#### Execuções pareadas individuais (`controlled_paired_B4_vs_OPT1.csv`)

| Resolução | Par | Ordem | `B4 p50` | `OPT1 p50` | `B4 p95` | `OPT1 p95` | `Δp95` | `B4 flush` | `OPT1 flush` | `Δflush` | Flushes (`B4→OPT1`) | AC |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| `1280×720` | 1 | B4→OPT1 | `18,904` | `14,502` | `21,536` | `17,780` | `-3,756` | `11,614` | `6,367` | `-5,247` | `3 → 1` | Sim |
| `1280×720` | 2 | OPT1→B4 | `20,751` | `12,829` | `29,739` | `13,756` | `-15,983` | `12,599` | `5,686` | `-6,913` | `3 → 1` | Sim |
| `1280×720` | 3 | B4→OPT1 | `14,951` | `13,275` | `15,976` | `14,923` | `-1,053` | `7,828` | `6,421` | `-1,407` | `3 → 1` | Sim |
| `1280×720` | 4 | OPT1→B4 | `16,479` | `13,739` | `16,869` | `15,521` | `-1,348` | `8,813` | `6,428` | `-2,385` | `3 → 1` | Sim |
| `1280×720` | 5 | B4→OPT1 | `14,688` | `14,678` | `16,136` | `22,238` | `+6,102` | `8,444` | `6,874` | `-1,570` | `3 → 1` | Sim |
| `1920×1080` | 1 | OPT1→B4 | `25,646` | `17,803` | `36,297` | `44,859` | `+8,562` | `15,165` | `7,752` | `-7,413` | `3 → 1` | Sim |
| `1920×1080` | 2 | B4→OPT1 | `19,118` | `14,810` | `22,003` | `15,759` | `-6,244` | `10,487` | `6,838` | `-3,649` | `3 → 1` | Sim |
| `1920×1080` | 3 | OPT1→B4 | `36,791` | `20,312` | `51,257` | `26,411` | `-24,846` | `21,637` | `10,129` | `-11,508` | `3 → 1` | Sim |
| `1920×1080` | 4 | B4→OPT1 | `20,013` | `15,750` | `21,208` | `16,673` | `-4,535` | `11,194` | `7,405` | `-3,789` | `3 → 1` | Sim |
| `1920×1080` | 5 | OPT1→B4 | `20,297` | `18,017` | `24,365` | `26,414` | `+2,049` | `11,381` | `8,065` | `-3,316` | `3 → 1` | Sim |

*\*Nota transparente sobre variância de cauda em `1080p`:* `OPT-1` foi superior em **10/10 pares** no tempo do Dispatcher (`Δflush` entre `-1,407` e `-11,508 ms`) e em **10/10 pares** na mediana de quadro `p50`. Nos pares 1 e 5 em `1080p`, spikes pontuais de 1–2 quadros de compositor/GPU elevaram o `p95` (9º de 10 eventos; `pre_p95` `9,56`/`9,18 ms`, `post_p95` `13,04`/`10,14 ms`), elevando a mediana não pareada dos `p95` por run (`26,411` vs `24,365 ms`), embora o **delta pareado mediano** seja **`-4,535 ms`** e o **`p95` agregado (N=50)** caia de **`43,460 ms` para `27,953 ms` (`-35,7%`)**.

### 6.2 Benchmark literal `run_d2_p01_benchmark.gd` (6 cenários, A/B em CA)

| Resolução | Cenário | `B4 p50` | `OPT1 p50` | `B4 p95` | `OPT1 p95` | `B4 avg` | `OPT1 avg` |
|---|---|---:|---:|---:|---:|---:|---:|
| `1280×720` | `1_TREE_SINGLE` | `5,067` | `4,930` | `6,836` | `5,451` | `5,562` | `5,011` |
| `1280×720` | `6_TREES_LARGEST_BATCH` | `9,470` | `9,825` | `11,250` | `11,227` | `9,614` | `10,382` |
| `1280×720` | `4_ROCKS_BATCH` | `9,606` | `8,742` | `10,698` | `9,353` | `9,709` | `9,133` |
| `1280×720` | `4_BUSHES_BATCH` | `8,794` | `9,500` | `9,756` | `10,649` | `9,143` | `9,843` |
| `1280×720` | `6_TREES_IN_HETEROGENEOUS_14SEL` | `10,216` | `10,376` | `11,813` | `12,150` | `10,426` | `10,712` |
| `1280×720` | **`6_TREES_KEEPING_STONE_FOOD_ACTIVE`** | `20,658` | **`19,093`** | `22,840` | `23,427` | `21,258` | **`19,780`** |
| `1920×1080` | `1_TREE_SINGLE` | `8,351` | `7,381` | `15,747` | `10,962` | `9,359` | `8,836` |
| `1920×1080` | `6_TREES_LARGEST_BATCH` | `12,569` | `12,121` | `14,389` | `16,017` | `12,958` | `12,656` |
| `1920×1080` | `4_ROCKS_BATCH` | `11,460` | `12,619` | `12,533` | `13,873` | `11,884` | `12,516` |
| `1920×1080` | `4_BUSHES_BATCH` | `13,592` | `11,650` | `15,085` | `13,222` | `14,126` | `13,359` |
| `1920×1080` | `6_TREES_IN_HETEROGENEOUS_14SEL` | `12,430` | `12,470` | `14,238` | `16,040` | `13,044` | `13,043` |
| `1920×1080` | **`6_TREES_KEEPING_STONE_FOOD_ACTIVE`** | `24,904` | **`20,836`** | `27,229` | **`25,972`** | `25,310` | **`22,081`** |

### 6.3 Bateria sustentada e expirações simultâneas de `D-05` (`b4_gpu_benchmarks.gd`, `OPT-1`, CA)

| Cenário | `1280×720 p50` | `1280×720 p95` | `1280×720 max` | `1920×1080 p50` | `1920×1080 p95` | `1920×1080 max` | `> 100 ms` |
|---|---:|---:|---:|---:|---:|---:|---:|
| `B4-S01_Idle_MainScene` | `3,222` | **`4,799`** | `5,982` | `6,332` | **`8,232`** | `13,847` | `0` |
| `B4-S02_Founders_And_TempWorkers_Active` | `3,895` | **`5,445`** | `7,833` | `6,396` | **`9,538`** | `13,629` | `0` |
| `B4-S03_Multi_Source_Multi_Category` | `3,961` | **`6,475`** | `7,887` | `6,976` | **`10,392`** | `14,835` | `0` |
| `B4-S04_Six_Trees_Keeping_Stone_Food_Active` | `4,158` | **`10,345`** | `33,164` | `6,864` | **`15,705`** | `49,080` | `0` |
| `B4-S05_Personal_Interruption_And_Return` | `3,836` | **`5,464`** | `13,642` | `7,148` | **`11,185`** | `17,672` | `0` |
| `B4-S06_Simultaneous_Wait_Expirations` (`D-05`) | `3,812` | **`5,758`** | `10,560` | `7,201` | **`10,305`** | `19,042` | `0` |
| `B4-S07_Selective_Cancel_Other_Categories_Running` | `4,004` | **`6,621`** | `16,344` | `6,888` | **`11,251`** | `29,113` | `0` |
| `B4-S08_Legacy_Construction_And_Recovery` | `3,559` | **`5,469`** | `8,031` | `7,647` | **`12,814`** | `15,084` | `0` |
| `B4-S09_Pause_And_Resume` | `3,519` | **`5,535`** | `7,837` | `7,008` | **`8,785`** | `10,682` | `0` |

**Todos os 9 cenários sustentados (`B4-S01` a `B4-S09`) ficaram com `p95 <= 16,7 ms` em `1280×720` e `1920×1080`, com zero quadros `> 100 ms`.**

---

## 7. Situação Honesta dos Achados (`B4-A01` a `B4-A05`) e Recomendações

| Achado | Situação após `B4-R2.1 / OPT-1` | Evidência objetiva |
|---|---|---|
| **`B4-A01`** (pico `D2-P01` acima de `16,7 ms`) | **PARCIALMENTE MITIGADO — RESIDUAL ABERTO** | Flushes `3 → 1` (`0` ociosos), `flush_ms` `-27,1%` (`720p`) / `-31,9%` (`1080p`), violações `> 16,7 ms` de `44% → 14%` (`720p`) e `100% → 44%` (`1080p`), `B4-S04` sustentado `<= 16,7 ms` (`15,705 ms` em `1080p`). Contudo, o pico transiente `D2-P01` em `1080p` ainda marca `p95` agregado `27,953 ms` (`p95` literal `25,972 ms`). **Não encerrar `B4-A01` apenas com `OPT-1`.** |
| **`B4-A02`** (escalabilidade do `CommunityTaskDispatcher`) | **PARCIALMENTE MITIGADO — ABERTO** | Fator de multiplicação de flushes caiu de `3×` para `1×`, mas o único flush restante ainda custa `6,42–7,75 ms` em `D2-P01` e mantém complexidade estrutural $O(T \cdot U)$ sem cache/indexação. |
| **`B4-A03`** | **PRESERVADO FORA DE ESCOPO** | Intacto conforme autorização. |
| **`B4-A04`** | **PRESERVADO FORA DE ESCOPO** | Intacto conforme autorização. |
| **`B4-A05`** | **PRESERVADO FORA DE ESCOPO** | Intacto conforme autorização. |

*Direção técnica para deliberação futura (não autorizada nesta rodada):* após auditoria independente da `OPT-1`, o próximo gargalo dominante mensurado no único flush restante (`6,42–7,75 ms`) é justamente `OPT-2` (cache de elegibilidade estrutural por passagem no Dispatcher) e, complementarmente, `OPT-4` (custos de navegação/HUD no quadro do evento).

---

## 8. Trilha de Evidências Externas e Integridade do Workspace

- **Diretório externo de evidências:** `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B4\R2_1_OPT1\`
  - `00_preflight/preflight.txt`
  - `02_red_green/red_run_clean.log`, `green_run_clean.log`
  - `03_validacao/validate.log`, `git_diff_check.log`, `focal_34_suites.log`, `smoke.log`, `smoke_summary.json`
  - `04_benchmarks/controlled_opt1.gd`, `run_opt1_benchmarks.py`, `run_opt1_benchmarks.log`, `benchmark_opt1_summary.json`, `controlled_paired_B4_vs_OPT1.csv`, `controlled_runs.csv`, `literal_d2_p01_B4_vs_OPT1.csv`, `sustained_OPT1_B4_S01_S09.csv`
  - `05_dados_brutos/` (todos os logs brutos, JSONs e `.meta.json` com verificação CA contínua)
  - `06_checkpoints/checkpoint_01_red.md` a `checkpoint_05_publication.md`
  - `07_relatorio/R_03B_B4_R2_1_OPT1_dispatcher_coalescing_candidate_report.md`
  - `08_git_final/git_final_state.json`
  - `MANIFEST_SHA256.txt` (manifesto completo e autoverificado de todos os arquivos da rodada `R2_1_OPT1`)
- **Organização física:** apenas 1 checkout principal permanente (`C:\Projetos\Dawn of Kin`, intacto) e 1 worktree candidato temporário ativo (`C:\Projetos\Dawn_of_Kin_wt_r_03b`, mantido para auditoria/revisão; nenhum worktree, branch, tag ou clone novo criado).

---

**CANDIDATA TÉCNICA B4-R2.1 / OPT-1 — AGUARDANDO AUDITORIA INDEPENDENTE.**

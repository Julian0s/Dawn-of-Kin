# Dawn of Kin — Relatório Técnico da Revisão Focal `R-03B B4-R2.3-R1` (`OPT3-OBS01` e `OPT3-OBS02`)

**Estado normativo:** `IMPLEMENTADO` · `VALIDADO TECNICAMENTE` · **`CANDIDATA TÉCNICA B4-R2.3-R1 — AGUARDANDO AUDITORIA INDEPENDENTE.`**  
*(OPT-3 ainda NÃO homologada; OPT-1 permanece homologada; OPT-2 permanece homologada funcionalmente com ressalva de desempenho; OPT-4, OPT-6 e R-03C permanecem bloqueadas; sem integração à `develop`/`main` ou homologação automática.)*

---

## 1. Rastreabilidade Git e Referências Protegidas

- **Repositório:** `https://github.com/Julian0s/Dawn-of-Kin`
- **Branch candidata existente:** `feat/r-03b-founding-house-control-mode`
- **Worktree autorizado:** `C:\Projetos\Dawn_of_Kin_wt_r_03b`
- **SHA inicial (base obrigatória `OPT-3`):** `7cf64bad8080b312d21bf4eed8f91239af671006` *(executável `OPT-3`: `cb1fc4ec1fea212351ca05a0df5890ed40c89847`)*
- **SHA executável testado (`B4-R2.3-R1`):** `9795f2e7bfec66a8ea884538cccd3ee4ffadf49a`
- **SHA remoto final:** commit exclusivamente documental publicado sobre `9795f2e7bfec66a8ea884538cccd3ee4ffadf49a`, contendo apenas este relatório (`EXECUTABLE_DIFF_NON_DOC_COUNT = 0`, registrado em `08_git_final/git_final_state.json`).

### Referências protegidas preservadas intactas
- `OPT-2 R1 homologada funcionalmente`: `ee1eeeb0ae55670952ae818c329a673bd4b8c05a` *(executável: `c2b4e4bf7982b672112acc0b1962c776d5ca3b4c`)*
- `OPT-1 homologada`: `e9d0cefcecc280fe04ed2133fc9228b922b1d131`
- `develop`: `94c718024359dc7ff8360949313969b3ceaf9776` · `main`: `25e0a20f1d6a2f10a9e059afe69759fbe263db4a`
- Tags: `t1-complete` (`2808799c43b815cf876144807f41f92902bc2983`), `t2-complete` (`f7c24592e3a6d936dbcb63f648c474280695ab9b`), `t3-3-complete` (`3c6fc0bd36fc3828af5a89662fb23cfb60d37865`)
- `C:\Projetos\Dawn of Kin\project.godot` (SHA-256): `AEEFDA2810DA5C4EDFA9BF5F2A47A5841F8597238C8DAB4C2E202FAF70307613`
- Manifesto `OPT-3` (`122` entradas, preservado intacto): `C18250BFA19A2DE690A5E062DDE3B2E2512817D9C3A6E21FBFF765098B1CCDBB`

---

## 2. Arquivos Alterados no Commit Executável (`9795f2e7bfec66a8ea884538cccd3ee4ffadf49a`)

| Arquivo | Tipo | Alteração (`+196 / -21`) |
|---|---|---|
| `src/rts/community_work_board.gd` | Produção (instrumentação mínima focal) | `+36` linhas — contadores cumulativos `int` `_active_query_scan_steps` (incrementado por iteração real dos laços sobre `_active_tasks`) e `_ownership_lookup_steps` (em `_owns_task` e `_owns_active_task`), com getters `get_active_query_scan_steps()` e `get_ownership_lookup_steps()`. Zero polling, zero timers, zero alteração de gameplay. |
| `tests/integration/test_r_03a_d1_selection_and_authorization.gd` | Teste histórico (`H-V03`) | `+90 / -11` linhas — sincronização determinística com `task_closed` e quadros físicos sob limite explícito; cobertura separada de remoção de fonte **sem** trabalhador atribuído (`wood_tree_03`) e **com** trabalhador atribuído (`wood_tree_02`), preservando `wood_tree_01`. |
| `tests/integration/test_r_03b_b4_r2_3_opt3_active_task_indexing.gd` | Teste permanente (`OPT3-T01`, `OPT3-T17`) | `+70 / -10` linhas — substituição dos limiares bloqueantes baseados em razão temporal (`µs`) por verificações determinísticas de trabalho real (`_active_query_scan_steps` e `_ownership_lookup_steps`) em `H = 0, 64, 256, 1024`, preservando os benchmarks em `µs` como telemetria complementar não bloqueante. |

### Justificativa da instrumentação mínima de produção (`CommunityWorkBoard`)
No runner em processo único (`tests/framework/test_runner.gd` via `.\tools\run_tests.ps1`), não há servidor TCP `--remote-debug` ativo para `EngineDebugger.profiler_enable("servers", ...)`, e `CommunityWorkBoard.register_gather_task()` instancia `WorkTask.new()` diretamente. Sem contadores inteiros leves em `CommunityWorkBoard`, um `TestCase` em GDScript não consegue observar quantos elementos `get_active_tasks()`, `get_pending_tasks()`, `get_blocked_tasks()`, `get_tasks_in_group()`, `has_active_tasks_in_group()`, `get_group_resource_id()`, `get_active_task_for_unit()`, `_owns_task()` e `_owns_active_task()` percorrem sem recorrer a medições temporais sujeitas à carga do sistema. A adição de dois contadores `int` na classe focal única da `OPT-3` reproduz exatamente o padrão já consolidado por `OPT-1` e `OPT-2` em `CommunityTaskDispatcher` (`_flush_execution_count`, `_structural_eligibility_eval_count`, etc.).

---

## 3. Evidência Comparativa da Origem da Falha Intermitente `H-V03` (`OPT-2 R1` vs `OPT-3`)

Antes de qualquer alteração em teste ou código, snapshots `git archive` simétricos de **`A — OPT-2 R1` (`ee1eeeb0`)** e **`B — OPT-3` (`7cf64bad`)** receberam `--import`, aquecimento e execução idênticos em ambientes isolados (`01_diagnostico_hv03/`):

### 3.1 Execuções do teste `test_r2_hv03` original (sem alterações)

| Braço | Sem FPS fixo (`12` repetições alternadas) | Aquecimento (sem FPS fixo) | Com `--fixed-fps 60` (`5` repetições) |
|---|---|---|---|
| **A (`OPT-2 R1` @ `ee1eeeb0`)** | `12/12 PASS` (`0` falhas) | `1/1 PASS` | `5/5 PASS` |
| **B (`OPT-3` @ `7cf64bad`)** | `10/12 PASS` · **`2/12 FAIL`** (`rep 2`, `rep 4`) | **`0/1 FAIL`** | `5/5 PASS` |

### 3.2 Sonda instrumentada simétrica (`hv03_probe.gd`: `10` reps sem FPS fixo + `3` com `--fixed-fps 60` por braço)

Em **todas as 26 execuções** da sonda (`13` em `OPT-2 R1` e `13` em `OPT-3`), o cenário imediatamente antes de `t2.get_parent().remove_child(t2); t2.queue_free()` apresentou estado idêntico:
- **Estado da tarefa antes da remoção:** `WorkTask.State.IN_PROGRESS` (`1`) em `100%` das amostras.
- **Trabalhador atribuído:** `has_assigned_worker() == true` e `t2.is_worker_reserved(worker) == true` em `100%` das amostras.
- **Ordem e lease antes da remoção:** `order.status == ACTIVE` (`1`), `has_pending_dispatch_lease == false` (lease já commitado).
- **Sequência cronológica idêntica de notificações na remoção (em A e B):**
  1. Síncrono na remoção (`proc=0, phys=0`): `CommunityWorkBoard._on_source_tree_exited` identifica `task.has_assigned_worker() == true` e emite `board.task_updated(IN_PROGRESS)` (sem fechar a tarefa síncronamente), seguido de `source.tree_exited`.
  2. No **1º tick de física** (`phys_close = 1`): `GatherResourceOrder.physics_update()` detecta `not _is_source_usable()`, encerra com `"invalid_source"` e dispara `CommunityTaskDispatcher._handle_assigned_order_finished()` → `board.close_task(..., FAILED, "invalid_source")` → `board.task_closed` + `unit.order_finished`.
- **Causa raiz comprovada em ambos os braços (`A` e `B`):**
  - A linha 1825 original aguardava apenas `await wait_process_frames(2)` (sem `wait_physics_frames`).
  - Em modo headless sem FPS fixo, `2` quadros de processamento completam entre `11,3 ms` e `16,6 ms`. Sempre que nenhum tick de física (`60 Hz` / `16,67 ms`) ocorre dentro dessa janela (`phys_during_2_proc == 0`), a tarefa permanece `IN_PROGRESS` após 2 quadros de processo e **falha exatamente na linha 1826**:
    - **`A (OPT-2 R1)` sem FPS fixo:** **`2/10` sondas falhariam** (`rep 0`: `dt = 12.195 µs`, `phys@2proc = 0`, `proc_close = 2`, `phys_close = 1`; `rep 4`: `dt = 11.285 µs`, `phys@2proc = 0`, `proc_close = 2`, `phys_close = 1`).
    - **`B (OPT-3)` sem FPS fixo:** **`2/10` sondas falhariam** (`rep 5`: `dt = 12.502 µs`, `phys@2proc = 0`, `proc_close = 2`, `phys_close = 1`; `rep 6`: `dt = 12.380 µs`, `phys@2proc = 0`, `proc_close = 2`, `phys_close = 1`).
    - **Sob `--fixed-fps 60` (`A` e `B`):** `phys_during_2_proc == 2` em `3/3` sondas de cada braço (`phys_close = 1`, `proc_close = 0`).
- **Estado pós-encerramento (em A e B):** `_active_tasks` sem `t2_task` (`active_after_close = 1`), `_tasks` preservado (`all_after_close = 4`), `_active_by_source_id` limpo, `assigned_unit == null`, `assigned_order == null`, `lease == false`, e em `OPT-3` `_active_tasks_by_instance_id` sem `t2_task` e `_owned_tasks_by_instance_id` preservando `t2_task`.

**Conclusão diagnóstica:** A intermitência em `test_r2_hv03` é **preexistente na sincronização da fixture do teste** (presente igualmente em `OPT-2 R1` e `OPT-3`), e **não** uma regressão funcional ou de índice introduzida pela `OPT-3`.

---

## 4. Correções Realizadas

### 4.1 `OPT3-OBS01` (`tests/integration/test_r_03a_d1_selection_and_authorization.gd` — `test_r2_hv03`)
- Mantido o cenário original até a reautorização de `t1` (`wood_tree_01`), aguardando sob limite explícito (`12` quadros) a reatribuição de 1 trabalhador em `t1` e em seguida a atribuição efetiva do 2º trabalhador em `t2` (`wood_tree_02`).
- **Caso A — Remoção de fonte SEM trabalhador atribuído (`t3 = wood_tree_03`):** autorizada enquanto os 2 fundadores estão ocupados (`PENDING_WORKERS`, `has_assigned_worker() == false`), removida da `SceneTree` com observador real de `board.task_closed` e espera limitada (`<= 8` quadros).
- **Caso B — Remoção de fonte COM trabalhador efetivamente atribuído (`t2 = wood_tree_02`):** confirmada reserva e trabalhador ativo antes da remoção; após `remove_child(t2)`, aguarda de forma determinística e limitada (`<= 12` `wait_physics_frames(1)`) até `not t2_task.is_active() and t2_closed_signal[0]`. Falha explicitamente se o limite expirar (sem espera infinita, sem encerramento manual e sem enfraquecer asserções).
- **Invariantes verificados em ambos os casos (A e B):** emissão legítima de `board.task_closed`, `not task.is_active()`, `state == FAILED`, `last_reason == "invalid_source"`, ausência em `get_active_tasks()` e `get_active_task_for_source()`, preservação em `get_all_tasks()`, `assigned_unit == null`, `assigned_order == null`, `has_pending_dispatch_lease() == false`, `CutAuthorization` revogada, `0` marcadores `AutoGatherWorkMarker_` órfãos, liberação da reserva em `t2` (`not t2.is_worker_reserved(t2_worker)`), e preservação da tarefa, `CutAuthorization` e reserva ativa da árvore sobrevivente `t1`.

### 4.2 `OPT3-OBS02` (`src/rts/community_work_board.gd` + `tests/integration/test_r_03b_b4_r2_3_opt3_active_task_indexing.gd`)
- Adicionados `_active_query_scan_steps` (incrementado por elemento realmente visitado nas 7 consultas ativas sobre `_active_tasks`) e `_ownership_lookup_steps` (em `_owns_task` e `_owns_active_task`).
- **`OPT3-T01`:** substitui `assert_true(ratio < 4.0)` pela verificação determinística de que o lote de 7 consultas (`210` iterações = `10` warmup + `200` medidas sobre `A = 4`) executa exatamente **`4.620` passos** (`210 × 22`) em `H = 0` e exatamente **`4.620` passos** em `H = 1024` (`scan_H1024 == scan_H0`), preservando `H0_us` e `H1024_us` em `[OPT3-T01 BENCHMARK]`.
- **`OPT3-T17`:** verifica `H = 0, 64, 256, 1024` com `A = 4` constante, equivalência contra varredura integral (`_assert_board_matches_full_scan_reference`), preservação integral do histórico (`H + 4`), rejeição de tarefa forjada com `task_id` coincidente por identidade real, ciclo de `DispatchLease`, e invariância exata de passos determinísticos: **`3.520` passos de varredura ativa** (`160 × 22`) e **`524` passos de pertencimento** (`520` `notify_task_updated` + `1` rejeição forjada + `3` validações de lease) em todos os `4` níveis de `H`, preservando `active_us` e `membership_us` em `[OPT3-T17 BENCHMARK]`.

---

## 5. Resultados Individuais dos Retestes (`H-V03` e `OPT3-T01` / `OPT3-T17` RED→GREEN)

### 5.1 `H-V03` corrigido — `12/12` repetições sem FPS fixo (`04_validacao/hv03_r1_uncapped_12reps.log`)

| Repetição | Resultado | Asserções | `elapsed_ms` (suíte) | Total processo (ms) |
|---:|---|---:|---:|---:|
| 1 | **PASS** | `81` | `1257.7` | `9600.1` |
| 2 | **PASS** | `81` | `1399.2` | `9932.8` |
| 3 | **PASS** | `81` | `1482.7` | `9765.5` |
| 4 | **PASS** | `81` | `1535.0` | `9507.2` |
| 5 | **PASS** | `81` | `1443.3` | `9692.2` |
| 6 | **PASS** | `81` | `1256.0` | `8151.3` |
| 7 | **PASS** | `81` | `1418.8` | `8314.2` |
| 8 | **PASS** | `81` | `1395.6` | `13546.6` |
| 9 | **PASS** | `81` | `1587.6` | `9792.5` |
| 10 | **PASS** | `81` | `1376.9` | `12467.9` |
| 11 | **PASS** | `81` | `1581.3` | `12834.6` |
| 12 | **PASS** | `81` | `1593.6` | `12102.8` |

### 5.2 Detecção determinística RED → GREEN (`OPT3-T01` e `OPT3-T17`, `02_red_green/`)

| Alvo testado | Resultado suíte OPT-3 | `OPT3-T01` | `OPT3-T17` | Demais 16 testes | Evidência |
|---|---|---:|---:|---:|---|
| **`OPT-2 R1` (`ee1eeeb0`) + suíte revisada** | `16 PASS / 2 FAIL` | **FAIL** (`got=-1` vs `4620`) | **FAIL** (`got=-1`) | `16/16 PASS` | `02_red_green/red_opt2_r1.log` |
| **Regressão simulada (`_active_tasks→_tasks`, `_owns_*` linear)** | `16 PASS / 2 FAIL` | **FAIL** (`H0=4620 → H1024=1509900`) | **FAIL** (`active=3520→1150400`, `member=1573→538149`) | `16/16 PASS` | `02_red_green/red_simulated_regression.log` |
| **`OPT-3 R1` (`9795f2e7`)** | **`18 PASS / 0 FAIL`** | **PASS** (`4620 == 4620`) | **PASS** (`3520` e `524` constantes) | `16/16 PASS` | `02_red_green/green_opt3_r1.log` |

---

## 6. Verificações Determinísticas de `OPT3-T01`, `OPT3-T17` e Preservação dos Ganhos da `OPT-3`

A campanha de escalabilidade original (`opt3_scalability_probe.gd` + `run_scalability.py`, modo `profiled` com `--remote-debug` + `timed` em `H = 0, 64, 256, 1024, 4096`, `03_determinismo_t01_t17/OPT3_R1_scalability.json`) executada sobre a `OPT-3 R1` confirmou:
- **`WorkTask.is_active()` em `D2-P01`:** **`167` constante** em **`H = 0, 64, 256, 1024, 4096`** (preservando integralmente a eliminação de `175 + 3 × H` da `OPT-2 R1`), com `all_valid = true`, `flushes = 1`, `assigned = 2`, `get_active_tasks_calls = 3` e `membership_checks_in_event = 10` em todos os níveis de `H`.
- **Contagens determinísticas em `OPT3-T01` / `OPT3-T17` (`04_validacao/opt3_suite.log`):**
  - `OPT3-T01`: `scan_H0 = 4620`, `scan_H1024 = 4620` *(telemetria complementar: `H0_us = 62.9`, `H1024_us = 65.1`)*.
  - `OPT3-T17`: `active_steps = {0: 3520, 64: 3520, 256: 3520, 1024: 3520}` e `member_steps = {0: 524, 64: 524, 256: 524, 1024: 524}` *(telemetria complementar: `active_us = {0: 69.9, 64: 78.9, 256: 73.0, 1024: 37.2}`, `membership_us = {0: 126.9, 64: 99.1, 256: 185.1, 1024: 74.9}` — ilustrando exatamente por que medições em `µs` sofrem interferência do ambiente enquanto as contagens determinísticas permanecem exatas)*.
- **Benchmarks gráficos:** não repetidos conforme §7 (nenhuma lógica de gameplay/despacho foi alterada); mantidos como referência oficial os dados da `OPT-3` (`cb1fc4ec`) em `R2_3_OPT3/06_benchmarks_ac/`.

---

## 7. Validação Estática, Smoke 26 Pontos e Regressão Focal das 38 Suítes

| Verificação | Resultado observado após última alteração executável | Evidência |
|---|---|---|
| `.\tools\validate.ps1` | **`Validation PASSED (0 errors, 0 warnings, 241 scripts checked)`** | `04_validacao/validate.log` |
| `git diff --check` | **PASS (`0`)** | `04_validacao/git_diff_check.log` |
| `.import` sob `docs/design/` | **`0`** | `04_validacao/design_import_check.log` |
| **Smoke `MainScene` (`26` pontos, `-FailOnWarnings`)** | **`26/26 PASS` · `0` falhas · `0` erros/avisos** | `05_smoke/smoke.log`, `05_smoke/smoke_summary.json` |
| **Suíte `OPT-3` (`test_r_03b_b4_r2_3_opt3_active_task_indexing.gd`)** | **`18/18 PASS` · `3.886` asserções · `0` erros/avisos** | `04_validacao/opt3_suite.log` |
| **Suíte histórica `H-V03` (`test_r_03a_d1_selection_and_authorization.gd`)** | **`25/25 PASS` · `626` asserções · `0` erros/avisos** | `04_validacao/hv03_suite.log` |
| **Suíte `OPT-1` (`test_r_03b_b4_r2_1_opt1_dispatcher_coalescing.gd`)** | **`15/15 PASS` · `151` asserções · `0` erros/avisos** | `04_validacao/opt1_suite.log` |
| **Suíte `OPT-2` (`test_r_03b_b4_r2_2_opt2_structural_eligibility_cache.gd`)** | **`21/21 PASS` · `343` asserções · `0` erros/avisos** | `04_validacao/opt2_suite.log` |
| **Regressão focal completa (`38` suítes: `4` unit + `34` integ; `-FailOnWarnings`)** | **`38/38` suítes PASS · `323/323` testes PASS · `0` falhas · `0` erros de suíte · `13.072` asserções** | `04_validacao/focal_38_suites.log` |
| **`H-V03` sem FPS fixo (`12` repetições)** | **`12/12 PASS` · `81` asserções/rep · `0` erros/avisos** | `04_validacao/hv03_r1_uncapped_12reps.log` |

*(Regressão integral completa permanece reservada à consolidação conforme §6.)*

---

## 8. Estado Individual de `OPT3-OBS01` e `OPT3-OBS02`, Limitações e Bloqueadores

| Item | Estado após `B4-R2.3-R1` | Evidência objetiva |
|---|---|---|
| **`OPT3-OBS01`** | **RESOLVIDO E VERIFICADO** | Causa raiz comparada entre `OPT-2 R1` e `OPT-3`; sincronização determinística com limite explícito implementada cobrindo remoção sem trabalhador e com trabalhador; `12/12 PASS` sem FPS fixo e `25/25 PASS` na suíte histórica. |
| **`OPT3-OBS02`** | **RESOLVIDO E VERIFICADO** | Critérios temporais bloqueantes substituídos por verificações determinísticas de trabalho executado (`_active_query_scan_steps` e `_ownership_lookup_steps`), mantendo benchmarks em `µs` como telemetria complementar; RED comprovado sobre `OPT-2 R1` e sobre regressão simulada; GREEN `18/18 PASS`; `WorkTask.is_active() == 167` preservado em `H = 0..4096`. |

### Limitações e pendências preservadas (fora do escopo de `B4-R2.3-R1`)
- **`B4-A01`:** **PERMANECE `ABERTO`** (picos `p95` em `1080p` de `D2-P01` acima de `16,7 ms`, reservados à avaliação/otimizações posteriores autorizadas).
- **Pendências preservadas para a consolidação:** `B4-A01` a `B4-A05`, `OPT1-OBS01`, `OPT1-OBS02`, `OPT2-R1-OBS04`.
- **Contratos e flags preservados:** `use_provenance_economy = true`, `automatic_cancellation_recovery = true`, `use_d2_2_hud = false`, `D-05 = 8,0 s`, GDD v1.3, D2.2, `B0-R2`, `B1-R1`, `B2-R2`, `B2-R3`, `B3-R1`, `D0-A04`, `D4-R1`, `D4-R2`, `P-REC-1` a `P-REC-4`.
- **Bloqueadores mantidos:** `OPT-3` aguarda auditoria e homologação; `OPT-4`, `OPT-6` e `R-03C` permanecem **BLOQUEADAS**; regressão integral reservada à consolidação.

---

## 9. Integridade Git, Organização Física e Manifesto SHA-256

- **Diretório de evidências:** `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B4\R2_3_OPT3\R1\` (`00_preflight/` a `08_git_final/` + `MANIFEST_SHA256.txt` autoverificado).
- **Preservação:** checkout principal `C:\Projetos\Dawn of Kin` intacto em `develop` (`94c71802`), `main` intacta em `25e0a20f`, tags protegidas intactas, worktree autorizado `C:\Projetos\Dawn_of_Kin_wt_r_03b` limpo e mantido, manifestos anteriores intactos, zero arquivos temporários abandonados e zero processos Godot residuais.

---

**CANDIDATA TÉCNICA B4-R2.3-R1 — AGUARDANDO AUDITORIA INDEPENDENTE.**

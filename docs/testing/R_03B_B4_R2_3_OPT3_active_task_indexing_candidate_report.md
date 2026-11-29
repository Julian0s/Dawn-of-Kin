# Dawn of Kin — Relatório Técnico da Candidata `R-03B B4-R2.3 / OPT-3` (Indexação de Tarefas Ativas e Preservação do Histórico)

**Estado normativo:** `IMPLEMENTADO` · `VALIDADO TECNICAMENTE` · **`CANDIDATA TÉCNICA B4-R2.3 / OPT-3 — AGUARDANDO AUDITORIA INDEPENDENTE.`**  
*(OPT-1 homologada; OPT-2 homologada funcionalmente com ressalva de desempenho; OPT-4, OPT-6 e R-03C permanecem bloqueadas; sem integração à `develop`/`main` ou homologação automática.)*

---

## 1. Rastreabilidade Git, Arquivos Alterados e Referências Protegidas

- **Repositório:** `https://github.com/Julian0s/Dawn-of-Kin`
- **Branch candidata existente:** `feat/r-03b-founding-house-control-mode`
- **Worktree autorizado:** `C:\Projetos\Dawn_of_Kin_wt_r_03b`
- **SHA inicial (`OPT-2 R1` homologada funcionalmente):** `ee1eeeb0ae55670952ae818c329a673bd4b8c05a` *(executável `OPT-2 R1`: `c2b4e4bf7982b672112acc0b1962c776d5ca3b4c`)*
- **SHA executável testado (`OPT-3`):** `cb1fc4ec1fea212351ca05a0df5890ed40c89847`
- **SHA remoto final:** commit exclusivamente documental sobre `cb1fc4ec1fea212351ca05a0df5890ed40c89847` contendo apenas este relatório (`EXECUTABLE_DIFF_NON_DOC_COUNT = 0`, registrado em `08_git_final/git_final_state.json`).

### Arquivos alterados no commit executável (`cb1fc4ec1fea212351ca05a0df5890ed40c89847`)

| Arquivo | Tipo | Alteração |
|---|---|---|
| `src/rts/community_work_board.gd` | Produção (único) | `+63 / -13` linhas — indexação focal de tarefas ativas e pertencimento por identidade (`_active_tasks`, `_owned_tasks_by_instance_id`, `_active_tasks_by_instance_id`), preservando integralmente `_tasks` e `_active_by_source_id` |
| `tests/integration/test_r_03b_b4_r2_3_opt3_active_task_indexing.gd` | Teste permanente | `+1.005` linhas — suíte permanente `OPT3-T01`–`OPT3-T18` (`3.847` asserções) |
| `tests/integration/test_r_03b_b4_r2_3_opt3_active_task_indexing.gd.uid` | Metadado UID | `+1` linha gerada pelo `--import` oficial |

### Referências protegidas e manifestos preservados intactos
- `OPT-1 homologada`: `e9d0cefcecc280fe04ed2133fc9228b922b1d131` · `B4 original`: `e48f7355b6e7447e246bd226989542df9b701884`
- `develop`: `94c718024359dc7ff8360949313969b3ceaf9776` · `main`: `25e0a20f1d6a2f10a9e059afe69759fbe263db4a`
- Tags: `t1-complete` (`2808799c43b815cf876144807f41f92902bc2983`), `t2-complete` (`f7c24592e3a6d936dbcb63f648c474280695ab9b`), `t3-3-complete` (`3c6fc0bd36fc3828af5a89662fb23cfb60d37865`)
- `C:\Projetos\Dawn of Kin\project.godot` (SHA-256): `AEEFDA2810DA5C4EDFA9BF5F2A47A5841F8597238C8DAB4C2E202FAF70307613`
- Manifesto `OPT-2 R1` (`79` entradas): `BAAF907766C3024AE2BFD0ABB2201E56D0BFC7E99F2D6E5649B143DF98230881`
- Manifesto `Reteste R2` (`109` entradas): `E9F8ADBD75C55FD571948582789D8594B93CB9511614A90D459D1E61406AA259`

---

## 2. Baseline Residual Medido na `OPT-2 R1` (`H = 0, 64, 256, 1024, 4096`)

Antes de qualquer edição de código, o custo residual do histórico `H` foi medido sobre `ee1eeeb0` mantendo constantes trabalhadores (`2`), tarefas ativas (`14` pré-cancelamento / `8` pós-cancelamento), grupos (`3`), autorizações, fontes e atribuições (`2`):

- **Fórmula determinística residual sob `OPT-2 R1`:** **`WorkTask.is_active() = 175 + 3 × H`** no evento `D2-P01` (`3` chamadas a `get_active_tasks()`, `1` flush, `2` atribuições; redução prévia de `267 + 5 × H` da `B4` devida à coalescência da `OPT-1`), somada a **`10` verificações lineares `_tasks.has(task)`** (`2` `begin_task_dispatch`, `2` `validate_dispatch_lease_for_installation`, `4` `is_dispatch_lease_valid_for_commit`, `2` `notify_task_updated`).
- **Impacto temporal medido (`OPT-2 R1`, `01_baseline_H/OPT2_R1_baseline_scalability.csv`):** o lote de consultas operacionais ativas cresceu de **`51,3 µs`** (`H=0`) para **`180,4 µs`** (`H=64`), **`983,0 µs`** (`H=256`), **`3.254,5 µs`** (`H=1024`) e **`19.673,5 µs`** (`H=4096`); o evento headless `D2-P01` subiu de `11.884 µs` (`H=0`) para `21.328 µs` (`H=4096`).

---

## 3. Arquitetura da Solução Focal (`CommunityWorkBoard`) e Invariantes

### 3.1 Estruturas e autoridade de manutenção
A manutenção dos índices pertence exclusivamente à classe `CommunityWorkBoard` (`src/rts/community_work_board.gd`), preservando integralmente `_tasks: Array[WorkTask]` (histórico completo sem descarte, limite artificial ou TTL) e `_active_by_source_id: Dictionary`:

- `_active_tasks: Array[WorkTask] = []` — coleção ordenada em FIFO exato (`created_seq`) contendo apenas tarefas ativas (`PENDING_WORKERS`, `IN_PROGRESS`, `BLOCKED_REAUTHORIZATION`).
- `_owned_tasks_by_instance_id: Dictionary = {}` — mapa `task.get_instance_id() -> WorkTask`, validado por identidade real de objeto (`_owned_tasks_by_instance_id.get(iid) == task`) para pertencimento histórico + ativo (rejeita qualquer objeto externo com `task_id` coincidente).
- `_active_tasks_by_instance_id: Dictionary = {}` — mapa `task.get_instance_id() -> WorkTask`, validado por identidade real de objeto (`_owns_active_task`), impedindo duplicatas no índice ativo.

### 3.2 Caminhos de inserção, remoção, ordem pré-sinal e reentrância
- **Inserção (`register_gather_task`):** grava `_tasks`, `_owned_tasks_by_instance_id`, `_active_tasks_by_instance_id`, `_active_tasks` e `_active_by_source_id`, conecta os sinais da fonte e **somente depois** emite `task_registered(task)`.
- **Remoção (`close_task`):** revoga `DispatchLease`, limpa `_active_by_source_id`, desconecta sinais da fonte, aplica `final_state`, `clear_assignment()`, `revoke_tree_cut()`, chama `_remove_active_task(task)` (`remove_at` preservando ordem FIFO em `O(A)`) e **somente depois** emite `task_closed(task)`. A tarefa encerrada permanece permanentemente em `_tasks` e `_owned_tasks_by_instance_id`.
- **Reautorização e bloqueio (`reauthorize_gather_task`, `block_for_reauthorization`):** operam em `O(1)` via `_owns_active_task(task)` mantendo a tarefa in-place em `_active_tasks` (identidade, grupo e posição FIFO preservados).
- **Notificação (`notify_task_updated`):** valida pertencimento histórico+ativo via `_owns_task(task)` em `O(1)` (preservando a semântica histórica anterior) e remove defensivamente de `_active_tasks` caso `not task.is_active()`, sem jamais ressuscitar tarefa cancelada/encerrada.
- **Limpeza defensiva e teardown:** `get_active_task_for_source`, `_on_source_tree_exited` e `_on_source_depleted` removem entradas obsoletas; `teardown()` limpa todas as coleções, desconecta callbacks, revoga todos os leases e `CutAuthorization`.
- **Coleções independentes e reentrância:** `get_active_tasks()`, `get_pending_tasks()`, `get_blocked_tasks()`, `get_tasks_in_group()` e `get_all_tasks()` sempre retornam novos arrays independentes, garantindo iteração segura mesmo quando callbacks reentrantes (ou `CommunityTaskDispatcher`) fecham/registram tarefas durante a iteração.
- **Auditoria de mutações externas em `WorkTask.state`:** todas as mutações diretas existentes em `CommunityTaskDispatcher` (linhas `450, 663, 673, 712, 785, 1229, 1299, 1379`) e nos testes operam exclusivamente entre estados ativos (`PENDING_WORKERS`, `IN_PROGRESS`, `BLOCKED_REAUTHORIZATION`); todo encerramento em produção passa por `close_task()`.

### 3.3 Complexidade anterior vs posterior (`A` = tarefas ativas, `H` = tarefas encerradas, `S` = fontes selecionadas)

| Operação | Anterior (`OPT-2 R1`) | Posterior (`OPT-3`) | Depende de `H`? |
|---|---|---|---|
| `get_active_tasks`, `get_pending_tasks`, `get_blocked_tasks` | `O(H + A)` | **`O(A)`** | **Não** |
| `get_tasks_in_group`, `has_active_tasks_in_group`, `get_group_resource_id`, `get_active_task_for_unit` | `O(H + A)` | **`O(A)`** | **Não** |
| `begin_task_dispatch`, `validate_dispatch_lease_for_installation`, `is_dispatch_lease_valid_for_commit` | `O(H + A)` (`_tasks.has`) | **`O(1)`** | **Não** |
| `notify_task_updated`, `reauthorize_gather_task`, `block_for_reauthorization` | `O(H + A)` (`_tasks.has`) | **`O(1)`** | **Não** |
| `get_active_task_for_source`, `get_cancellable_tasks_for_sources` | `O(1)` / `O(S)` | `O(1)` / `O(S)` | **Não** |
| `register_gather_task` / `close_task` | `O(1)` / `O(1..A)` | `O(1)` / **`O(A)`** | **Não** |
| **`get_all_tasks()`** *(consulta histórica intencional)* | `O(H + A)` | `O(H + A)` | **Sim (legítimo)** |
| **`teardown()`** *(revogação/limpeza total)* | `O(H + A)` | `O(H + A)` | **Sim (legítimo)** |

---

## 4. Evidência RED → GREEN e Matriz `OPT3-T01`–`OPT3-T18`

- **RED autêntico (`02_red_green/red_run_clean.log`, sobre `OPT-2 R1` `ee1eeeb0`):** `18` testes · `3.847` asserções · **`16 PASS / 2 FAIL`** (`0` erros de suíte). As únicas falhas foram a dependência linear de `H` em `OPT3-T01` (`H0=28,0 µs` → `H1024=2.427,7 µs`, razão **`86,66×`**) e `OPT3-T17` (`H0=14,4 µs` → `H1024=2.456,7 µs`, razão **`170,45×`**); os `16` contratos funcionais saudáveis passaram intactos.
- **GREEN final (`02_red_green/green_run_clean.log`, sobre `cb1fc4ec`):** **`18/18 PASS` · `0` falhas · `0` erros · `3.847` asserções · `4.152 ms`**.

| ID | Cenário coberto (`test_r_03b_b4_r2_3_opt3_active_task_indexing.gd`) | RED | GREEN | Asserções |
|---|---|---:|---:|---:|
| `OPT3-T01` | Histórico crescente (`H=0` vs `H=1024`) não aumenta varredura ativa + equivalência | **FAIL** (`86,66×`) | **PASS** | `1.072` |
| `OPT3-T02` | Registro individual, registro em grupo e independência das coleções retornadas | PASS | **PASS** | `32` |
| `OPT3-T03` | Registro repetido da mesma fonte (idempotência sem duplicação) | PASS | **PASS** | `24` |
| `OPT3-T04` | Estados ativos canônicos `PENDING_WORKERS`, `IN_PROGRESS`, `BLOCKED_REAUTHORIZATION` | PASS | **PASS** | `37` |
| `OPT3-T05` | Encerramento `COMPLETED`, `FAILED`, `CANCELLED`, preservação do histórico e não-ressurreição | PASS | **PASS** | `34` |
| `OPT3-T06` | Reautorização mantendo identidade, `CutAuthorization`, grupo e posição FIFO | PASS | **PASS** | `29` |
| `OPT3-T07` | Cancelamento seletivo preservando demais categorias sob histórico acumulado | PASS | **PASS** | `74` |
| `OPT3-T08` | Fonte esgotada (`depleted`) ou removida da `SceneTree` (`tree_exited`) | PASS | **PASS** | `20` |
| `OPT3-T09` | Pertencimento real ao WorkBoard e rejeição de objeto externo com `task_id` coincidente | PASS | **PASS** | `10` |
| `OPT3-T10` | Ciclo integral de `DispatchLease` (criação, validação, instalação, commit, aborto, revogação) | PASS | **PASS** | `155` |
| `OPT3-T11` | Callbacks reentrantes em `task_registered` e `task_closed` + re-registro seguro | PASS | **PASS** | `24` |
| `OPT3-T12` | Coerência de todas as consultas durante sinais `task_updated` | PASS | **PASS** | `66` |
| `OPT3-T13` | `teardown()` e `configure()` com limpeza total e reutilização limpa | PASS | **PASS** | `52` |
| `OPT3-T14` | Equivalência FIFO, grupos e ordem histórica em transições mistas contra varredura integral | PASS | **PASS** | `200` |
| `OPT3-T15` | Conservação econômica `D0-A04` (`RegionalConservationAudit`) e flags preservadas sob `H=64` | PASS | **PASS** | `106` |
| `OPT3-T16` | `D2-P01` com histórico acumulado (`H=256`, `1` flush, `2` atribuições, `8` ativas, `270` totais) | PASS | **PASS** | `290` |
| `OPT3-T17` | Escalabilidade `H = 0, 64, 256, 1024` (consultas ativas + pertencimento `O(1)`) | **FAIL** (`170,45×`) | **PASS** | `1.459` |
| `OPT3-T18` | Preservação integral de `OPT-1` (`1` flush), `OPT-2` (`8` evals, `14` hits, `2` revals) e `B2-R2` | PASS | **PASS** | `163` |

---

## 5. Validação Automatizada, Suítes Focais e Smoke 26 Pontos

| Verificação | Resultado observado | Evidência |
|---|---|---|
| `.\tools\validate.ps1` | **`Validation PASSED (0 errors, 0 warnings, 241 scripts checked)`** | `04_validacao/validate.log` |
| `git diff --check` | **PASS (`0`)** | `04_validacao/git_diff_check.log` |
| `.import` em `docs/design/` | **`0`** | `04_validacao/validate.log` |
| **Smoke `MainScene` (`26` pontos, `-FailOnWarnings`)** | **`26/26 PASS` · `0` falhas** (`D0-A04`, teardown `B2-R3`, `D-05=8,0 s`, `use_d2_2_hud=false`) | `04_validacao/smoke.log`, `smoke_summary.json` |
| **Regressão focal (`38` suítes: `4` unit + `34` integ; `-FailOnWarnings`)** | Passada em lote: `37/38` suítes PASS (`322/323` testes, `12.995` asserções, `0` erros/avisos). A única falha ocorreu em `test_r2_hv03` (`test_r_03a_d1_selection_and_authorization.gd` L1825, corrida pré-existente processo/física: `await wait_process_frames(2)` sem `wait_physics_frames` quando um trabalhador é atribuído antes de `remove_child`). Verificação dedicada sem alterar teste histórico: **`25/25 PASS` (`588` asserções)** sob `--fixed-fps 60` (`integ02_fixed60_pass.log`), `4/5 PASS` sem cap sob `Invoke-Godot` (`task-762`) e `3/3 PASS` sob Python (`task-748`). | `04_validacao/focal_38_suites.log`, `integ02_fixed60_pass.log` |

*(Regressão integral permanece reservada à consolidação conforme §11.)*

---

## 6. Escalabilidade Comparativa (`OPT-2 R1` vs `OPT-3`, `H = 0..4096`) e Memória

Medições na mesma fixture (`MainScene`, `2` trabalhadores, `14 → 8` tarefas ativas, `1` flush, `2` atribuições, `all_valid = true` em todos os pontos; contagens determinísticas via profiler remoto e tempos limpos sem profiler em passadas separadas; `05_escalabilidade/OPT2_R1_vs_OPT3_H_scalability.csv`):

| `H` | `WorkTask.is_active()` A (`OPT-2 R1`) | `WorkTask.is_active()` B (`OPT-3`) | Consultas ativas A (`µs`) | Consultas ativas B (`µs`) | Pertenc./reauth A (`µs`) | Pertenc./reauth B (`µs`) | `get_all_tasks()` A / B (`µs`) | Insert+close A / B (`µs`) | Dispatcher `D2-P01` A / B (`µs`) | Memória adicional B − A |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **`0`** | `175` | **`167`** | `51,3` | **`40,5`** | `1.360,7` | `1.076,3` | `0,8` / `0,6` | `1.261,9` / `1.237,1` | `5.431` / `4.981` | `0,00 KB` |
| **`64`** | `367` | **`167`** | `180,4` | **`30,4`** | `1.317,9` | `1.048,8` | `0,6` / `0,6` | `1.085,5` / `1.097,3` | `5.033` / `5.171` | `+5,40 KB` |
| **`256`** | `943` | **`167`** | `983,0` | **`36,5`** | `1.297,9` | `1.017,3` | `0,6` / `0,6` | `2.076,3` / `1.143,3` | `5.154` / `4.784` | `+20,83 KB` |
| **`1024`** | `3.247` | **`167`** | `3.254,5` | **`86,3`** | `1.263,8` | `1.288,5` | `0,6` / `0,7` | `1.086,6` / `1.989,2` | `4.680` / `5.606` | `+82,35 KB` |
| **`4096`** | `12.463` | **`167`** | **`19.673,5`** | **`45,3`** | `1.888,0` | **`1.323,3`** | `0,7` / `0,6` | `1.792,7` / `1.153,2` | `7.057` / **`5.585`** | `+328,35 KB` |

- **Eliminação da dependência de `H`:** `WorkTask.is_active()` passa de `175 + 3 × H` para **`167` constante** (`-98,7%` em `H=4096`), e o lote de consultas operacionais ativas cai **`434,3×`** em `H=4096` (`19.673,5 → 45,3 µs`), sem overhead em `H=0` (`51,3 → 40,5 µs`).
- **Consumo de memória (separando histórico preservado vs índice novo):** manter `4.096` `WorkTask` encerradas em `_tasks` já ocupa `27.184,11 KB` em `OPT-2 R1` (histórico preservado intacto); a indexação `OPT-3` adiciona apenas **`+328,35 KB`** em `H=4096` (`~82 bytes/tarefa` no dicionário `_owned_tasks_by_instance_id`, `+1,2%` sobre o histórico).

---

## 7. Benchmarks Gráficos em Tomada CA — Snapshots Simétricos (§13)

- **Equivalência garantida:** ambos os braços (`OPT-2 R1` `ee1eeeb0` e `OPT-3` `cb1fc4ec`) foram executados a partir de **snapshots `git archive --import` idênticos** criados fora dos checkouts permanentes (sem `.git`), mesma Godot `4.7.2.stable`, `gl_compatibility`, `Jolt Physics`, `VSync DISABLED`, plano `Equilibrado`, clock `1910,0 MHz`, **`all_ac_continuous = true`** (`100% → 100%`), ordem A/B balanceada e ambos os snapshots removidos automaticamente no `finally:`.
- **Invariantes em `40/40` execuções controladas:** `all_valid = true`, `flushes = 1,0`, `assigned = 2,0`, `recovery_frames_max = 1`, `gt_100 = 0`.

### 7.1 Cenários controlados `D2-P01` (`H = 0` e `H = 1024`, 5 pares AB/BA = 50 eventos/braço por resolução)

| Cenário / Resolução | `OPT-2 R1` `p50` / `p95` / `p99` / `max` (agreg.) | `OPT-3` `p50` / `p95` / `p99` / `max` (agreg.) | Delta pareado mediano `Δp95` | Flush Dispatcher med (`OPT-2 R1` → `OPT-3`) | Eventos `> 16,7 ms` (`OPT-2 R1` → `OPT-3`) |
|---|---:|---:|---:|---:|---:|
| **`D2-P01 H=0` `1280×720`** | `13,893` / `22,501` / `38,868` / `38,868` | **`13,637` / `16,088` / `16,532` / `16,532`** | **`-1,968 ms`** | `6,141 → 5,470 ms` | `8/50` → **`0/50`** |
| **`D2-P01 H=0` `1920×1080`** | `16,886` / `31,134` / `41,999` / `41,999` | **`16,304` / `26,307`** / `47,958` / `47,958` | `+1,319 ms` | `7,527 → 6,923 ms` | `26/50` → **`20/50`** |
| **`D2-P01 H=1024` `1280×720`** | `16,261` / `20,414` / `25,153` / `25,153` | **`13,215` / `15,752` / `18,388` / `18,388`** | **`-4,355 ms`** *(`5/5` pares)* | `6,080 → 5,859 ms` | `21/50` → **`1/50`** |
| **`D2-P01 H=1024` `1920×1080`** | `19,783` / `29,047` / `44,964` / `44,964` | **`15,253` / `19,286` / `27,766` / `27,766`** | **`-5,447 ms`** *(`4/5` pares)* | `7,884 → 6,671 ms` | `50/50` → **`14/50`** |

### 7.2 Controle ambiental (`B4-S01`) e sustentado representativo (`B4-S07`, 3 pares AB/BA/AB por resolução)

| Cenário / Resolução | `OPT-2 R1` `p50` / `p95` med | `OPT-3` `p50` / `p95` med | `Δp95` mediano pareado | `> 100 ms` |
|---|---:|---:|---:|---:|
| **`B4-S01` `1280×720`** *(controle)* | `3,476` / `4,787 ms` | `3,427` / `4,861 ms` | `+0,074 ms` | `0` |
| **`B4-S01` `1920×1080`** *(controle)* | `7,347` / `10,270 ms` | `7,265` / **`9,350 ms`** | `-0,898 ms` | `0` |
| **`B4-S07` `1280×720`** *(sustentado)* | `3,728` / `5,636 ms` | `3,704` / `5,767 ms` | `+0,090 ms` | `0` |
| **`B4-S07` `1920×1080`** *(sustentado)* | `6,907` / `10,747 ms` | `7,109` / **`10,339 ms`** | `-0,408 ms` | `0` |

---

## 8. Limitações, Achados Residuais e Pendências Preservadas (§14–§15)

- **Estado de `B4-A01`:** **PERMANECE `ABERTO`.** Apesar dos ganhos expressivos sob histórico acumulado (`D2-P01 H=1024` `1080p` `pooled_p95` `29,047 → 19,286 ms`, violações `>16,7 ms` `50/50 → 14/50`, e `720p` abaixo de `16,7 ms` tanto em `H=0` [`16,088 ms`] quanto em `H=1024` [`15,752 ms`]), os picos `p95` em `1080p` de `D2-P01` seguem acima de `16,7 ms` (`26,307 ms` em `H=0`, `19,286 ms` em `H=1024`), condicionados por navegação, HUD e rasterização (escopo não autorizado nesta etapa).
- **Observação positiva sobre snapshots simétricos:** sob snapshots `git archive --import` idênticos, `B4-S01 1080p` operou de forma estável em ambos os braços (`10,270` vs `9,350 ms`), sem reproduzir a divergência worktree-vs-archive da R2; `OPT2-R1-OBS04` permanece contudo formalmente preservada para a consolidação conforme §15.
- **Pendências preservadas intactas para a consolidação (§15):** `B4-A01`, `B4-A02` (escalabilidade residual fora de `H`), `B4-A03`, `B4-A04`, `B4-A05`, `OPT1-OBS01`, `OPT1-OBS02`, `OPT2-R1-OBS04`. (`OPT2-OBS01`, `OBS02` e `OBS03` permanecem resolvidas.)

---

## 9. Evidências Externas e Manifesto SHA-256

- **Diretório autorizado:** `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B4\R2_3_OPT3\` (`00_preflight/` a `08_git_final/` + `MANIFEST_SHA256.txt` autoverificado).
- **Organização física:** `1` checkout principal protegido (`C:\Projetos\Dawn of Kin`, intacto) + `1` worktree candidato ativo (`C:\Projetos\Dawn_of_Kin_wt_r_03b`, limpo); snapshots `_tmp_snap_A_opt2_r1` e `_tmp_snap_B_opt3` removidos; zero processos Godot residuais.

---

**CANDIDATA TÉCNICA B4-R2.3 / OPT-3 — AGUARDANDO AUDITORIA INDEPENDENTE.**

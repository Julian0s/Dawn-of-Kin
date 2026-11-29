# Dawn of Kin — Relatório Técnico da Revisão `R-03B B4-R2.2-R1` (`OPT-2` Revisada + Benchmarks Gráficos em CA)

**Estado normativo:** `IMPLEMENTADO` · `VALIDADO TECNICAMENTE` · `CANDIDATA TÉCNICA B4-R2.2-R1 — AGUARDANDO AUDITORIA INDEPENDENTE.`  
*(OPT-2 ainda NÃO homologada; OPT-1 permanece definitivamente homologada; OPT-3, OPT-4, OPT-6 e R-03C permanecem bloqueadas.)*

---

## 1. Rastreabilidade Git, Arquivos Modificados e Referências Protegidas

- **Repositório:** `https://github.com/Julian0s/Dawn-of-Kin`
- **Worktree autorizado:** `C:\Projetos\Dawn_of_Kin_wt_r_03b`
- **Branch candidata existente:** `feat/r-03b-founding-house-control-mode`
- **SHA inicial (`OPT-2` original):** `f98646cab20fcb349daa4932e7f820f6f046c04a` *(executável `OPT-2` anterior: `f29c256f2fb97f45e4c150008e301a0c67ca6e95`)*
- **SHA executável testado (`OPT-2 R2.2-R1`):** `c2b4e4bf7982b672112acc0b1962c776d5ca3b4c`
- **SHA remoto final:** commit exclusivamente documental publicado sobre `c2b4e4bf7982b672112acc0b1962c776d5ca3b4c`, contendo exclusivamente este relatório (`EXECUTABLE_DIFF_NON_DOC_COUNT = 0`, registrado em `07_git_final/git_final_state.json`).

### Arquivos alterados no commit executável (`c2b4e4bf7982b672112acc0b1962c776d5ca3b4c`)

| Arquivo | Tipo | Alteração |
|---|---|---|
| `src/rts/community_task_dispatcher.gd` | Produção (único) | `+16 / -9` linhas em `_check_task_structural_eligibility_cached()` — eliminação da máscara de 20 bits (`OPT2-OBS01`) via dicionário aninhado inteiro sem perda |
| `tests/integration/test_r_03b_b4_r2_2_opt2_structural_eligibility_cache.gd` | Teste permanente | `+312 / -2` linhas — correção descritiva de `OPT2-T10` + novos testes `OPT2-T19` (`OPT2-OBS01`), `OPT2-T20` e `OPT2-T21` (`OPT2-OBS02`) |

### Referências protegidas e manifestos históricos preservados intactos
- `OPT-1 homologada`: `e9d0cefcecc280fe04ed2133fc9228b922b1d131` (executável `8628484606d97cb479fa42ba208653f473778be1`)
- `B4 original`: `e48f7355b6e7447e246bd226989542df9b701884`
- `develop`: `94c718024359dc7ff8360949313969b3ceaf9776`
- `main`: `25e0a20f1d6a2f10a9e059afe69759fbe263db4a`
- Tags: `t1-complete` (`2808799c43b815cf876144807f41f92902bc2983`), `t2-complete` (`f7c24592e3a6d936dbcb63f648c474280695ab9b`), `t3-3-complete` (`3c6fc0bd36fc3828af5a89662fb23cfb60d37865`)
- `C:\Projetos\Dawn of Kin\project.godot` (SHA-256): `AEEFDA2810DA5C4EDFA9BF5F2A47A5841F8597238C8DAB4C2E202FAF70307613`
- Manifestos históricos preservados: `B4` (`B37F9D87...406B2C`), `B4-R1` (`0EA4763A...2FE7DED`), `OPT-1` (`12AB88B6...CDE4EF`), `OPT-2` (`E0F1E967...57E2828`).

---

## 2. Resolução Individual de `OPT2-OBS01`, `OPT2-OBS02` e `OPT2-OBS03`

| Pendência | Estado após `R2.2-R1` | Síntese objetiva |
|---|---|---|
| **`OPT2-OBS01`** | **RESOLVIDO E VERIFICADO** | Substituída a chave truncada `(int(task.kind) << 20) \| (def.unit_weight & 0xFFFFF)` por dicionário aninhado inteiro `eval_cache["task_structural"][uid][task_kind][unit_weight] -> String`. Red autêntico (`OPT2-T19`: colisão real entre peso `10` e `(1 << 20) + 10 = 1048586` em ambos os sentidos) → GREEN (`21/21 PASS`). Pesos homologados preservados (`wood=2`, `stone=3`, `food=1`); zero alteração em `ResourceDefinition`. |
| **`OPT2-OBS02`** | **RESOLVIDO E VERIFICADO** | Comentário de `OPT2-T10` corrigido para refletir exatamente cancelamento e bloqueio em `task_waiting`. Adicionados `OPT2-T20` (disponibilidade da unidade `busy -> livre` e `livre -> busy` dentro de callback de `task_waiting`) e `OPT2-T21` (aptidão/permissão `ADULT -> CHILD` em `task_waiting`, verificando `age_restricted_task`, precedência das 4 categorias e transição a `BLOCKED_REAUTHORIZATION` sem tocar `_try_dispatch_unit_to_task`). Ambos passaram antes mesmo da edição em produção, comprovando higidez da invalidação sem fabricar RED artificial. |
| **`OPT2-OBS03`** | **RESOLVIDO E VERIFICADO EM TOMADA CA** | Campanha comparativa A/B (`OPT-1` vs `OPT-2 R1`) concluída integralmente em alimentação CA contínua (`all_ac_continuous = true`, bateria `72% -> 77%`), cobrindo `5` pares intercalados AB/BA em `720p` e `1080p` no cenário prioritário `D2-P01`, os `6` subcenários de `run_d2_p01_benchmark.gd` e os `9` cenários sustentados + `D-05` (`B4-S01..S09`) em ambas as resoluções. |

---

## 3. Evidência RED → GREEN, Validação Focal e Smoke 26 Pontos

| Verificação | Resultado observado após última alteração executável | Evidência |
|---|---|---|
| **RED autêntico (`f98646c` + novos testes)** | `21` testes, `343` asserções, **`20 PASS / 1 FAIL`** (`5` falhas estritamente na colisão de 20 bits de `OPT2-T19`; `OPT2-T20` e `OPT2-T21` PASS como contratos saudáveis) | `R1/01_red_green/red_run_clean.log` |
| **GREEN final (`OPT2-T01`–`T21`)** | **`21/21 PASS`**, **`343` asserções**, `0` falhas, `0` erros, `0` avisos, `0` vazamentos | `R1/01_red_green/green_run_clean.log` |
| **`.\tools\validate.ps1`** | **`Validation PASSED (0 errors, 0 warnings, 240 scripts checked)`** | `R1/02_validacao/validate.log` |
| **`git diff --check`** | **PASS (`0`)** | `R1/02_validacao/git_diff_check.log` |
| **`.import` sob `docs/design/`** | **`0`** | `R1/02_validacao/focal_37_suites.log` |
| **Regressão focal relacionada (`37` suítes: `4` unit + `33` integ; `FailOnWarnings`)** | **`37/37` suítes PASS · `305/305` testes PASS · `0` falhas · `0` erros · `9.148` asserções** *(explicitamente focal; regressão integral de 112 suítes permanece reservada à consolidação)* | `R1/02_validacao/focal_37_suites.log` |
| **Smoke `MainScene` (`26` pontos)** | **`26/26 PASS` · `0` falhas** (`D0-A04`, teardown `B2-R3`, `D-05=8,0 s`, `use_d2_2_hud=false`) | `R1/02_validacao/smoke.log`, `smoke_summary.json` |

---

## 4. Benchmarks Gráficos em Tomada CA (`OPT-1` vs `OPT-2 R2.2-R1`)

- **Condições verificadas (mesma campanha A/B em CA):** Intel Core i7-8650U, Intel UHD Graphics 620, 16 GB RAM, Windows, Godot `4.7.2.stable`, `gl_compatibility`, `Jolt Physics`, `VSync OFF`, `FPS limit = 0`, `time_scale = 1.0`, **`all_ac_continuous = true`** (`72% -> 77%`, carregando).

### 4.1 Cenário prioritário controlado `D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE` (5 pares intercalados AB/BA por resolução — 50 eventos por braço)

| Métrica (`controlled_opt2.gd`, CA) | `720p` OPT-1 | `720p` OPT-2 R1 | Delta `720p` | `1080p` OPT-1 | `1080p` OPT-2 R1 | Delta `1080p` |
|---|---:|---:|---:|---:|---:|---:|
| Flushes / evento (`idle=0`) | `1,0` | `1,0` | preservado | `1,0` | `1,0` | preservado |
| Atribuições / evento | `2,0` | `2,0` | preservado | `2,0` | `2,0` | preservado |
| Evals estruturais / evento | n/d | `8,0` | — | n/d | `8,0` | — |
| Cache hits estruturais / evento | n/d | `14,0` | — | n/d | `14,0` | — |
| Invalidações / evento | n/d | `2,0` | — | n/d | `2,0` | — |
| Revalidações vivas / evento | n/d | `2,0` | — | n/d | `2,0` | — |
| Flush do Dispatcher (mediana) | `6,567 ms` | **`6,095 ms`** | **`-0,472 ms (-7,19%)`** | `8,942 ms` | **`7,072 ms`** | **`-1,870 ms (-20,91%)`** |
| `p50` agregado (N=50) | `14,163 ms` | **`13,967 ms`** | **`-0,197 ms (-1,39%)`** | `19,590 ms` | **`17,370 ms`** | **`-2,221 ms (-11,34%)`** |
| `p95` mediana das 5 runs | `15,489 ms` | `16,505 ms` | `+1,016 ms (+6,56%)` | `25,429 ms` | `35,624 ms` | `+10,195 ms (+40,09%)` |
| Delta pareado mediano `p95` | — | — | **`-0,142 ms`** | — | — | `+6,387 ms` |
| `p95` agregado (N=50) | `25,178 ms` | **`24,449 ms`** | **`-0,729 ms (-2,90%)`** | `33,004 ms` | `42,317 ms` | `+9,313 ms` |
| `p99` agregado (N=50) | `38,937 ms` | **`26,179 ms`** | **`-12,758 ms`** | `35,940 ms` | `49,010 ms` | `+13,070 ms` |
| `max` (N=50) | `44,377 ms` | **`30,301 ms`** | **`-14,076 ms`** | `43,295 ms` | `52,146 ms` | `+8,851 ms` |
| Eventos `> 16,7 ms` | `17/50 (34%)` | **`10/50 (20%)`** | **`-41,2%`** | `42/50 (84%)` | **`30/50 (60%)`** | **`-28,6%`** |
| Eventos `> 100 ms` | `0` | `0` | preservado | `0` | `0` | preservado |
| Recuperação pós-evento (quadros) | `[1]` | `[1]` | preservado | `[1]` | `[1]` | preservado |

#### Resultados pareados individuais (`controlled_paired_OPT1_vs_OPT2_R1.csv`)

| Resolução | Par | Ordem | `OPT1 p50` | `OPT2_R1 p50` | `OPT1 p95` | `OPT2_R1 p95` | `Δp95` | `OPT1 flush` | `OPT2_R1 flush` | `Δflush` | `OPT2_R1 pre/post p95` |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| `1280×720` | 1 | OPT1→OPT2_R1 | `13,837` | `14,061` | `15,489` | `16,505` | `+1,016` | `6,561` | `6,095` | `-0,466` | `7,460 / 6,546` |
| `1280×720` | 2 | OPT2_R1→OPT1 | `21,684` | `17,490` | `25,178` | `24,449` | `-0,729` | `9,686` | `7,862` | `-1,824` | `6,923 / 6,793` |
| `1280×720` | 3 | OPT1→OPT2_R1 | `12,973` | `12,470` | `14,160` | `26,179` | `+12,019` | `5,947` | `5,222` | `-0,725` | `6,524 / 8,530` |
| `1280×720` | 4 | OPT2_R1→OPT1 | `13,826` | `13,389` | `15,029` | `14,887` | `-0,142` | `6,567` | `5,803` | `-0,764` | `5,378 / 5,371` |
| `1280×720` | 5 | OPT1→OPT2_R1 | `16,576` | `14,149` | `24,124` | `15,683` | `-8,441` | `7,329` | `6,181` | `-1,148` | `5,892 / 5,685` |
| `1920×1080` | 1 | OPT2_R1→OPT1 | `18,986` | `15,727` | `22,990` | `18,030` | `-4,960` | `8,540` | `7,072` | `-1,468` | `8,550 / 7,902` |
| `1920×1080` | 2 | OPT1→OPT2_R1 | `21,546` | `30,587` | `35,930` | `42,317` | `+6,387` | `9,944` | `13,852` | `+3,908` | `12,660 / 11,726` |
| `1920×1080` | 3 | OPT2_R1→OPT1 | `16,244` | `15,687` | `16,896` | `19,098` | `+2,202` | `7,144` | `6,970` | `-0,174` | `8,934 / 8,498` |
| `1920×1080` | 4 | OPT1→OPT2_R1 | `21,993` | `22,165` | `28,036` | `38,997` | `+10,961` | `10,627` | `10,585` | `-0,042` | `12,759 / 11,441` |
| `1920×1080` | 5 | OPT2_R1→OPT1 | `20,278` | `15,887` | `25,429` | `35,624` | `+10,195` | `8,942` | `6,797` | `-2,145` | `10,171 / 10,252` |

### 4.2 Subcenários históricos de `run_d2_p01_benchmark.gd` (`OPT-1` vs `OPT-2 R1`, CA)

| Resolução | Cenário | `OPT1 p50` | `OPT2_R1 p50` | `OPT1 p95` | `OPT2_R1 p95` | `OPT1 avg` | `OPT2_R1 avg` |
|---|---|---:|---:|---:|---:|---:|---:|
| `1280×720` | `1_TREE_SINGLE` | `4,970` | `6,499` | `7,388` | `8,770` | `5,527` | `6,911` |
| `1280×720` | `6_TREES_LARGEST_BATCH` | `11,211` | `14,061` | `13,662` | `15,811` | `11,196` | `14,152` |
| `1280×720` | `4_ROCKS_BATCH` | `10,154` | `12,301` | `11,965` | `18,686` | `11,505` | `14,133` |
| `1280×720` | `4_BUSHES_BATCH` | `10,807` | `13,053` | `14,247` | `17,209` | `12,044` | `13,358` |
| `1280×720` | `6_TREES_IN_HETEROGENEOUS_14SEL` | `12,381` | `13,984` | `14,434` | `15,218` | `12,446` | `13,946` |
| `1280×720` | **`6_TREES_KEEPING_STONE_FOOD_ACTIVE`** | `24,230` | **`19,750`** | `32,580` | **`24,578`** | `24,690` | **`21,078`** |
| `1920×1080` | `1_TREE_SINGLE` | `10,097` | `7,975` | `13,973` | `21,034` | `11,226` | `12,391` |
| `1920×1080` | `6_TREES_LARGEST_BATCH` | `14,102` | `17,909` | `15,673` | `20,026` | `14,573` | `18,137` |
| `1920×1080` | `4_ROCKS_BATCH` | `14,337` | `11,494` | `17,664` | `19,111` | `15,026` | `13,292` |
| `1920×1080` | `4_BUSHES_BATCH` | `14,971` | `11,648` | `17,213` | `14,675` | `15,079` | `12,165` |
| `1920×1080` | `6_TREES_IN_HETEROGENEOUS_14SEL` | `11,665` | `14,725` | `13,722` | `16,726` | `12,142` | `15,362` |
| `1920×1080` | **`6_TREES_KEEPING_STONE_FOOD_ACTIVE`** | `19,974` | **`16,861`** | `25,708` | **`19,101`** | `21,532` | **`17,179`** |

### 4.3 Bateria sustentada `B4-S01..S09` + expirações simultâneas `D-05` (`b4_gpu_benchmarks.gd`, CA)

| Resolução | Cenário | `OPT1 p50` | `OPT2_R1 p50` | `OPT1 p95` | `OPT2_R1 p95` | `OPT1 max` | `OPT2_R1 max` | `> 100 ms` |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| `1280×720` | `B4-S01_Idle_MainScene` | `3,731` | `3,984` | `5,819` | `9,578` | `10,618` | `19,030` | `0` |
| `1280×720` | `B4-S02_Founders_And_TempWorkers_Active` | `3,639` | `3,724` | `5,845` | `6,739` | `20,242` | `15,173` | `0` |
| `1280×720` | `B4-S03_Multi_Source_Multi_Category` | `3,575` | `4,229` | `6,073` | `8,982` | `8,097` | `15,644` | `0` |
| `1280×720` | `B4-S04_Six_Trees_Keeping_Stone_Food_Active` | `3,755` | `4,454` | `9,573` | `10,608` | `26,888` | `34,551` | `0` |
| `1280×720` | `B4-S05_Personal_Interruption_And_Return` | `3,667` | `4,389` | `6,151` | `9,041` | `16,604` | `13,520` | `0` |
| `1280×720` | `B4-S06_Simultaneous_Wait_Expirations` (`D-05`) | `3,939` | `5,037` | `6,278` | `10,468` | `13,501` | `18,714` | `0` |
| `1280×720` | `B4-S07_Selective_Cancel_Other_Categories_Running` | `3,968` | `4,579` | `7,711` | `8,804` | `19,413` | `34,611` | `0` |
| `1280×720` | `B4-S08_Legacy_Construction_And_Recovery` | `3,366` | `5,320` | `5,033` | `8,232` | `8,461` | `13,627` | `0` |
| `1280×720` | `B4-S09_Pause_And_Resume` | `3,688` | `4,645` | `5,994` | `9,812` | `10,287` | `23,777` | `0` |
| `1920×1080` | `B4-S01_Idle_MainScene` | `7,715` | `7,259` | `10,093` | `9,547` | `14,512` | `13,671` | `0` |
| `1920×1080` | `B4-S02_Founders_And_TempWorkers_Active` | `7,335` | `7,532` | `11,330` | `11,859` | `15,670` | `19,244` | `0` |
| `1920×1080` | `B4-S03_Multi_Source_Multi_Category` | `7,569` | `6,795` | `12,608` | `8,961` | `16,904` | `12,551` | `0` |
| `1920×1080` | **`B4-S04_Six_Trees_Keeping_Stone_Food_Active`** | `7,054` | **`6,243`** | `16,757` | **`11,480`** | `47,107` | **`38,924`** | `0` |
| `1920×1080` | `B4-S05_Personal_Interruption_And_Return` | `7,663` | `8,547` | `11,307` | `18,270` | `25,261` | `33,377` | `0` |
| `1920×1080` | `B4-S06_Simultaneous_Wait_Expirations` (`D-05`) | `8,232` | `7,870` | `14,622` | `14,451` | `28,775` | `26,289` | `0` |
| `1920×1080` | `B4-S07_Selective_Cancel_Other_Categories_Running` | `7,765` | `7,986` | `14,592` | `17,460` | `39,086` | `46,148` | `0` |
| `1920×1080` | `B4-S08_Legacy_Construction_And_Recovery` | `7,234` | `9,073` | `9,731` | `16,489` | `12,502` | `24,101` | `0` |
| `1920×1080` | `B4-S09_Pause_And_Resume` | `7,793` | `7,878` | `11,881` | `12,872` | `16,444` | `22,348` | `0` |

---

## 5. Evolução Acumulada: `B4 original` → `OPT-1` → `OPT-2 R2.2-R1`

> **Separação metodológica rigorosa (§9):** as métricas da `B4 original` são *referências históricas* da campanha `R2_1_OPT1` (CA) e do diagnóstico `B4-R1`; os dados diretos `OPT-1` vs `OPT-2 R1` da Seção 4 são *medições pareadas na mesma campanha CA*; as contagens de chamadas e `prof_ms` são *instrumentação determinística headless* da `R2_2_OPT2` (com `OPT2-OBS01` preservando a mesma estrutura assintótica em `c2b4e4b`).

| Dimensão | `B4 original` *(ref. histórica)* | `OPT-1 homologada` *(ref. R2.1 / campanha R2.2-R1)* | `OPT-2 R2.2-R1` *(campanha R2.2-R1)* |
|---|---|---|---|
| **Flushes por evento `D2-P01` (`idle`)** | `3,0` (`100` ociosos / 50 ev.) | `1,0` (`0` ociosos) | `1,0` (`0` ociosos) |
| **Chamadas estruturais Dispatcher (`D2-P01`, cont. determinística)** | ~`66` *(em 3 flushes)* | `22` *(em 1 flush)* | **`8`** (`-63,6%` vs `OPT-1`; `14` hits) |
| **Validações identidade regional (`_validate_unit_identity_in_domain`)** | `58` | `26` | **`12`** (`6` fronteiras de autoridade irredutíveis) |
| **Escalabilidade `W=32, T=14` não atribuído (cont. determinística)** | — | `544` evals (`395,95 ms` profiler) | **`32` evals** (`43,36 ms` profiler; **`-94,1%`**) |
| **Flush Dispatcher `D2-P01` `720p` (CA)** | `8,813 ms` *(ref. R2.1)* | `6,567 ms` *(campanha R2.2-R1)* | **`6,095 ms`** (`-7,19%` vs OPT-1) |
| **Flush Dispatcher `D2-P01` `1080p` (CA)** | `11,381 ms` *(ref. R2.1)* | `8,942 ms` *(campanha R2.2-R1)* | **`7,072 ms`** (`-20,91%` vs OPT-1) |
| **`D2-P01` `720p` `p50` agregado / `> 16,7 ms` (CA)** | `16,276 ms` / `22/50` *(ref. R2.1)* | `14,163 ms` / `17/50` *(R2.2-R1)* | **`13,967 ms` / `10/50`** |
| **`D2-P01` `1080p` `p50` agregado / `> 16,7 ms` (CA)** | `21,276 ms` / `50/50` *(ref. R2.1)* | `19,590 ms` / `42/50` *(R2.2-R1)* | **`17,370 ms` / `30/50`** |
| **`D2-P01` `1080p` `p95` agregado / run med (CA)** | `43,460 ms` / `24,365 ms` *(ref. R2.1)* | `33,004 ms` / `25,429 ms` *(R2.2-R1)* | `42,317 ms` / `35,624 ms` *(ver §6)* |
| **Quadros `> 100 ms` (todos cenários CA)** | `0` | `0` | **`0`** |

---

## 6. Estado Residual de `B4-A01` e `B4-A02`, Limitações e Pendências Preservadas

- **`B4-A01` (`p95 <= 16,7 ms` global):** **ABERTO.**
  - Embora `OPT-2 R1` tenha reduzido o tempo síncrono do Dispatcher (`6,567 → 6,095 ms` em `720p` em 5/5 pares e `8,942 → 7,072 ms` em `1080p` em 4/5 pares), o `p50` agregado (`14,163 → 13,967 ms` e `19,590 → 17,370 ms`), o total de violações `> 16,7 ms` (`17 → 10` em `720p`, `42 → 30` em `1080p`), o cenário literal `6_TREES_KEEPING_STONE_FOOD_ACTIVE` (`32,580 → 24,578 ms` em `720p`, `25,708 → 19,101 ms` em `1080p`) e o sustentado `B4-S04` em `1080p` (`16,757 → 11,480 ms`), os picos `p95` do evento `D2-P01` continuam acima de `16,7 ms` (`24,449 ms` / `42,317 ms` agregados). Além disso, em `1080p` na bateria controlada, a cauda `p95` de `OPT-2 R1` superou a de `OPT-1` em 4/5 pares (delta pareado mediano `+6,387 ms`, inclusive com `flush = 6,797 ms` no par 5), e na passada única sustentada `1080p` os cenários `B4-S05` (`18,270 ms`) e `B4-S07` (`17,460 ms`) ultrapassaram `16,7 ms`. Em carga base de 2 trabalhadores, a economia adicional de `~1,87 ms` no Dispatcher da `OPT-2` é menor que a variância de quadro em `1080p` dos demais subsistemas do evento (navegação, HUD e rasterização), os quais não pertencem ao escopo desta missão.
- **`B4-A02` (escalabilidade do Dispatcher):** **PARCIALMENTE MITIGADO — ABERTO.** Fator $(G + T_u)$ eliminado em segmentos livres de mutação, mantendo $O(W^2)$ interno em `validate_unit_identity`, $K$ reavaliações após dispatches reais e fator histórico $H$ (reservado à `OPT-3`).
- **Pendências preservadas intactas para resolução na consolidação (§10):** `B4-A03`, `B4-A04`, `B4-A05`, `OPT1-OBS01`, `OPT1-OBS02`.

---

## 7. Trilha de Evidências Externas, Manifesto SHA-256 e Organização Física

- **Diretório da revisão:** `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B4\R2_2_OPT2\R1\` (`00_preflight/` a `07_git_final/` + `MANIFEST_SHA256.txt` completo e autoverificado).
- **Organização física:** apenas 1 checkout principal permanente (`C:\Projetos\Dawn of Kin`, intacto) e 1 worktree candidato temporário ativo (`C:\Projetos\Dawn_of_Kin_wt_r_03b`, limpo após push); snapshot temporário `_tmp_snap_opt1` removido automaticamente; zero arquivos `.import` sob `docs/design/`; zero processos Godot em aberto.

---

**CANDIDATA TÉCNICA B4-R2.2-R1 — AGUARDANDO AUDITORIA INDEPENDENTE.**

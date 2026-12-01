# Dawn of Kin — R-03B B4-A01 — Verificação focal final de desempenho e preparação do encerramento condicionado

**Classificação final: `C — BLOQUEADO` (bloqueio normativo por novos recortes fora da exceção dos seis recortes excederem `p95 = 16,7 ms`, sem quadros acima de `100 ms`).**

> [!IMPORTANT]
> A classificação **C — BLOQUEADO** decorre exclusivamente da aplicação estrita do orçamento normativo (`p95 <= 16,7 ms`) aos recortes fora da exceção delimitada de seis recortes (`B4-S04` em `1920x1080` e eventos pontuais do caminho corrigido `F4`). Os **seis recortes excepcionados originais** permaneceram compatíveis/inferiores ao histórico `B5.4` e ao braço `A` re-medido, com **zero quadros acima de `100 ms`** em toda a campanha (`72/72` processos). O encerramento formal de `B4-A01` e a deliberação sobre esses achados pertencem exclusivamente ao proprietário após auditoria independente.

---

## 1. Autorização expressa

Por decisão expressa do proprietário em `01/12/2026`:

- Foi homologado o aceite humano **HB5**, com `8/8` cenários e `78/78` verificações finais aprovadas.
- Foi preservada a homologação definitiva da correção **B5.4-R1** (`72ced254fa98c3d8e4a9250966182d5a5bbe91b4`) e mantido **HB5-A01** encerrado.
- Foi autorizada uma exceção de desempenho **estritamente delimitada aos seis recortes documentados da B5.4** (`D2-P01_H0` 720p e 1080p, `D2-P01_H1024` 720p e 1080p, `4_BUSHES_BATCH` 1080p e `6_TREES_KEEPING_STONE_FOOD_ACTIVE` 1080p).
- O encerramento formal de **B4-A01** foi condicionado à verificação focal final do executável `72ced254fa98c3d8e4a9250966182d5a5bbe91b4` contra a `B5.4` (`5db7e5f90dd630646c500de7a553098d9b0892ac`).
- Foram preservadas a meta normativa de `p95 <= 16,7 ms`, a proibição de quadros acima de `100 ms`, o adiamento de **OPT-4B** e o bloqueio de **R-03C**.
- Escopo estritamente limitado à verificação focal final e à documentação de seus resultados, sem alterações de código de produção, testes permanentes, configurações ou documentos normativos (`GDD v1.3`, `AGENTS.md`, `ROADMAP_MESTRE.md`).

## 2. Estado inicial

O preflight inicial completo foi registrado em [preflight.json](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_VERIFICACAO_FINAL/01_preflight/preflight.json>) e [historical_manifests_check.json](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_VERIFICACAO_FINAL/01_preflight/historical_manifests_check.json>):

- Repositório oficial: `https://github.com/Julian0s/Dawn-of-Kin`.
- Checkout principal protegido (`C:\Projetos\Dawn of Kin`): branch `develop` (`94c718024359dc7ff8360949313969b3ceaf9776`), preservando `project.godot` modificado localmente pelo proprietário (`SHA-256`: `AEEFDA2810DA5C4EDFA9BF5F2A47A5841F8597238C8DAB4C2E202FAF70307613`) e `assets/Bestiario/` (`SHA-256`: `054FE3BCA0CFA8D140F0594BB49A84CD622E6786FD2B94C873BCA82622016962`).
- Worktree ativo (`C:\Projetos\Dawn_of_Kin_wt_r_03b`): branch `feat/r-03b-founding-house-control-mode`, limpo, em `a2ac8cfe64ac9bd29950de610fd2a20aacc6739f` (igual a `origin/feat/r-03b-founding-house-control-mode`).
- Quantidade de worktrees ativos antes da campanha: `2` (checkout principal + worktree `R-03B`).
- Zero processos `Godot*` ativos antes do início.
- Manifestos históricos íntegros: `B5_4_CONSOLIDACAO\MANIFEST_SHA256.txt` (`230` entradas validadas) e `B5_4_R1_CANCELAMENTO\MANIFEST_SHA256.txt` (`184` entradas validadas).
- Plano de energia `Equilibrado` (`381b4222-f694-41f0-9685-ff5bb260df2e`). Uma verificação inicial antes da campanha detectou alimentação em bateria (`Offline`), motivo pelo qual a coleta foi adiada até a conexão confirmada em tomada CA (`PowerLineStatus = Online`).

## 3. Referências verificadas

| Referência | SHA verificado (local == origin) | Papel |
| --- | --- | --- |
| `B4-R2.5` executável | `9b30206b49547e1581b06037f673186d5235f043` | Referência histórica documentada |
| `B5.4` executável (**Braço A**) | `5db7e5f90dd630646c500de7a553098d9b0892ac` | Referência direta de comparação |
| `B5.4` documental | `7b23ab37c7b1428900954bdaf6edacd8ce6ac480` | Consolidação e campanha CA B5.4 |
| `B5.4-R1` executável (**Braço B**) | `72ced254fa98c3d8e4a9250966182d5a5bbe91b4` | Executável final avaliado |
| `B5.4-R1` publicada e homologada (base inicial) | `a2ac8cfe64ac9bd29950de610fd2a20aacc6739f` | Ancestral imediato deste relatório |
| `main` (protegida) | `25e0a20f1d6a2f10a9e059afe69759fbe263db4a` | Inalterada |
| `develop` (protegida) | `94c718024359dc7ff8360949313969b3ceaf9776` | Inalterada |
| `t1-complete` (protegida) | `3dcbba9386cbbee70025b47f4254ef097688a6e1` | Inalterada |
| `t2-complete` (protegida) | `049ba9c7714c9b90b5515ae6ac30a28830454773` | Inalterada |
| `t3-3-complete` (protegida) | `c7947c9630c102a9d77603cac0bae68678247c95` | Inalterada |

Ancestralidade linear confirmada: `9b30206b` -> `5db7e5f9` -> `7b23ab37` -> `72ced254` -> `a2ac8cfe`.

## 4. Histórico de desempenho

- Em `B4` / `B4-R2.5` (`9b30206b`, [R_03B_B4_R2_5_relatorio_consolidacao.md](R_03B_B4_R2_5_relatorio_consolidacao.md)), as otimizações `OPT-1` (coalescência de flush `3 -> 1`), `OPT-2` (cache de elegibilidade estrutural), `OPT-3` (indexação ativa independente de histórico `H`) e `OPT-4A` (busca única por fonte na HUD) reduziram o custo do `CommunityTaskDispatcher`, mantendo `B4-A01` aberto pela cauda acima de `16,7 ms` em `1080p` e `H=1024` (`D2-P01_H0` 720p `14,254 ms`, 1080p `35,267 ms`; `D2-P01_H1024` 720p `17,448 ms`, 1080p `22,854 ms`; `6_TREES_KEEPING_STONE_FOOD_ACTIVE` 1080p `17,443 ms`; `B4-S04` 1080p `16,925 ms`).
- Em `B5.4` (`5db7e5f9`, [R_03B_B5_4_desempenho_CA.md](R_03B_B5_4_desempenho_CA.md)), a campanha de `40` processos A/B + `6` rodadas específicas B5 aprovou `28/34` recortes comparativos, `18/18` recortes sustentados e `22/22` recortes específicos B5, com `0` quadros acima de `100 ms` e recuperação mediana em `1` quadro, restando exatamente **seis recortes** acima de `16,7 ms`.
- Em `B5.4-R1` (`72ced254`, [R_03B_B5_4_R1_HB5_A01_active_construction_cancellation_report.md](R_03B_B5_4_R1_HB5_A01_active_construction_cancellation_report.md)), a correção focal de `HB5-A01` limitou-se ao inspetor `BuildingInspectorPanel` (`src/ui/building_inspector_panel.gd`) e à suíte `tests/integration/test_t3_6_4_cancellation_ui.gd`, sem alterar o coordenador transacional nem os componentes de despacho comunitário.

## 5. Delimitação da exceção

A exceção autorizada pelo proprietário abrange **exclusivamente** os seis recortes abaixo (não altera a meta geral de `p95 <= 16,7 ms`, não autoriza `> 100 ms` e não inclui novos recortes):

| Recorte excepcionado | Resolução | `p95` `B4-R2.5` (ms) | `p95` `B5.4` histórica (ms) |
| --- | --- | ---: | ---: |
| `D2-P01_H0` | `1280x720` | `20,827` (A) / `14,254` (B R2.5) | `19,058` |
| `D2-P01_H0` | `1920x1080` | `20,398` (A) / `35,267` (B R2.5) | `29,422` |
| `D2-P01_H1024` | `1280x720` | `17,019` (A) / `17,448` (B R2.5) | `18,286` |
| `D2-P01_H1024` | `1920x1080` | `24,734` (A) / `22,854` (B R2.5) | `35,294` |
| `4_BUSHES_BATCH` | `1920x1080` | `24,355` (A) / `8,454` (B R2.5) | `19,600` |
| `6_TREES_KEEPING_STONE_FOOD_ACTIVE` | `1920x1080` | `24,680` (A) / `17,443` (B R2.5) | `19,687` |

*(Nota: na coluna de referência `B4-R2.5` do relatório `B5.4`, os valores listados na tabela comparativa representavam o braço `A` `9b30206b` medido na campanha `B5.4`; a coluna `B R2.5` acima preserva também os valores originais do relatório `R2.5`.)*

## 6. Consolidação do aceite humano

Os resultados humanos homologados pelo proprietário permanecem integralmente preservados (declarações humanas homologadas, não medições instrumentadas de frame time):

| Cenário | Executável utilizado | Resultado final |
| --- | --- | --- |
| `HB5-01` — Independência e preferência inicial | `B5.4` (`5db7e5f9`) | `8/8` |
| `HB5-02` — Continuidade da coleta | `B5.4` (`5db7e5f9`) | `8/8` |
| `HB5-03` — Reposicionamento pessoal | `B5.4` (`5db7e5f9`) | `8/8` |
| `HB5-04` — Retorno automático | `B5.4` (`5db7e5f9`) | `8/8` |
| `HB5-05` — Construção | `B5.4` (`5db7e5f9`) | `8/8` |
| `HB5-06` — Pausa da simulação | `B5.4` (`5db7e5f9`) | `8/8` |
| `HB5-07 R1` — Cancelamento e recuperação | `B5.4-R1` (`72ced254`) | `10/10` |
| `HB5-08` — Interface e interação em `720p` e `1080p` | `B5.4-R1` (`72ced254`) | `20/20` |
| **Total homologado** | **`B5.4` + `B5.4-R1`** | **`78/78` (`8/8` cenários)** |

O defeito histórico **HB5-A01** permanece documentado na sessão original de `HB5-07` (reprovação original com resolução posterior definitiva no reteste `HB5-07 R1`, onde cancelamento na 1.ª tentativa, Recuperações, preservação após desligar retorno, obediência à ordem pessoal, ausência de perda/duplicação, independência de `LeaderB` e ausência de sobreposição em `720p`/`1080p` foram confirmados). O proprietário relatou fluidez satisfatória em todos os cenários executados.

## 7. Disponibilidade das evidências humanas

Todos os arquivos originais foram preservados intactos e inventariados em [hb5_evidence_inventory.json](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_VERIFICACAO_FINAL/02_aceite_humano/hb5_evidence_inventory.json>):

| Pasta / Arquivo | Tamanho (B) | Data local | SHA-256 | Conteúdo observado / Versão / Erros |
| --- | ---: | --- | --- | --- |
| `HB5_SESSAO_PROPRIETARIO\HB5-01_720p_01.log` | `178` | `2026-11-30 21:06:52` | `016D3A26A2A80F4FE64CFE2F8004F6B1A3674E08E23D6DC44F48CF78A8F2795A` | Boot `Godot 4.7.2.stable.official.ed1daf0bf`, `OpenGL API 3.3.0 - Build 30.0.101.1339 - Compatibility`, `Intel(R) UHD Graphics 620`. `0` erros/avisos. Sem SHA de commit nem telemetria de encerramento. |
| `HB5_SESSAO_PROPRIETARIO\HB5-02_720p_01.log` | `178` | `2026-11-30 21:09:28` | `016D3A26A2A80F4FE64CFE2F8004F6B1A3674E08E23D6DC44F48CF78A8F2795A` | Idem `HB5-01`. `0` erros/avisos. |
| `HB5_SESSAO_PROPRIETARIO\HB5-03_720p_01.log` | `178` | `2026-11-30 21:16:54` | `016D3A26A2A80F4FE64CFE2F8004F6B1A3674E08E23D6DC44F48CF78A8F2795A` | Idem `HB5-01`. `0` erros/avisos. |
| `HB5_SESSAO_PROPRIETARIO\HB5-04_720p_01.log` | `178` | `2026-11-30 21:24:11` | `016D3A26A2A80F4FE64CFE2F8004F6B1A3674E08E23D6DC44F48CF78A8F2795A` | Idem `HB5-01`. `0` erros/avisos. |
| `HB5_SESSAO_PROPRIETARIO\HB5-05_720p_01.log` | `178` | `2026-11-30 21:31:08` | `016D3A26A2A80F4FE64CFE2F8004F6B1A3674E08E23D6DC44F48CF78A8F2795A` | Idem `HB5-01`. `0` erros/avisos. |
| `HB5_SESSAO_PROPRIETARIO\HB5-06_720p_01.log` | `367` | `2026-11-30 21:40:52` | `73A75B7CBD402DF70D00C1DF891657FC7EBF00F1595F800A6B5553A271C6B44F` | Boot `4.7.2` / `UHD 620` + `[R-03B HB-06] B4 test pause hotkey enabled (P key -> cooperative D2SimulationPauseController)` + `Simulation paused = true (P key)` + `Simulation paused = false (P key)`. `0` erros/avisos. |
| `HB5_SESSAO_PROPRIETARIO\HB5-07_720p_01.log` | `178` | `2026-11-30 21:42:05` | `016D3A26A2A80F4FE64CFE2F8004F6B1A3674E08E23D6DC44F48CF78A8F2795A` | Idem `HB5-01`. `0` erros/avisos. |
| `HB5_RETESTE_PROPRIETARIO\HB5-07_R1_1280x720_20261201_073524_991.log` | `178` | `2026-12-01 07:35:30` | `016D3A26A2A80F4FE64CFE2F8004F6B1A3674E08E23D6DC44F48CF78A8F2795A` | Boot `4.7.2` / `UHD 620`. `0` erros/avisos. Sem SHA de commit nem telemetria de encerramento. |

**Observação de auditoria:** os logs comprovam boot limpo em `Godot 4.7.2` / `GL Compatibility` / `Intel(R) UHD Graphics 620`, `0` erros/avisos e uso do atalho `P` em `HB5-06`; não registram SHA de commit, sequência de cliques ou encerramento. Não constam arquivos separados de log para `HB5-07 R1` em `1080p` nem para `HB5-08` nos diretórios inspecionados; conforme a autorização vigente, a ausência de telemetria detalhada nos logs não invalida o aceite humano expressamente homologado, nem há contradição material entre os logs e as declarações do proprietário.

## 8. Metodologia

A metodologia completa foi pré-registrada antes da coleta em [methodology.md](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_VERIFICACAO_FINAL/03_metodologia/methodology.md>) e [matrix_config.json](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_VERIFICACAO_FINAL/03_metodologia/matrix_config.json>):

- Reutilização exata dos instrumentos canônicos `d2_prioritario.gd`, `d2_seis.gd`, `sustentado.gd` e `b5_specific.gd` preservados da `B5.4`, com adesão individual explícita de `LeaderA` e `LeaderB` antes das medições pareadas (`A` e `B` idênticos em política de retorno).
- Snapshots isolados via `git archive` + `tar` + `--headless --import --quit` e perfis `APPDATA`/`LOCALAPPDATA` separados por braço; ordem A/B e B/A alternada por par e resolução; `VSync = 0`, `Engine.max_fps = 0`, `Engine.time_scale = 1.0` nas janelas medidas.
- **Ampliação justificada de `six` (1 -> 2 pares por resolução):** os dois recortes literais excepcionados (`4_BUSHES_BATCH` e `6_TREES_KEEPING_STONE_FOOD_ACTIVE` em `1920x1080`) haviam sido medidos com apenas `1` par na `B5.4`; ampliar para `2` pares (`20` eventos/braço/resolução) evita conclusão baseada em única execução mantendo os nomes canônicos intactos.
- **Repetições proporcionais de confirmação (+2 pares, total 4 pares):** após os 2 pares iniciais, dois recortes fora da exceção (`6_TREES_IN_HETEROGENEOUS_14SEL @ 1280x720` e `B4-S04 @ 1920x1080`) superaram `16,7 ms` em `B`. Sem descartar os pares `1–2` originais, executaram-se os pares `3–4` alternados em `confirmation_index.jsonl`, reportando ambas as leituras (`2` pares iniciais e `4` pares combinados).
- **Definição prévia do Grupo F4 (`f4_cancellation_bench.gd`):** executada na `MainScene` real com eventos GUI (`InputEventMouseMotion` + `InputEventMouseButton`), `Engine.time_scale = 1.0`, aquecimento de `3,0 s` após preparo inicial de estoque, em `3` rodadas normativas `B` + `2` rodadas comparativas `A` por resolução (`10` processos limpos), além de série diagnóstica separada (`2` processos em cópia temporária instrumentada fora do envelope normativo) para medir `prepare_count`, `prepare_additional_usec`, `reserved_piles_usec`, `execute_usec` e `panel_refresh_count`.
- Percentis calculados pelo rank superior (`pct_nr`: `sorted[max(0, ceil(n * q) - 1)]`), idêntico ao harness `B4-R2.5`/`B5.4`; deltas pareados por `p95(B) - p95(A)` por par.

## 9. Ambiente

- Motor: `Godot_v4.7.2-stable_win64.exe` (`4.7.2.stable.official.ed1daf0bf`).
- Renderer / Física: `gl_compatibility`, `Jolt` (séries pareadas), `Intel(R) UHD Graphics 620` (driver `30.0.101.1339`), CPU `Intel(R) Core(TM) i7-8650U @ 1.90GHz` (`1910 MHz` medianos em todas as 72 rodadas aceitas), `16 GiB` RAM.
- Plano de energia: `Equilibrado` (`381b4222-f694-41f0-9685-ff5bb260df2e`).
- Snapshots `Before` (`09:21:02`), `Between` (`09:40:14`) e `After` (`10:20:14`): todos em `power = Online`, `godot_count = 0`, bateria carregando (`58% -> 72% -> 92%`), memória livre `4,18 -> 4,07 -> 3,94 GB`.
- Temperatura WMI: indisponível no hardware (`TemperatureWmiTenthsKelvin` vazio em `Before`, `Between` e `After`), portanto **não há declaração de equivalência térmica**.
- **Trilha CA a 1 Hz:**
  - `04_benchmark_pareado/power_trace.jsonl`: `843/843` amostras `ac=1` (`0` quedas).
  - `04_benchmark_pareado/power_trace_confirmation.jsonl`: `242/242` amostras `ac=1` (`0` quedas).
  - `05_controles_sustentados/power_trace.jsonl`: `386/386` amostras `ac=1` (`0` quedas).
  - `06_cancelamento_r1/power_trace.jsonl`: `418/425` amostras `ac=1`; durante a 7.ª rodada F4 (`f4_norm_1920x1080_r2_B`), duas tentativas consecutivas registraram microquedas transitórias de `4 s` (`09:55:37–40`) e `3 s` (`09:56:34–36`), sendo automaticamente abortadas/descartadas pelo critério `ac_continuous == False` e movidas para `attempts/`. Após estabilização confirmada pelo proprietário (`ac=1` em `90%`), todas as rodadas restantes concluíram com `ac_continuous == True` (`72/72` processos aceitos 100% em CA).

## 10. Executáveis comparados

- **Braço A (`5db7e5f90dd630646c500de7a553098d9b0892ac`, B5.4):** referência direta antes da correção `HB5-A01`.
- **Braço B (`72ced254fa98c3d8e4a9250966182d5a5bbe91b4`, B5.4-R1):** executável final com correção do inspetor (`src/ui/building_inspector_panel.gd`: `+56/-8` linhas) e suíte `tests/integration/test_t3_6_4_cancellation_ui.gd` (`+146` linhas), além de `3` relatórios de documentação da entrega `B5.4`. Nenhum outro arquivo de produção difere entre `A` e `B`.

## 11. Matriz focal

| Grupo | Série / Script | Escopo | Processos aceitos |
| --- | --- | --- | ---: |
| **F1** (6 recortes excepcionados) | `critical` (`H=0`, `5` pares × `2` res × `2` braços), `history` (`H=1024`, `2` pares × `2` res × `2` braços), `six` (`2` pares × `2` res × `2` braços) | `D2-P01_H0` (720p/1080p), `D2-P01_H1024` (720p/1080p), `4_BUSHES_BATCH` (1080p), `6_TREES_KEEPING_STONE_FOOD_ACTIVE` (1080p) | `36` *(compartilhado com F2)* |
| **F2** (controles previamente aprovados) | `six` (`2` pares iniciais + `+2` pares confirmação em `1280x720`) | `1_TREE_SINGLE`, `6_TREES_LARGEST_BATCH`, `4_ROCKS_BATCH`, `4_BUSHES_BATCH` (720p), `6_TREES_IN_HETEROGENEOUS_14SEL`, `6_TREES_KEEPING_STONE_FOOD_ACTIVE` (720p) | `+4` confirmação (`six @ 720p`) |
| **F3** (comportamento sustentado) | `sustained` (`2` pares × `2` res × `2` braços + `+2` pares confirmação em `1920x1080`) + `b5_specific` (`2` pares × `2` res × `2` braços) | `B4-S01` a `B4-S09` + `11` cenários específicos de card, seleção rápida e espera D-05 | `8` + `4` confirmação + `8` específicos = `20` |
| **F4** (caminho corrigido B5.4-R1) | `f4_cancellation_bench.gd` normativo (`3 B + 2 A` × `2` res) + série diagnóstica instrumentada (`1 B` × `2` res) | `F4_PREVIEW_OPEN`, `F4_PREVIEW_READ_INDEPENDENT`, `F4_CONFIRM_VALID_FRESH`, `F4_RECOVERY_FOUNDER_SELECT`, `F4_RECOVERY_OPEN`, `F4_REFUSAL_MATERIAL_CHANGE`, `F4_CLICK_DURING_REFRESH` | `10` normativos + `2` diagnósticos = `12` |
| **Total geral** | — | — | **`72` processos em CA** |

## 12. Resultados individuais

### 12.1 `p95` por rodada nos recortes pareados (ms) e deltas pareados (`B - A`, ms)

- `D2-P01_H0` (`1280x720`, 5 pares): A `[14,640; 14,007; 14,597; 15,150; 14,629]`; B `[14,496; 14,088; 15,014; 14,069; 14,638]`; Δ `[-0,144; 0,081; 0,417; -1,081; 0,009]`.
- `D2-P01_H0` (`1920x1080`, 5 pares): A `[17,812; 16,009; 42,916; 41,264; 26,852]`; B `[42,433; 17,712; 20,455; 17,044; 18,735]`; Δ `[24,621; 1,703; -22,461; -24,220; -8,117]`.
- `D2-P01_H1024` (`1280x720`, 2 pares): A `[20,969; 14,410]`; B `[13,492; 14,202]`; Δ `[-7,477; -0,208]`.
- `D2-P01_H1024` (`1920x1080`, 2 pares): A `[19,446; 19,569]`; B `[22,312; 18,272]`; Δ `[2,866; -1,297]`.
- `1_TREE_SINGLE` (`720p` 4 pares / `1080p` 2 pares): `720p` A `[5,395; 5,748; 6,038; 6,345]`, B `[6,668; 7,142; 5,743; 6,838]`; `1080p` A `[7,829; 7,443]`, B `[7,523; 9,135]`.
- `6_TREES_LARGEST_BATCH` (`720p` 4 pares / `1080p` 2 pares): `720p` A `[8,910; 9,120; 11,160; 9,923]`, B `[9,012; 9,606; 11,450; 10,960]`; `1080p` A `[11,548; 13,994]`, B `[11,827; 17,091]`.
- `4_ROCKS_BATCH` (`720p` 4 pares / `1080p` 2 pares): `720p` A `[9,233; 9,790; 9,767; 10,515]`, B `[8,927; 9,396; 9,429; 10,382]`; `1080p` A `[18,216; 10,559]`, B `[14,575; 10,395]`.
- `4_BUSHES_BATCH` (`720p` 4 pares / `1080p` 2 pares): `720p` A `[9,422; 10,182; 10,209; 9,820]`, B `[9,760; 12,964; 10,987; 9,684]`; `1080p` A `[6,768; 7,306]`, B `[7,261; 14,147]`.
- `6_TREES_IN_HETEROGENEOUS_14SEL` (`720p` 4 pares / `1080p` 2 pares): `720p` A `[11,181; 10,498; 10,865; 10,234]`, B `[23,414; 10,334; 11,449; 10,304]`; `1080p` A `[7,761; 8,396]`, B `[8,966; 9,618]`.
- `6_TREES_KEEPING_STONE_FOOD_ACTIVE` (`720p` 4 pares / `1080p` 2 pares): `720p` A `[15,850; 14,388; 15,586; 14,915]`, B `[14,861; 14,636; 14,343; 14,786]`; `1080p` A `[17,414; 17,605]`, B `[17,274; 16,904]`.
- `B4-S04` (`720p` 2 pares / `1080p` 4 pares): `720p` A `[8,060; 7,676]`, B `[7,766; 8,112]`; `1080p` A `[13,083; 15,526; 9,568; 16,641]`, B `[18,252; 17,115; 17,455; 17,312]`.
- Demais sustentados `B4-S01`–`S09` em `720p` (2 pares): todos os valores de `p95` por rodada em B ficaram entre `4,090` (`B4-S01`) e `10,963 ms` (`B4-S07`).
- Demais sustentados `B4-S01`–`S09` em `1080p` (4 pares exceto `S04`): todos os valores de `p95` por rodada em B ficaram entre `9,313` (`B4-S01`) e `16,525 ms` (`B4-S07` p3).

### 12.2 Série F3 específica (`b5_specific.gd`, `p95` por rodada em ms)

- Em `1280x720`: todas as 22 rodadas de B (`2` por cenário) variaram de `4,407` (`OFF_IDLE_WITHOUT_CARD`) a `7,615 ms` (`REACTIVATION_DISPATCH_AFTER_AUTHORIZATION`).
- Em `1920x1080`: todas as 22 rodadas de B variaram de `8,584` (`OFF_NEW_AUTHORIZATION_NO_CONTEXT`) a `11,954 ms` (`ON_IDLE_OPT_IN_AND_CARD_WORK`).

### 12.3 Série F4 normativa (`frame_ms` individual por rodada de clique em ms)

- **`B` em `1280x720` (`3` rodadas):**
  - `F4_PREVIEW_OPEN`: `[9,343; 10,084; 10,368]`
  - `F4_CONFIRM_VALID_FRESH`: `[15,018; 21,347; 20,637]`
  - `F4_RECOVERY_FOUNDER_SELECT`: `[5,727; 6,457; 7,381]`
  - `F4_RECOVERY_OPEN`: `[5,951; 3,994; 4,551]`
  - `F4_REFUSAL_MATERIAL_CHANGE`: `[5,858; 5,777; 5,824]`
  - `F4_CLICK_DURING_REFRESH`: `[9,288; 7,892; 10,194]`
  - `F4_PREVIEW_READ_INDEPENDENT` (`p95` por janela): `[5,924; 5,476; 4,542]`
- **`B` em `1920x1080` (`3` rodadas):**
  - `F4_PREVIEW_OPEN`: `[18,572; 21,997; 17,844]`
  - `F4_CONFIRM_VALID_FRESH`: `[24,731; 37,100; 20,991]`
  - `F4_RECOVERY_FOUNDER_SELECT`: `[7,471; 17,620; 7,881]`
  - `F4_RECOVERY_OPEN`: `[5,925; 11,704; 7,497]`
  - `F4_REFUSAL_MATERIAL_CHANGE`: `[8,190; 8,473; 7,112]`
  - `F4_CLICK_DURING_REFRESH`: `[10,225; 21,492; 9,845]`
  - `F4_PREVIEW_READ_INDEPENDENT` (`p95` por janela): `[7,617; 13,301; 8,886]`
- **`A` comparativo (`1280x720` / `1920x1080`, `2` rodadas por resolução):**
  - `720p`: `F4_PREVIEW_OPEN` `[14,154; 10,040]`, `F4_CONFIRM_VALID_FRESH` (recusa `stale_plan`) `[5,954; 7,621]`, `F4_CLICK_DURING_REFRESH` (clique descartado) `[2,607; 3,870]`, `F4_PREVIEW_READ_INDEPENDENT` `[4,792; 4,986]`.
  - `1080p`: `F4_PREVIEW_OPEN` `[16,222; 14,796]`, `F4_CONFIRM_VALID_FRESH` (recusa `stale_plan`) `[7,740; 11,637]`, `F4_CLICK_DURING_REFRESH` (clique descartado) `[9,289; 5,178]`, `F4_PREVIEW_READ_INDEPENDENT` `[7,626; 11,979]`.

## 13. Resultados agregados

### 13.1 Série pareada principal (44 processos iniciais — Grupos F1, F2 e F3 sustentado)

| Recorte | Resolução | Pares | A p50/p95/p99/máx. (ms) | B p50/p95/p99/máx. (ms) | Δ mediano [faixa] (ms) | >16,7 A/B | >100 A/B | Exceção |
| --- | --- | ---: | --- | --- | --- | ---: | ---: | --- |
| `D2-P01_H0` | `1280x720` | 5 | 13,199 / 14,629 / 15,150 / 15,150 | 13,092 / 14,496 / 15,014 / 15,014 | 0,009 [-1,081 a 0,417] | 0 (0,0%) / 0 (0,0%) | 0 / 0 | Sim |
| `D2-P01_H0` | `1920x1080` | 5 | 15,750 / 26,852 / 42,916 / 42,916 | 15,685 / 19,057 / 42,433 / 42,433 | -8,117 [-24,220 a 24,621] | 14 (28,0%) / 16 (32,0%) | 0 / 0 | Sim |
| `D2-P01_H1024` | `1280x720` | 2 | 13,396 / 14,410 / 20,969 / 20,969 | 12,489 / 14,130 / 14,202 / 14,202 | -3,843 [-7,477 a -0,208] | 1 (5,0%) / 0 (0,0%) | 0 / 0 | Sim |
| `D2-P01_H1024` | `1920x1080` | 2 | 15,823 / 19,446 / 19,569 / 19,569 | 15,097 / 18,272 / 22,312 / 22,312 | 0,785 [-1,297 a 2,866] | 6 (30,0%) / 3 (15,0%) | 0 / 0 | Sim |
| `1_TREE_SINGLE` | `1280x720` | 2 | 4,994 / 5,644 / 5,748 / 5,748 | 5,063 / 6,886 / 7,142 / 7,142 | 1,333 [1,273 a 1,394] | 0 / 0 | 0 / 0 | Não |
| `6_TREES_LARGEST_BATCH` | `1280x720` | 2 | 8,646 / 8,922 / 9,120 / 9,120 | 8,296 / 9,028 / 9,606 / 9,606 | 0,294 [0,102 a 0,486] | 0 / 0 | 0 / 0 | Não |
| `4_ROCKS_BATCH` | `1280x720` | 2 | 8,290 / 9,233 / 9,790 / 9,790 | 7,840 / 8,927 / 9,396 / 9,396 | -0,350 [-0,394 a -0,306] | 0 / 0 | 0 / 0 | Não |
| `4_BUSHES_BATCH` | `1280x720` | 2 | 7,798 / 9,422 / 10,182 / 10,182 | 8,750 / 10,513 / 12,964 / 12,964 | 1,560 [0,338 a 2,782] | 0 / 0 | 0 / 0 | Não |
| `6_TREES_IN_HETEROGENEOUS_14SEL` | `1280x720` | 2 | 8,835 / 10,498 / 11,181 / 11,181 | 9,532 / 18,894 / 23,414 / 23,414 | 6,035 [-0,164 a 12,233] | 0 / 2 (10,0%) | 0 / 0 | Não |
| `6_TREES_KEEPING_STONE_FOOD_ACTIVE` | `1280x720` | 2 | 13,506 / 14,416 / 15,850 / 15,850 | 13,903 / 14,636 / 14,861 / 14,861 | -0,370 [-0,989 a 0,248] | 0 / 0 | 0 / 0 | Não |
| `1_TREE_SINGLE` | `1920x1080` | 2 | 6,308 / 7,783 / 7,829 / 7,829 | 6,274 / 7,523 / 9,135 / 9,135 | 0,693 [-0,306 a 1,692] | 0 / 0 | 0 / 0 | Não |
| `6_TREES_LARGEST_BATCH` | `1920x1080` | 2 | 10,017 / 11,548 / 13,994 / 13,994 | 10,507 / 13,654 / 17,091 / 17,091 | 1,688 [0,279 a 3,097] | 0 / 1 (5,0%) | 0 / 0 | Não |
| `4_ROCKS_BATCH` | `1920x1080` | 2 | 9,487 / 11,411 / 18,216 / 18,216 | 9,044 / 11,020 / 14,575 / 14,575 | -1,903 [-3,641 a -0,164] | 1 (5,0%) / 0 | 0 / 0 | Não |
| `4_BUSHES_BATCH` | `1920x1080` | 2 | 6,073 / 6,972 / 7,306 / 7,306 | 6,597 / 13,058 / 14,147 / 14,147 | 3,667 [0,493 a 6,841] | 0 / 0 | 0 / 0 | Sim |
| `6_TREES_IN_HETEROGENEOUS_14SEL` | `1920x1080` | 2 | 7,206 / 8,361 / 8,396 / 8,396 | 7,271 / 8,966 / 9,618 / 9,618 | 1,214 [1,205 a 1,222] | 0 / 0 | 0 / 0 | Não |
| `6_TREES_KEEPING_STONE_FOOD_ACTIVE` | `1920x1080` | 2 | 15,523 / 17,414 / 17,605 / 17,605 | 15,433 / 16,904 / 17,274 / 17,274 | -0,420 [-0,701 a -0,140] | 2 (10,0%) / 2 (10,0%) | 0 / 0 | Sim |
| `B4-S01` | `1280x720` | 2 | 3,342 / 4,595 / 5,271 / 6,698 | 3,184 / 4,914 / 6,783 / 8,350 | 0,454 [-0,381 a 1,289] | 0 / 0 | 0 / 0 | Não |
| `B4-S02` | `1280x720` | 2 | 3,559 / 5,107 / 5,932 / 7,240 | 3,533 / 5,141 / 5,861 / 7,875 | -0,026 [-0,078 a 0,027] | 0 / 0 | 0 / 0 | Não |
| `B4-S03` | `1280x720` | 2 | 3,614 / 5,200 / 6,089 / 7,165 | 3,750 / 5,318 / 6,229 / 9,040 | 0,138 [-0,161 a 0,437] | 0 / 0 | 0 / 0 | Não |
| `B4-S04` | `1280x720` | 2 | 3,600 / 7,819 / 15,804 / 26,078 | 3,644 / 8,055 / 16,084 / 19,876 | 0,071 [-0,294 a 0,436] | 9 (0,49%) / 10 (0,55%) | 0 / 0 | Não |
| `B4-S05` | `1280x720` | 2 | 3,613 / 5,046 / 6,181 / 19,119 | 3,961 / 8,596 / 11,313 / 45,396 | 2,571 [-0,025 a 5,168] | 2 (0,10%) / 2 (0,11%) | 0 / 0 | Não |
| `B4-S06` | `1280x720` | 2 | 3,567 / 5,156 / 6,336 / 10,057 | 4,168 / 8,172 / 9,806 / 19,509 | 1,800 [-0,273 a 3,873] | 0 / 1 (0,07%) | 0 / 0 | Não |
| `B4-S07` | `1280x720` | 2 | 3,685 / 5,539 / 12,583 / 16,165 | 4,433 / 9,678 / 14,725 / 34,490 | 2,889 [0,227 a 5,551] | 0 / 12 (0,90%) | 0 / 0 | Não |
| `B4-S08` | `1280x720` | 2 | 3,640 / 5,091 / 6,223 / 19,538 | 3,688 / 6,157 / 9,861 / 21,057 | 1,054 [-0,002 a 2,109] | 2 (0,11%) / 4 (0,23%) | 0 / 0 | Não |
| `B4-S09` | `1280x720` | 2 | 3,554 / 5,287 / 8,816 / 11,120 | 3,531 / 4,802 / 6,030 / 7,661 | -0,655 [-1,571 a 0,260] | 0 / 0 | 0 / 0 | Não |
| `B4-S01` | `1920x1080` | 2 | 7,684 / 9,940 / 10,698 / 11,588 | 7,750 / 10,073 / 11,119 / 12,806 | 0,136 [-0,343 a 0,616] | 0 / 0 | 0 / 0 | Não |
| `B4-S02` | `1920x1080` | 2 | 7,704 / 10,985 / 12,928 / 15,772 | 7,439 / 11,054 / 13,646 / 16,827 | -0,230 [-0,966 a 0,506] | 0 / 1 (0,10%) | 0 / 0 | Não |
| `B4-S03` | `1920x1080` | 2 | 8,003 / 12,967 / 16,061 / 19,016 | 7,493 / 11,125 / 14,157 / 19,478 | -1,471 [-3,736 a 0,794] | 7 (0,73%) / 1 (0,10%) | 0 / 0 | Não |
| `B4-S04` | `1920x1080` | 2 | 6,860 / 14,451 / 26,114 / 52,085 | 7,500 / 17,367 / 34,195 / 79,797 | 3,379 [1,589 a 5,169] | 46 (4,63%) / 50 (5,49%) | 0 / 0 | Não |
| `B4-S05` | `1920x1080` | 2 | 7,229 / 10,619 / 12,958 / 19,237 | 7,342 / 10,262 / 12,696 / 21,273 | -0,334 [-1,323 a 0,655] | 2 (0,19%) / 3 (0,28%) | 0 / 0 | Não |
| `B4-S06` | `1920x1080` | 2 | 7,355 / 10,409 / 12,357 / 28,575 | 7,321 / 10,356 / 11,885 / 17,792 | 0,001 [-0,203 a 0,206] | 2 (0,22%) / 2 (0,22%) | 0 / 0 | Não |
| `B4-S07` | `1920x1080` | 2 | 7,135 / 12,008 / 19,701 / 51,562 | 7,112 / 10,860 / 21,773 / 29,695 | -1,017 [-1,656 a -0,378] | 20 (2,19%) / 24 (2,62%) | 0 / 0 | Não |
| `B4-S08` | `1920x1080` | 2 | 7,397 / 9,704 / 11,240 / 29,783 | 7,813 / 10,849 / 13,045 / 42,788 | 1,260 [0,613 a 1,908] | 4 (0,43%) / 4 (0,46%) | 0 / 0 | Não |
| `B4-S09` | `1920x1080` | 2 | 7,712 / 10,431 / 11,940 / 17,608 | 7,509 / 9,727 / 11,388 / 15,583 | -0,530 [-0,589 a -0,471] | 1 (0,11%) / 0 | 0 / 0 | Não |

### 13.2 Agregado expandido de 4 pares (pares 1–4 combinados para `six @ 1280x720` e `sustained @ 1920x1080`)

| Recorte | Resolução | Pares | A p50/p95/p99/máx. (ms) | B p50/p95/p99/máx. (ms) | Δ mediano [faixa] (ms) | >16,7 A/B | >100 A/B |
| --- | --- | ---: | --- | --- | --- | ---: | ---: |
| `1_TREE_SINGLE` | `1280x720` | 4 | 5,017 / 6,038 / 6,345 / 6,345 | 4,950 / 6,838 / 7,142 / 7,142 | 0,883 [-0,295 a 1,394] | 0 / 0 | 0 / 0 |
| `6_TREES_LARGEST_BATCH` | `1280x720` | 4 | 8,646 / 9,923 / 11,160 / 11,160 | 8,624 / 10,960 / 11,450 / 11,450 | 0,388 [0,102 a 1,037] | 0 / 0 | 0 / 0 |
| `4_ROCKS_BATCH` | `1280x720` | 4 | 8,290 / 9,767 / 10,515 / 10,515 | 8,091 / 9,429 / 10,382 / 10,382 | -0,322 [-0,394 a -0,133] | 0 / 0 | 0 / 0 |
| `4_BUSHES_BATCH` | `1280x720` | 4 | 8,092 / 9,820 / 10,209 / 10,209 | 8,538 / 10,513 / 12,964 / 12,964 | 0,558 [-0,136 a 2,782] | 0 / 0 | 0 / 0 |
| `6_TREES_IN_HETEROGENEOUS_14SEL` | `1280x720` | 4 | 8,970 / 10,498 / 11,181 / 11,181 | 8,800 / 11,849 / 23,414 / 23,414 | 0,327 [-0,164 a 12,233] | 0 / 2 (5,0%) | 0 / 0 |
| `6_TREES_KEEPING_STONE_FOOD_ACTIVE` | `1280x720` | 4 | 13,537 / 15,586 / 15,850 / 15,850 | 13,589 / 14,636 / 14,861 / 14,861 | -0,747 [-1,387 a 0,248] | 0 / 0 | 0 / 0 |
| `B4-S01` | `1920x1080` | 4 | 7,173 / 10,887 / 13,203 / 20,630 | 7,699 / 10,337 / 11,661 / 12,806 | 0,136 [-2,315 a 2,016] | 2 (0,09%) / 0 | 0 / 0 |
| `B4-S02` | `1920x1080` | 4 | 7,090 / 10,660 / 12,667 / 15,969 | 7,573 / 11,476 / 13,428 / 17,544 | 1,055 [-0,966 a 3,307] | 0 / 3 (0,15%) | 0 / 0 |
| `B4-S03` | `1920x1080` | 4 | 7,151 / 12,460 / 15,566 / 19,661 | 7,816 / 12,439 / 15,356 / 22,375 | 0,388 [-3,736 a 5,714] | 10 (0,48%) / 8 (0,40%) | 0 / 0 |
| `B4-S04` | `1920x1080` | 4 | 6,535 / 14,808 / 25,953 / 58,770 | 7,905 / 17,367 / 37,121 / 79,797 | 3,379 [0,671 a 7,887] | 92 (4,42%) / 98 (5,59%) | 0 / 0 |
| `B4-S05` | `1920x1080` | 4 | 6,930 / 10,966 / 14,626 / 21,847 | 8,200 / 12,982 / 16,963 / 48,827 | 1,190 [-1,323 a 3,883] | 5 (0,23%) / 20 (1,05%) | 0 / 0 |
| `B4-S06` | `1920x1080` | 4 | 7,108 / 10,986 / 14,208 / 30,154 | 7,807 / 11,730 / 14,190 / 21,004 | 0,001 [-0,520 a 3,939] | 3 (0,16%) / 9 (0,52%) | 0 / 0 |
| `B4-S07` | `1920x1080` | 4 | 6,891 / 13,029 / 19,672 / 51,562 | 7,434 / 12,918 / 24,092 / 39,503 | -1,017 [-3,889 a 4,134] | 37 (2,01%) / 52 (3,01%) | 0 / 0 |
| `B4-S08` | `1920x1080` | 4 | 6,987 / 10,460 / 15,933 / 29,783 | 7,816 / 11,631 / 17,588 / 49,664 | 1,260 [-5,156 a 6,835] | 13 (0,68%) / 18 (1,05%) | 0 / 0 |
| `B4-S09` | `1920x1080` | 4 | 7,660 / 11,374 / 14,957 / 23,218 | 7,665 / 11,301 / 14,673 / 39,380 | -0,530 [-5,248 a 4,699] | 7 (0,39%) / 5 (0,28%) | 0 / 0 |

### 13.3 Série F3 específica (`b5_specific.gd`, 2 pares A/B por resolução)

| Cenário | Resolução | A p50/p95/p99/máx. (ms) | B p50/p95/p99/máx. (ms) | Δ mediano [faixa] (ms) | >16,7 A/B | >100 A/B |
| --- | --- | --- | --- | --- | ---: | ---: |
| `OFF_IDLE_INITIAL` | `1280x720` | 3,391 / 5,145 / 7,621 / 16,840 | 3,576 / 4,815 / 5,698 / 6,346 | -0,420 [-0,833 a -0,008] | 1 / 0 | 0 / 0 |
| `OFF_IDLE_WITHOUT_CARD` | `1280x720` | 3,278 / 4,465 / 5,136 / 7,140 | 3,378 / 4,483 / 5,102 / 9,192 | 0,012 [-0,150 a 0,174] | 0 / 0 | 0 / 0 |
| `ON_IDLE_OPT_IN_AND_CARD_WORK` | `1280x720` | 3,623 / 5,159 / 5,995 / 9,968 | 3,614 / 5,093 / 6,448 / 9,671 | -0,002 [-0,155 a 0,152] | 0 / 0 | 0 / 0 |
| `OFF_CONTINUOUS_GATHER_VISIBLE_CARD` | `1280x720` | 3,533 / 4,886 / 5,519 / 7,457 | 3,735 / 5,441 / 6,585 / 11,485 | 0,374 [-0,204 a 0,952] | 0 / 0 | 0 / 0 |
| `OFF_AFTER_NATURAL_DEPLETION` | `1280x720` | 3,496 / 4,685 / 5,421 / 5,926 | 3,551 / 4,984 / 5,707 / 8,129 | 0,274 [0,104 a 0,443] | 0 / 0 | 0 / 0 |
| `OFF_AFTER_REPOSITION` | `1280x720` | 3,513 / 4,654 / 5,385 / 7,197 | 3,462 / 5,421 / 7,693 / 11,458 | 0,812 [-0,040 a 1,665] | 0 / 0 | 0 / 0 |
| `OFF_NEW_AUTHORIZATION_NO_CONTEXT` | `1280x720` | 3,561 / 5,007 / 5,755 / 7,143 | 3,591 / 4,984 / 6,176 / 9,597 | 0,084 [-0,082 a 0,251] | 0 / 0 | 0 / 0 |
| `RAPID_SELECTION_AND_INDIVIDUAL_GUI` | `1280x720` | 3,454 / 5,502 / 6,609 / 41,907 | 3,561 / 5,659 / 7,010 / 11,801 | 0,091 [0,090 a 0,092] | 1 / 0 | 0 / 0 |
| `ON_WAIT_WITH_VISIBLE_CARD` | `1280x720` | 3,436 / 5,645 / 10,660 / 12,797 | 3,450 / 5,375 / 9,238 / 13,537 | -1,501 [-3,079 a 0,077] | 0 / 0 | 0 / 0 |
| `GUI_TOGGLE_DURING_NORMATIVE_WAIT` | `1280x720` | 3,637 / 5,867 / 8,991 / 16,150 | 3,452 / 4,815 / 5,595 / 6,215 | -1,131 [-2,169 a -0,093] | 0 / 0 | 0 / 0 |
| `REACTIVATION_DISPATCH_AFTER_AUTHORIZATION` | `1280x720` | 3,460 / 4,898 / 6,029 / 19,751 | 3,525 / 5,345 / 9,777 / 14,608 | 1,403 [-0,018 a 2,824] | 1 / 0 | 0 / 0 |
| `OFF_IDLE_INITIAL` | `1920x1080` | 7,695 / 10,301 / 12,717 / 13,652 | 7,739 / 10,559 / 12,456 / 14,479 | 0,267 [-0,108 a 0,642] | 0 / 0 | 0 / 0 |
| `OFF_IDLE_WITHOUT_CARD` | `1920x1080` | 7,677 / 10,532 / 11,932 / 15,561 | 7,531 / 9,568 / 10,808 / 12,341 | -1,019 [-1,418 a -0,621] | 0 / 0 | 0 / 0 |
| `ON_IDLE_OPT_IN_AND_CARD_WORK` | `1920x1080` | 7,429 / 9,688 / 12,078 / 13,419 | 7,924 / 11,941 / 14,204 / 21,334 | 2,179 [1,539 a 2,819] | 0 / 3 | 0 / 0 |
| `OFF_CONTINUOUS_GATHER_VISIBLE_CARD` | `1920x1080` | 8,127 / 11,537 / 13,495 / 16,385 | 7,409 / 9,095 / 9,756 / 10,423 | -2,431 [-2,755 a -2,108] | 0 / 0 | 0 / 0 |
| `OFF_AFTER_NATURAL_DEPLETION` | `1920x1080` | 7,789 / 10,808 / 12,347 / 14,002 | 7,334 / 9,412 / 10,899 / 11,851 | -1,319 [-2,179 a -0,459] | 0 / 0 | 0 / 0 |
| `OFF_AFTER_REPOSITION` | `1920x1080` | 7,515 / 10,039 / 11,346 / 12,491 | 7,807 / 10,806 / 12,523 / 13,888 | 0,668 [0,200 a 1,136] | 0 / 0 | 0 / 0 |
| `OFF_NEW_AUTHORIZATION_NO_CONTEXT` | `1920x1080` | 7,815 / 10,170 / 11,004 / 12,552 | 7,447 / 8,673 / 9,197 / 9,772 | -1,468 [-1,586 a -1,350] | 0 / 0 | 0 / 0 |
| `RAPID_SELECTION_AND_INDIVIDUAL_GUI` | `1920x1080` | 7,984 / 12,313 / 16,298 / 26,029 | 7,494 / 11,113 / 13,856 / 17,128 | -1,180 [-2,277 a -0,083] | 9 / 1 | 0 / 0 |
| `ON_WAIT_WITH_VISIBLE_CARD` | `1920x1080` | 7,688 / 10,592 / 12,528 / 18,505 | 7,598 / 11,111 / 13,315 / 15,947 | 0,141 [0,004 a 0,278] | 1 / 0 | 0 / 0 |
| `GUI_TOGGLE_DURING_NORMATIVE_WAIT` | `1920x1080` | 7,753 / 11,521 / 13,549 / 16,473 | 7,731 / 10,292 / 12,409 / 14,690 | -1,239 [-1,464 a -1,014] | 0 / 0 | 0 / 0 |
| `REACTIVATION_DISPATCH_AFTER_AUTHORIZATION` | `1920x1080` | 7,638 / 9,656 / 12,209 / 16,479 | 7,698 / 10,482 / 12,387 / 14,404 | 0,591 [-0,525 a 1,706] | 0 / 0 | 0 / 0 |

### 13.4 Série F4 normativa e série diagnóstica instrumentada

| Braço / Resolução | Evento / Janela | n | p50 / p95 / p99 / máx. (ms) | >16,7 | >100 | 1º post p95 (ms) | Todos post p95 (ms) | Rec. (q) |
| --- | --- | ---: | --- | ---: | ---: | ---: | ---: | --- |
| `B` `1280x720` | `F4_PREVIEW_OPEN` | 3 | 10,084 / 10,368 / 10,368 / 10,368 | 0 | 0 | 5,501 | 4,883 | 1/1/1 |
| `B` `1280x720` | `F4_CONFIRM_VALID_FRESH` | 3 | 20,637 / 21,347 / 21,347 / 21,347 | 2 | 0 | 4,249 | 4,979 | 1/1/1 |
| `B` `1280x720` | `F4_RECOVERY_FOUNDER_SELECT` | 3 | 6,457 / 7,381 / 7,381 / 7,381 | 0 | 0 | 5,147 | 4,246 | 1/1/1 |
| `B` `1280x720` | `F4_RECOVERY_OPEN` | 3 | 4,551 / 5,951 / 5,951 / 5,951 | 0 | 0 | 3,516 | 4,444 | 1/1/1 |
| `B` `1280x720` | `F4_REFUSAL_MATERIAL_CHANGE` | 3 | 5,824 / 5,858 / 5,858 / 5,858 | 0 | 0 | 3,630 | 4,869 | 1/1/1 |
| `B` `1280x720` | `F4_CLICK_DURING_REFRESH` | 3 | 9,288 / 10,194 / 10,194 / 10,194 | 0 | 0 | 5,614 | 5,614 | 1/1/1 |
| `B` `1280x720` | `F4_PREVIEW_READ_INDEPENDENT` | 1162 | 3,600 / 5,476 / 6,795 / 14,774 | 0 (0,0%) | 0 | - | - | - |
| `B` `1920x1080` | `F4_PREVIEW_OPEN` | 3 | 18,572 / 21,997 / 21,997 / 21,997 | 3 | 0 | 6,346 | 7,924 | 1/1/1 |
| `B` `1920x1080` | `F4_CONFIRM_VALID_FRESH` | 3 | 24,731 / 37,100 / 37,100 / 37,100 | 3 | 0 | 9,892 | 9,266 | 1/1/1 |
| `B` `1920x1080` | `F4_RECOVERY_FOUNDER_SELECT` | 3 | 7,881 / 17,620 / 17,620 / 17,620 | 1 | 0 | 10,830 | 9,951 | 1/1/1 |
| `B` `1920x1080` | `F4_RECOVERY_OPEN` | 3 | 7,497 / 11,704 / 11,704 / 11,704 | 0 | 0 | 7,087 | 10,937 | 1/1/1 |
| `B` `1920x1080` | `F4_REFUSAL_MATERIAL_CHANGE` | 3 | 8,190 / 8,473 / 8,473 / 8,473 | 0 | 0 | 5,262 | 7,296 | 1/1/1 |
| `B` `1920x1080` | `F4_CLICK_DURING_REFRESH` | 3 | 10,225 / 21,492 / 21,492 / 21,492 | 1 | 0 | 6,577 | 6,962 | 1/1/1 |
| `B` `1920x1080` | `F4_PREVIEW_READ_INDEPENDENT` | 634 | 6,577 / 11,196 / 15,765 / 36,987 | 6 (0,95%) | 0 | - | - | - |
| `A` `1280x720` | `F4_PREVIEW_OPEN` | 2 | 10,040 / 14,154 / 14,154 / 14,154 | 0 | 0 | 4,631 | 4,676 | 1/1 |
| `A` `1280x720` | `F4_PREVIEW_READ_INDEPENDENT` | 797 | 3,580 / 4,897 / 5,828 / 12,408 | 0 (0,0%) | 0 | - | - | - |
| `A` `1920x1080` | `F4_PREVIEW_OPEN` | 2 | 14,796 / 16,222 / 16,222 / 16,222 | 0 | 0 | 6,368 | 8,226 | 1/1 |
| `A` `1920x1080` | `F4_PREVIEW_READ_INDEPENDENT` | 431 | 6,621 / 11,018 / 14,123 / 32,106 | 2 (0,46%) | 0 | - | - | - |

*(Em `A`, `F4_CONFIRM_VALID_FRESH` e `F4_CLICK_DURING_REFRESH` não executam commit por reproduzirem o defeito original `HB5-A01`: recusa `stale_plan` e descarte do clique, respectivamente, com `p95` de `7,621`/`11,637 ms` e `3,870`/`9,289 ms`.)*

## 14. Comparações pareadas e equivalência de carga

- **Equivalência nos controlados `D2-P01` (`H=0` e `H=1024`):** `50/50/50` (exato / por categoria / total) em `H=0` (`720p` e `1080p`) e `20/20/20` em `H=1024` (`720p` e `1080p`). Contadores medianos idênticos entre `A` e `B`: `requests = 15`, `flushes = 1`, `assignments = 2`, `structural = 8`, `authority = 2`, `scan_steps = 40`, `ownership_steps = 10`, `hud = 2`, `card = 0`. Mediana do `Dispatcher` (`A / B`): `5.614,5 / 5.487,5 µs` (`H0 720p`), `6.783,0 / 6.905,0 µs` (`H0 1080p`), `6.135,0 / 5.666,5 µs` (`H1024 720p`) e `7.213,0 / 6.694,0 µs` (`H1024 1080p`). Memória estática (`137,3–141,1 MB`) e de vídeo (`31,05 MB` em `720p`; `39,89 MB` em `1080p`) idênticas entre `A` e `B`.
- **Equivalência nos literais (`six`):** equivalência por categoria `20/20` em todos os seis recortes nas duas resoluções (`exato`: `20/20` em quase todos; `19/20` em `4_BUSHES_BATCH 1080p`, `13/20` em `6_TREES_IN_HETEROGENEOUS_14SEL 720p` e `10/20` em `6_TREES_KEEPING_STONE_FOOD_ACTIVE 720p` devido a progresso natural de corte anterior ao evento).
- **Equivalência em `B4-S04 @ 1920x1080` (4 pares):** `A` processou `18 / 15 / 21 / 15` eventos de cancelamento (`37 / 32 / 43 / 32` flushes, `73 / 64 / 85 / 64` refreshes de HUD) contra `14 / 16 / 15 / 13` eventos de cancelamento (`30 / 34 / 32 / 27` flushes, `60 / 68 / 64 / 53` refreshes de HUD) em `B`, preservando `2` atribuições em todas as `8` execuções e `1910 MHz` medianos de CPU em todas as rodadas. Apesar de `B` ter executado volume igual ou menor de cancelamentos, `B` registrou `p95 = 17,367 ms` (`18,252 / 17,115 / 17,455 / 17,312 ms`) contra `14,808 ms` em `A` (`13,083 / 15,526 / 9,568 / 16,641 ms`).

## 15. Comparação histórica

| Recorte excepcionado | Resolução | `B4-R2.5` hist `p95` (ms) | `B5.4` hist `p95` (ms) | Braço A (`B5.4`) atual `p95` (ms) | Braço B (`B5.4-R1`) `p95` (ms) | Avaliação |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| `D2-P01_H0` | `1280x720` | `14,254` | `19,058` | `14,629` | `14,496` | Dentro da meta (`<= 16,7 ms`) e abaixo de `B5.4` hist |
| `D2-P01_H0` | `1920x1080` | `35,267` | `29,422` | `26,852` | `19,057` | Abaixo de `A` (`-8,117 ms` med.) e abaixo de `B5.4` hist |
| `D2-P01_H1024` | `1280x720` | `17,448` | `18,286` | `14,410` | `14,130` | Dentro da meta (`<= 16,7 ms`) e abaixo de `B5.4` hist |
| `D2-P01_H1024` | `1920x1080` | `22,854` | `35,294` | `19,446` | `18,272` | Abaixo de `A` e abaixo de `B5.4` hist |
| `4_BUSHES_BATCH` | `1920x1080` | `8,454` | `19,600` | `6,972` | `13,058` | Dentro da meta (`<= 16,7 ms`) e abaixo de `B5.4` hist |
| `6_TREES_KEEPING_STONE_FOOD_ACTIVE` | `1920x1080` | `17,443` | `19,687` | `17,414` | `16,904` | Abaixo de `A` (`-0,420 ms` med.) e abaixo de `B5.4` hist |

## 16. Dispersão

- A maior dispersão ocorreu em `D2-P01_H0 @ 1920x1080`: `A` variou de `16,009` a `42,916 ms` e `B` de `17,044` a `42,433 ms` (deltas pareados de `-24,220` a `+24,621 ms`, mediana `-8,117 ms`), padrão já observado na `B5.4` e `B4-R2.5`.
- Em `6_TREES_IN_HETEROGENEOUS_14SEL @ 1280x720`, o par `p1 B` teve dois picos isolados (`18,89` e `23,41 ms`), enquanto `p2–p4 B` ficaram em `10,334`, `11,449` e `10,304 ms` (agregado `p95 = 11,849 ms`).
- Em `B4-S04 @ 1920x1080`, `B` apresentou baixa dispersão inter-rodada (`18,252 / 17,115 / 17,455 / 17,312 ms`), porém sistematicamente acima de `16,7 ms`, enquanto `A` apresentou `13,083 / 15,526 / 9,568 / 16,641 ms`.

## 17. Quadros acima de 16,7 ms

- Nos recortes controlados/literais em `B` (considerando `4` pares em `six @ 720p`): `D2-P01_H0 1080p` (`16/50 = 32,0%`), `D2-P01_H1024 1080p` (`3/20 = 15,0%`), `6_TREES_KEEPING_STONE_FOOD_ACTIVE 1080p` (`2/20 = 10,0%`), `6_TREES_IN_HETEROGENEOUS_14SEL 720p` (`2/40 = 5,0%`), `6_TREES_LARGEST_BATCH 1080p` (`1/20 = 5,0%`). Demais recortes controlados/literais em `B`: `0,0%`.
- Nos sustentados `B4-S01`–`S09` em `B`: todos tiveram `<= 1,05%` (exceto `B4-S07 1080p` com `3,01%` e `p95 = 12,918 ms`, e `B4-S04 1080p` com `98/1754 = 5,59%` e `p95 = 17,367 ms`).
- Na série F3 específica em `B`: apenas `4` quadros isolados no total (`3` em `ON_IDLE_OPT_IN_AND_CARD_WORK 1080p` e `1` em `RAPID_SELECTION_AND_INDIVIDUAL_GUI 1080p`), com todos os `22` recortes em `p95 <= 11,941 ms`.
- Na série F4 normativa em `B`: `F4_CONFIRM_VALID_FRESH` (`2/3` em `720p`, `3/3` em `1080p`), `F4_PREVIEW_OPEN` (`3/3` em `1080p`), `F4_RECOVERY_FOUNDER_SELECT` (`1/3` em `1080p`), `F4_CLICK_DURING_REFRESH` (`1/3` em `1080p`) e `F4_PREVIEW_READ_INDEPENDENT` (`0/1162 = 0,0%` em `720p`, `6/634 = 0,95%` em `1080p`).

## 18. Quadros acima de 100 ms

- **Zero (`0`) quadros acima de `100 ms`** em toda a campanha (`44` pareados principais + `8` de confirmação + `8` F3 específicos + `10` F4 normativos + `2` F4 instrumentados = `72` processos), incluindo todos os quadros principais, todos os quadros posteriores e todas as janelas sustentadas. Máximo absoluto observado em toda a campanha: `79,797 ms` (quadro pontual em `B4-S04 @ 1920x1080`, Braço `B`).

## 19. Recuperação em quadros

- Em **100% dos eventos medidos** (`critical`, `history`, `six` e `F4` nas duas resoluções e em ambos os braços), a recuperação mediana e a recuperação máxima após o quadro do evento foram de **`1` quadro** (o primeiro quadro posterior retornou a `<= 16,7 ms` em todas as repetições).
- Nos seis recortes excepcionados em `B`, o `p95` do primeiro quadro posterior variou de `4,158` a `6,692 ms` e o `p95` de todos os `8` posteriores variou de `4,723` a `8,274 ms`.
- Em `F4` (`B`), o `p95` do primeiro quadro posterior variou de `3,516` a `5,614 ms` (`720p`) e de `5,262` a `10,830 ms` (`1080p`).

## 20. Avaliação dos seis recortes

Todos os **seis recortes excepcionados** preservaram compatibilidade plena com a limitação já documentada na `B5.4`, sem qualquer regressão adicional em `B5.4-R1`:
- `D2-P01_H0 @ 720p`: `14,496 ms` (abaixo da `B5.4` histórica `19,058 ms` e dentro de `16,7 ms`).
- `D2-P01_H1024 @ 720p`: `14,130 ms` (abaixo da `B5.4` histórica `18,286 ms` e dentro de `16,7 ms`).
- `4_BUSHES_BATCH @ 1080p`: `13,058 ms` (abaixo da `B5.4` histórica `19,600 ms` e dentro de `16,7 ms`).
- `D2-P01_H0 @ 1080p`: `19,057 ms` (abaixo de `A` `26,852 ms` e de `B5.4` histórica `29,422 ms`).
- `D2-P01_H1024 @ 1080p`: `18,272 ms` (abaixo de `A` `19,446 ms` e de `B5.4` histórica `35,294 ms`).
- `6_TREES_KEEPING_STONE_FOOD_ACTIVE @ 1080p`: `16,904 ms` (abaixo de `A` `17,414 ms` e de `B5.4` histórica `19,687 ms`).

## 21. Avaliação dos controles (Grupo F2)

- Nos 2 pares iniciais, `5/6` controles em `720p` e `5/5` controles em `1080p` ficaram em `p95 <= 14,636 ms` em `B`. Apenas `6_TREES_IN_HETEROGENEOUS_14SEL @ 720p` marcou `18,894 ms` por `2` picos em `p1`.
- Na expansão proporcional de `4` pares (`40` eventos por braço), todos os controles F2 ficaram dentro da meta: `6_TREES_IN_HETEROGENEOUS_14SEL @ 720p` consolidou **`p95 = 11,849 ms`** (Δ mediano `+0,327 ms` vs `A`), confirmando que a elevação inicial decorreu de variância pontual em `p1` e não de regressão da `B5.4-R1`.

## 22. Avaliação sustentada (Grupo F3)

- **Sustentados `B4-S01`–`S09` em `1280x720` (`2` pares):** `9/9` dentro da meta em `B` (`p95` entre `4,802` e `9,678 ms`).
- **Sustentados `B4-S01`–`S09` em `1920x1080` (`4` pares):** `8/9` dentro da meta em `B` (`p95` entre `10,337` e `12,982 ms`), com **exceção de `B4-S04 @ 1920x1080`**:
  - `B4-S04 @ 1080p` registrou **`p95 = 17,367 ms`** (`98/1754 = 5,59% > 16,7 ms`, Δ mediano `+3,379 ms` vs `A` `14,808 ms`, máximo `79,797 ms`, `0` quadros `> 100 ms`), excedendo `16,7 ms` em todas as `4` rodadas (`18,252 / 17,115 / 17,455 / 17,312 ms`).
  - Embora `B4-S04` seja a contraparte sustentada do recorte excepcionado `6_TREES_KEEPING_STONE_FOOD_ACTIVE @ 1080p`, já tenha superado a meta na `B4-R2.5` (`16,925 ms`) e não execute `BuildingInspectorPanel`, **`B4-S04 @ 1080p` não faz parte dos seis recortes formalmente excepcionados**.
- **Série específica F3 (`b5_specific.gd`):** `22/22` combinações cenário × resolução dentro da meta (`p95 <= 11,941 ms` em `B`), confirmando custo estável do card individual visível e da troca rápida de seleção.

## 23. Avaliação do caminho B5.4-R1 (Grupo F4)

- **Funcionalidade e conservação:** em `6/6` rodadas normativas + `2/2` rodadas diagnósticas de `B`, `F4_CONFIRM_VALID_FRESH` confirmou com plano atualizado após entrega física independente de alimento (`LeaderB`), `F4_REFUSAL_MATERIAL_CHANGE` recusou legitimamente alterações materiais sem recibo, `F4_CLICK_DURING_REFRESH` manteve o clique pressionado através de um tick real de `_refresh_timer`, `F4_RECOVERY_OPEN` e `F4_RECOVERY_FOUNDER_SELECT` abriram **Recuperações** sem sobreposição ao card de `LeaderA`, e a auditoria de conservação regional registrou **discrepância zero (`0`)** em todos os canteiros e recursos. Em `A`, o defeito `HB5-A01` foi reproduzido conforme esperado.
- **Desempenho normativo:**
  - `F4_PREVIEW_READ_INDEPENDENT` (`1,5 s` de leitura contínua com atividade independente de `LeaderB`), `F4_REFUSAL_MATERIAL_CHANGE` e `F4_RECOVERY_OPEN` ficaram dentro da meta nas duas resoluções (`p95 = 5,476` / `11,196 ms`; `5,858` / `8,473 ms`; `5,951` / `11,704 ms`).
  - **Acima de `16,7 ms`:** `F4_CONFIRM_VALID_FRESH` (`p95 = 21,347 ms` em `720p`, `2/3`; `p95 = 37,100 ms` em `1080p`, `3/3`), `F4_PREVIEW_OPEN @ 1080p` (`p95 = 21,997 ms`, `3/3`), `F4_CLICK_DURING_REFRESH @ 1080p` (`p95 = 21,492 ms`, `1/3`) e `F4_RECOVERY_FOUNDER_SELECT @ 1080p` (`p95 = 17,620 ms`, `1/3`). Todos tiveram `0` quadros `> 100 ms` e recuperação no `1º` quadro posterior.
- **Decomposição diagnóstica instrumentada (fora do envelope normativo):**

| Resolução | Etapa | `frame_ms` (inst.) | `release_us` | `prepare_count` | `prepare_usec` | `reserved_piles_usec` | `execute_usec` | `panel_refresh` |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `1280x720` | `F4_PREVIEW_OPEN` | `10,741` | `2.112` | `1` | `1.536` | `40` | `0` | `1` |
| `1280x720` | `F4_CONFIRM_VALID_FRESH` | `14,791` | `8.334` | `1` | `1.524` | `86` | `5.413` | `2` |
| `1280x720` | `F4_RECOVERY_FOUNDER_SELECT` | `5,400` | `1.062` | `0` | `0` | `0` | `0` | `2` |
| `1280x720` | `F4_RECOVERY_OPEN` | `4,981` | `354` | `0` | `0` | `0` | `0` | `2` |
| `1280x720` | `F4_REFUSAL_MATERIAL_CHANGE` | `5,758` | `1.686` | `1` | `638` | `39` | `0` | `1` |
| `1280x720` | `F4_CLICK_DURING_REFRESH` | `8,034` | `4.090` | `1` | `635` | `4` | `2.348` | `2` |
| `1280x720` | `F4_PREVIEW_READ_INDEPENDENT` (`406 q`) | `p95=4,919` | `-` | `0` | `0` | `0` | `0` | `0` |
| `1920x1080` | `F4_PREVIEW_OPEN` | `15,616` | `3.102` | `1` | `2.452` | `55` | `0` | `1` |
| `1920x1080` | `F4_CONFIRM_VALID_FRESH` | `47,984` | `24.459` | `1` | `6.910` | `127` | `13.068` | `2` |
| `1920x1080` | `F4_RECOVERY_FOUNDER_SELECT` | `7,094` | `1.923` | `0` | `0` | `0` | `0` | `2` |
| `1920x1080` | `F4_RECOVERY_OPEN` | `7,764` | `352` | `0` | `0` | `0` | `0` | `2` |
| `1920x1080` | `F4_REFUSAL_MATERIAL_CHANGE` | `7,964` | `1.946` | `1` | `675` | `40` | `0` | `1` |
| `1920x1080` | `F4_CLICK_DURING_REFRESH` | `16,531` | `7.606` | `1` | `1.976` | `9` | `3.649` | `2` |
| `1920x1080` | `F4_PREVIEW_READ_INDEPENDENT` (`241 q`) | `p95=7,695` | `-` | `0` | `0` | `0` | `0` | `0` |

A instrumentação comprova que a correção `B5.4-R1` realiza exatamente `1` preparação adicional por clique (`1,524 ms` em `720p`; `6,910 ms` em `1080p`), `0` preparações e `0` atualizações de painel durante a leitura da prévia, e que o maior componente síncrono da confirmação é a própria transação pré-existente `ReservedWithdrawalCoordinator.execute_site_cancellation` (`5,413 ms` em `720p`; `13,068 ms` em `1080p`), somada à renderização do quadro em `1080p` na Intel UHD 620.

## 24. Limitações

- **Temperatura:** sensores térmicos WMI indisponíveis no sistema (`0` entradas em `Before`, `Between` e `After`); não se afirma equivalência térmica.
- **Amostragem pontual de F4 (`n = 3` em `B`, `n = 2` em `A`):** com `n = 3`, o percentil `p95` pelo rank superior (`ceil(3 * 0,95) = 3`) coincide com o valor máximo observado nas 3 repetições.
- **Ruído de ambiente desktop:** processos de sistema/usuário observados nos snapshots de ambiente e duas microquedas transitórias de CA (`4 s` e `3 s`) durante as tentativas descartadas de `f4_norm_1920x1080_r2_B` (reexecutadas com `ac_continuous == True`).
- **Isolamento causal:** não há instrumentação interna do driver GL Compatibility nem das chamadas internas da transação além dos marcadores declarados; os benchmarks em `04_benchmark_pareado` seguem exatamente os contadores e critérios da `B5.4`.
- **Diferença de eventos em `B4-S04`:** o cenário sustentado varia o número de cancelamentos conforme os quadros processados em `4,0 s` (`14–16` em `B` vs `15–21` em `A`).

## 25. Integridade funcional

Validação proporcional executada separadamente após o término integral dos benchmarks (`08_validacao/`, `0` processos `Godot*` residuais):

- `.\tools\validate.ps1` ([validate.log](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_VERIFICACAO_FINAL/08_validacao/validate.log>)): **PASSOU** (`244` scripts checados, `0` erros, `0` avisos, importação e boot da `MainScene` limpos, `0` arquivos `.import` sob `docs/design/`).
- Smoke canônico `smoke_b54.gd` em três modos:
  - `headless` ([smoke_headless.log](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_VERIFICACAO_FINAL/08_validacao/smoke_headless.log>)): **`29/29 PASS`**, `0` erros/avisos.
  - `1280x720` ([smoke_1280x720.log](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_VERIFICACAO_FINAL/08_validacao/smoke_1280x720.log>)): **`29/29 PASS`**, `0` erros/avisos.
  - `1920x1080` ([smoke_1920x1080.log](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_VERIFICACAO_FINAL/08_validacao/smoke_1920x1080.log>)): **`29/29 PASS`**, `0` erros/avisos.
- Reexecução proporcional da suíte `res://tests/integration/test_t3_6_4_cancellation_ui.gd` ([test_t3_6_4_cancellation_ui.log](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_VERIFICACAO_FINAL/08_validacao/test_t3_6_4_cancellation_ui.log>)): **`12/12` testes aprovados, `207` asserções, `0` erros/avisos** (contabilizada explicitamente como reexecução proporcional e não como novos testes únicos).
- Preservação integral confirmada: `D-05 R2`, `Q01–Q07`, retorno individual inicialmente desligado, espera de `10 s` após chegada, continuidade produtiva autorizada, prioridade da ordem pessoal, custódia/proveniência, `T1b`, `entry.manual`, proteções transacionais, independência da Casa Fundadora, autonomia dos moradores, `B5.4-R1`, `HB5-A01` encerrado, `OPT-1`–`OPT-4A`, `use_d2_2_hud = false` e atalho temporário de pausa preservado.

## 26. Conclusão técnica

**Classificação final: `C — BLOQUEADO`.**

Os resultados demonstram que:
1. Os **seis recortes excepcionados originais** estão preservados sem regressão no executável `72ced254` (todos iguais ou abaixo dos `p95` históricos da `B5.4`, com `0` quadros `> 100 ms` e recuperação em `1` quadro), os controles `F2` (em 4 pares) e `22/22` cenários específicos `F3` atendem `p95 <= 16,7 ms`, e toda a validação funcional e conservação regional passaram sem ressalvas.
2. Contudo, pelas regras da Seção 15 (*"Novo recorte fora da meta sem exceção autorizada"*), o executável final apresentou **`B4-S04 @ 1920x1080`** (`p95 = 17,367 ms` nas 4 rodadas combinadas, `5,59% > 16,7 ms`) e **novos eventos pontuais do caminho corrigido `F4`** acima de `16,7 ms` (`F4_CONFIRM_VALID_FRESH` em `720p` com `21,347 ms` e `1080p` com `37,100 ms`; `F4_PREVIEW_OPEN @ 1080p` com `21,997 ms`; `F4_CLICK_DURING_REFRESH @ 1080p` com `21,492 ms` e `F4_RECOVERY_FOUNDER_SELECT @ 1080p` com `17,620 ms` em `1/3` rodada).
3. Portanto, **os resultados NÃO permitem recomendar o encerramento automático de `B4-A01` estritamente dentro da exceção atual dos seis recortes**. Sem ampliar a exceção unilateralmente, encaminham-se as evidências completas para auditoria independente e deliberação expressa do proprietário sobre o enquadramento normativo desses achados (considerando que `F4` opera sobre o cancelamento legado em transição `P-REC-1` até `R-04C` e que `B4-S04 @ 1080p` corresponde ao fluxo sustentado do recorte já excepcionado `6_TREES_KEEPING_STONE_FOOD_ACTIVE @ 1080p`).

## 27. Diretrizes futuras aprovadas pelo proprietário

Registradas exclusivamente como diretrizes aprovadas para planejamento futuro e pendências documentais (sem implementação agora e sem alterar `GDD v1.3`, `AGENTS.md` ou `ROADMAP_MESTRE.md` nesta etapa):

- **Construção comunitária (para planejamento `R-04A`/`R-04B`):** seleção individual de canteiros por clique esquerdo; seleção múltipla por `Shift+clique` e `Shift+arraste`; seleção heterogênea entre fontes e canteiros; ação contextual de construção comunitária na HUD inferior; preservação da autoridade e dos controles pessoais da Casa Fundadora. A escolha entre autorização automática da construção no momento da colocação e autorização explícita pelo ícone permanece **aberta**.
- **Direção visual:** `D2.2 — Marcos de Pedra e Eclipse` permanece vigente, homologada e revisável; a apresentação visual ainda não é definitiva; preservar rigorosamente o desacoplamento entre interface, seleção, tarefas, ordens, autoridade, economia e persistência; não iniciar redesign da HUD agora.

## 28. Pendências para encerramento de R-03B

Permanecem pendentes e **NÃO autorizadas** nesta etapa:
1. Auditoria independente do resultado desta verificação focal final.
2. Deliberação formal de `B4-A01` pelo proprietário.
3. Retirada controlada dos instrumentos temporários.
4. Consolidação documental final (incorporando também as diretrizes futuras aprovadas quando autorizado).
5. Validação final pós-retirada.
6. Homologação integral de `R-03B`.
7. Integração controlada na branch `develop`.
8. Encerramento formal de `R-03B` (`R-03C` permanece **bloqueada** e `OPT-4B` permanece **adiada**).

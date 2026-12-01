# Dawn of Kin — Problemas Conhecidos, Exceções Delimitadas e Observações Reais (`T1`, `T2`, `R-03A` e `R-03B`)

Registro objetivo de limitações medidas, exceções temporárias aprovadas com gates explícitos e observações técnicas dos marcos **T1 — Fundação RTS**, **T2 — Trabalho e Recursos**, **R-03A — Trabalho Comunitário Autônomo** e **R-03B — Casa Fundadora e `ControlMode`**.

---

## 1. Margem de desempenho em `1920x1080` na Intel UHD 620 (AC-13)

- **Critério relacionado:** `AC-13` / Seção 10.6 (`p95 <= 16,7 ms` em `1920x1080` na Intel UHD Graphics 620 e nenhum quadro `> 100 ms` pós-aquecimento).
- **Status:** **Aprovado segundo o critério formal (mediana de três execuções), com margem estreita sob bateria.**
- **Correção aplicada na T1.10:**
  - `Terrain/Ground/MeshInstance3D.cast_shadow = 0` (`OFF` no piso plano inferior em [test_map.tscn](../levels/test_map/test_map.tscn), mantendo sombras em `Plateau`, `Ramp`, paredes, rochas, árvores e unidades).
  - `DirectionalLight3D` configurado com `directional_shadow_mode = SHADOW_ORTHOGONAL` (`0`) e `directional_shadow_max_distance = 75.0` em [test_map.tscn](../levels/test_map/test_map.tscn).
  - `lights_and_shadows/directional_shadow/size = 2048` em [project.godot](../project.godot), preservando filtro `SOFT_LOW` e textura triplanar do terreno.
- **Medições pós-correção (`gl_compatibility`, `VSYNC_DISABLED`, bateria / plano `Equilibrado`, i7-8650U + Intel UHD Graphics 620):**
  - `1280x720` (mediana de 3×30s): FPS médio `185,86`, `p50 = 5,173 ms`, `p95 = 8,223 ms`, `p99 = 9,757 ms`, `max = 22,878 ms` (pior `26,830 ms`), `0` quadros `> 100 ms`.
  - `1920x1080` (mediana de 3×30s): FPS médio `94,24` (anterior: `37,97`), `p50 = 10,236 ms` (anterior: `26,414 ms`), **`p95 = 16,586 ms`** (anterior: `39,568 ms`, meta: `≤ 16,7 ms`), `p99 = 19,562 ms`, `max = 33,465 ms` (pior `47,300 ms`), `0` quadros `> 100 ms` (Run 1: `14,055 ms`; Run 2: `16,586 ms`; Run 3: `17,016 ms`).
  - Nativa `3240x2160` fullscreen (mediana de 3×30s): FPS médio `30,39` (anterior: `20,05`), `p50 = 32,171 ms`, `p95 = 40,409 ms`, `p99 = 44,880 ms`, `max = 52,274 ms` (pior `69,613 ms`), `0` quadros `> 100 ms`.
- **Ressalva e alerta técnico:**
  - A margem da mediana em relação ao limite na bateria é de apenas `0,114 ms` (`16,586 ms` vs `16,700 ms`), tendo o Run 3 marcado `17,016 ms` por throttling térmico/energia contínua na bateria.
  - Novos benchmarks serão obrigatórios conforme a população, construções e vegetação crescerem em fases futuras (T2+), exigindo implementação de opções gráficas para o jogador (resolução de sombra, escala de renderização 3D) e avaliação de LODs.

---

## 2. Custo e escalabilidade do RVO e física por unidade

- **Observação:** Na medição controlada com 2 protagonistas ativos (`tests/perf/rvo_cost_breakdown.gd`), habilitar RVO elevou:
  - `TIME_NAVIGATION_PROCESS`: de `0,139 ms` (`138,6 µs`) para `0,516 ms` (`515,6 µs`), delta de `+377,0 µs` (solver nativo de evasão).
  - `TIME_PHYSICS_PROCESS`: de `1,991 ms` (`1.990,7 µs`) para `2,362 ms` (`2.361,6 µs`), delta de `+370,9 µs` — dos quais `~45,3 µs` vêm das chamadas `map_get_closest_point` (`_clamp_avoidance_to_navmesh`) e `~325,6 µs` da sincronização C++ do `NavigationAgent3D`, disparo do sinal `velocity_computed` e lógica GDScript associada.
  - Em `IDLE` com RVO ligado, há também custo passivo base (`+662,5 µs` em navegação e `+723,2 µs` em física) apenas por manter os agentes registrados no servidor RVO.
- **Estresse informativo (`tests/perf/rvo_stress_test.gd`):**
  - `2` → `10` → `25` → `50` unidades simultâneas em convergência cruzada escalaram `phys_avg_ms` de `2,14 ms` → `6,17 ms` → `9,24 ms` → `14,56 ms`, mantendo `0` sobreposições (`< 0,80 m`).
  - Com `50` unidades convergindo simultaneamente para o centro, `2` ordens falharam por congestionamento (`stuck`), comportamento esperado para convergência densa sem formação hierárquica.

---

## 3. Execução da suíte automatizada combinada acima de 240 s (T2.6 / B1)

- **Observação medida:** A suíte total consolidada (**27 suítes, 182 testes, 6.469 asserções**) divide-se em 12 suítes unitárias (85 testes) e 15 suítes de integração (97 testes), de modo que a execução integral em um único processo Godot ultrapassa o limite de `240 s` porque testes de integração simulam tempos reais de coleta (`1,5 s` / `2,5 s` / `3,5 s`), movimento físico e rebakes de NavMesh em tempo real de 60 Hz (`~15–46 s` por suíte pesada).
- **Mitigação implementada em `T2.6`:** `tools/run_tests.ps1 -Segmented` executa descoberta automática (`--discovery-only`), particiona os lotes em grupos menores (`unit` + `integration-01`..`05` com até `3` suítes por lote e limite individual de `120 s`), verifica bijeção exata (`Discovered == ExecutedUnique`, `0` duplicatas, `0` omissões), preserva avisos/erros e agrega os totais. Execução segmentada **não** é apresentada como execução integral em processo único.
- **Correções associadas de estabilidade descobertas durante `T2.6` e `B1`:**
  - `src/navigation/world_navigation.gd`: `request_rebake()` passa a registrar as revisões mínimas de mapa e região para `_check_navigation_server_ready()`, evitando falso pronto ao reaproveitar a `World3D` entre múltiplas cenas no mesmo processo.
  - `tests/integration/test_t2_pace_and_load.gd`: `test_02` agora descarrega frames residuais de limpeza antes de acionar a extração e amostra todos os frames desde o frame 1. Os testes `test_12` e `test_13` foram adicionados em B1 para verificar que viagens subsequentes e interrupções manuais com carga preservam a velocidade unificada e o inventário.

---

## 4. Benchmarks de Desempenho T2 vs Referência T1 na Intel UHD 620 (T2.6, D2, B1 e B1.1)

- **Resolução de teste:** 1920×1080 (Full HD, janela de 1920×1080)
- **Engine e Hardware:** Godot 4.7.2, `gl_compatibility`, `VSYNC_DISABLED`, Intel Core i7-8650U + Intel UHD Graphics 620.
- **Histórico comparativo de medições:**
  1. **Medição T2.6 Inicial em Bateria DC (`37–38%` de carga):**
     - Referência T1: FPS médio `54,78` | $p95 = 35,435\text{ ms}$ | $0$ quadros $> 100\text{ ms}$.
     - Cenário T2: FPS médio `53,96` | $p95 = 33,766\text{ ms}$ | $0$ quadros $> 100\text{ ms}$.
     - Observação: Ambos os cenários operaram muito próximos, indicando que a lógica da economia T2 não adicionou custo perceptível, porém sob bateria DC o $p95$ manteve-se acima de $16,7\text{ ms}$.
  2. **Auditoria D2 em Tomada CA (Bateria ~95–100%):**
     - Referência T1: FPS médio `125,19` | $p95 = 12,141\text{ ms}$ | $0$ quadros $> 100\text{ ms}$ (**APROVADO**).
     - Cenário T2: FPS médio `125,42` | $p95 = 13,487\text{ ms}$ | $0$ quadros $> 100\text{ ms}$ (**APROVADO**).
  3. **Pós-Correção B1 em Bateria DC (Bateria ~50–79%):**
     - Cenário T2: FPS médio `55,80` | $p95 = 33,038\text{ ms}$ | $0$ quadros $> 100\text{ ms}$ (**critério de `p95 <= 16,7 ms` não atendido na bateria B1**).
  4. **Pós-Correção B1.1 em Tomada CA (Bateria 42%–79% em recarga):**
     - Cenário T2: FPS médio `147,33` | **$p95 = 9,757\text{ ms}$** | $p99 = 11,679\text{ ms}$ | Máximo absoluto `25,258 ms` | **$0$ quadros $> 100\text{ ms}$** (**critério atendido com folga de 6,943 ms**).
- **Ressalvas metodológicas de integridade:**
  - Os resultados sustentam uma associação entre condições de alimentação (tomada CA vs. bateria DC) e o desempenho medido, porém não há telemetria síncrona direta (clock, temperatura ou potência por quadro) suficiente para comprovar de forma definitiva o mecanismo físico específico.
  - **Estado por critério:**
    - **CA:** `p95 = 9,757 ms` — critério atendido na bateria B1.1.
    - **DC:** `p95 = 33,038 ms` — critério de `p95 <= 16,7 ms` não atendido na bateria B1.
    - **Critério de spikes:** zero quadros acima de 100 ms nas duas baterias (CA e DC).
  - A aprovação em CA aplica-se estritamente às condições de tomada CA. Em 14/11/2026, o proprietário aprovou expressamente o resultado em bateria DC (`p95 = 33,038 ms`, não conforme à meta de `16,7 ms`) como uma limitação conhecida não bloqueante para o fechamento da fase T2, mantendo o registro para investigações futuras caso perfis adicionais de energia móvel venham a ser otimizados, sem afirmar causalidade física específica sem telemetria direta suficiente.

---

## 5. Limites visuais provisórios aceitos até T2.6

- Assets geométricos provisórios para pilhas no chão (`GroundResourcePile`) e fontes (`wood_tree`, `stone_rock`, `food_bush`), feedback corporal simples durante coleta e ausência de efeitos sonoros permanecem intencionalmente fora do escopo T2 conforme [Dawn_of_Kin_GDD.md](Dawn_of_Kin_GDD.md) e aceite da etapa T2.4.3.

---

## 6. Limitação conhecida não bloqueante aceita exclusivamente para R-03A (D2-P01 / D4-R2 em 1080p)

- **Identificação do caso:** `D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE` (medição de estresse sintético em lote máximo de autorização simultânea na `R-03A`, mantendo pedra e alimento ativos).
- **Origem e validação:** Medido na entrega **`R-03A D4-R2`** (`feat/r-03a-community-work-main-scene` @ `7c77e49d491f70c1867254f1a76a023050815431`, relatório [docs/testing/R_03A_D4_R2_algorithmic_equivalence_audit_report.md](docs/testing/R_03A_D4_R2_algorithmic_equivalence_audit_report.md)), em condições de tomada **CA** no hardware de referência:
  - `1280×720` (CA): `p95 = 16,445 ms` *(abaixo de `16,7 ms`)*.
  - `1920×1080` (CA): **`p95 = 19,879 ms`** *(acima da meta nominal de `16,7 ms` em `1080p` CA)*.
  - Cenário de estresse `P04` (mesma rodada `D4-R2`, CA): `12,516 ms` (`720p`) e `14,122 ms` (`1080p`), ambos dentro de `16,7 ms`.
- **Avaliação de experiência real:** Os `8/8` testes humanos finais (`M1`–`M8`, aprovados em `26/11/2026`, incluindo `M8` de uso contínuo e percepção de fluidez em `720p` e `1080p`) não apresentaram degradação bloqueante perceptível durante o jogo real.
- **Decisão formal e escopo restrito:** Em `26/11/2026`, o proprietário homologou definitivamente a **`R-03A`** e **aceitou explicitamente o valor residual `p95 = 19,879 ms` em `1080p` CA no caso sintético `D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE` como limitação conhecida não bloqueante exclusiva para o encerramento da `R-03A`**.
- **Regra de orçamento preservada:** Esta exceção não relaxa nem modifica o orçamento nominal de desempenho do projeto (`p95 <= 16,7 ms` em `1920×1080`, tomada CA, Intel UHD Graphics 620) para etapas subsequentes (`R-03B` em diante), devendo o ponto `D2-P01` ser preservado em registro para eventual otimização futura caso necessário.

---

## 7. Exceções Temporárias Individualizadas de Desempenho, Diagnósticos e Gates de Revalidação da `R-03B` (`B5.4`, `B4-A01` e `B4-A01.1`)

- **Escopo e natureza do encerramento:** Por decisão expressa do proprietário em `01/12/2026`, após a investigação complementar **`B4-A01.1`** (aceita com ressalvas metodológicas), **`B4-A01`** foi formalmente **`ENCERRADO`** mediante **exceções temporárias estritamente individualizadas e vinculadas a gates objetivos de revalidação**. Este encerramento condicionado **não** constitui aprovação irrestrita do envelope de desempenho nem autoriza regressões genéricas fora dos recortes abaixo.
- **Regras gerais preservadas:** meta geral de **$p95 \le 16,7\text{ ms}$** (Intel UHD Graphics 620, `1920×1080`, `gl_compatibility`, tomada CA), **zero quadros acima de `100 ms`**, conservação econômica sem discrepâncias (`D0-A04`), atomicidade/rollback/guardas transacionais, preservação de `OPT-1`–`OPT-4A`, **`OPT-4B` adiada**, e proibição de novas campanhas investigativas de `B4-A01`.

### 7.1 Seis recortes originais excepcionados da `B5.4`

Exceção preservada estritamente para os seis recortes documentados da `B5.4` (`5db7e5f90dd630646c500de7a553098d9b0892ac`, relatório [R_03B_B5_4_desempenho_CA.md](testing/R_03B_B5_4_desempenho_CA.md)) e reverificados na `B4-A01` (`72ced254fa98c3d8e4a9250966182d5a5bbe91b4`, [R_03B_B4_A01_verificacao_focal_final.md](testing/R_03B_B4_A01_verificacao_focal_final.md)), mantendo sempre `0` quadros `> 100 ms`:

| Recorte excepcionado | Resolução | `p95` `B4-R2.5` histórico (ms) | `p95` `B5.4` histórico (ms) | `p95` Braço B (`B5.4-R1` em `B4-A01`) (ms) |
| --- | --- | ---: | ---: | ---: |
| `D2-P01_H0` | `1280×720` | `14,254` | `19,058` | `14,496` |
| `D2-P01_H0` | `1920×1080` | `35,267` | `29,422` | `19,057` |
| `D2-P01_H1024` | `1280×720` | `17,448` | `18,286` | `14,130` |
| `D2-P01_H1024` | `1920×1080` | `22,854` | `35,294` | `18,272` |
| `4_BUSHES_BATCH` | `1920×1080` | `8,454` | `19,600` | `13,058` |
| `6_TREES_KEEPING_STONE_FOOD_ACTIVE` | `1920×1080` | `17,443` | `19,687` | `16,904` |

### 7.2 `B4-S04 @ 1920×1080` sustentado e diagnóstico controlado `B4-A01.1`

- **Exceção temporária adicional (medição normativa original dependente de quadros em `B4-A01`):**
  - **`B4-S04 @ 1080p`** (metodologia original dependente de quadros, `4` pares em `B4-A01` sobre `B5.4-R1` `72ced254`): **`p95 = 17,367 ms`** (`0` quadros `> 100 ms`; máximo observado `79,797 ms`; `B4-R2.5` histórico `16,925 ms`; Braço A na mesma campanha `14,808 ms`).
- **Diagnóstico complementar controlado `B4-A01.1` (experimento temporal independente, `15` ciclos em `4,000 s` com ordem ABBA e carga `1:1`):**
  - **Braço A (`B5.4` `5db7e5f9`):** `p95 = 10,351 ms` (`2.291` quadros, `0 > 100 ms`).
  - **Braço B (`B5.4-R1` `72ced254`):** `p95 = 12,416 ms` (`2.219` quadros, `0 > 100 ms`).
  - **Carga operacional equivalente (`1:1`):** `60` ciclos, `60` autorizações, `60` cancelamentos, `124` passes do dispatcher, `8` atribuições e `244` atualizações de HUD em ambos os braços; `0` quadros acima de `100 ms`; **causalidade residual (~`1–2 ms` entre A e B na cauda e variância até `max 67,313 ms`) inconclusiva** sem telemetria de temperatura/clock da GPU.
  - **Regra normativa:** A variante controlada **`B4-A01.1` não invalida nem substitui retroativamente** a medição normativa original de `17,367 ms`.
- **Gate de revalidação obrigatório:** **`T3.9`**, ou **antes** caso haja alteração relevante no caminho de coleta comunitária.

### 7.3 Cancelamento legado `F4` (transição `P-REC-1`) e variante aprovada

- **Exceções temporárias individualizadas para o caminho legado `F4` (`B4-A01.1`, `n=20` eventos por célula em `16` processos normativos, `0` quadros `> 100 ms` e `0` discrepâncias econômicas):**

| Recorte legado `F4` (`B5.4-R1`) | `p95` observado (`B4-A01.1`) | Referência histórica `B4-A01` (`n=3`, `fb958d2`) |
| --- | ---: | ---: |
| `F4_CONFIRM_VALID_FRESH @ 720p` | **`19,189 ms`** | `21,347 ms` |
| `F4_CONFIRM_VALID_FRESH @ 1080p` | **`38,388 ms`** | `37,100 ms` |
| `F4_CONFIRM_VALID_UNCHANGED @ 720p` | **`20,007 ms`** | *(introduzido em `B4-A01.1`; Braço A `18,400 ms`)* |
| `F4_CONFIRM_VALID_UNCHANGED @ 1080p` | **`50,362 ms`** | *(introduzido em `B4-A01.1`; Braço A `28,236 ms`)* |
| `F4_PREVIEW_OPEN @ 1080p` | **`19,134 ms`** | `21,997 ms` *(Braço A `21,751 ms` em `B4-A01.1`)* |
| `F4_CLICK_DURING_REFRESH @ 1080p` | **`26,846 ms`** | `21,492 ms` |
| `F4_REFUSAL_MATERIAL_CHANGE @ 1080p` | **`17,374 ms`** | `8,473 ms` |
| `F4_RECOVERY_FOUNDER_SELECT com painel fechado @ 1080p` | **`17,620 ms`** | `17,620 ms` *(em `B4-A01`)* |

- **Variante dentro da meta (sem necessidade de exceção própria):**
  - **`F4_RECOVERY_FOUNDER_SELECT_PANEL_OPEN @ 1080p`** (painel Recuperações comprovadamente aberto em `20/20` tentativas antes da seleção em `B4-A01.1`): **`p95 = 14,617 ms`** (`0/20` quadros `> 16,7 ms`, `0 > 100 ms`) — atendeu integralmente à meta normativa.
- **Gates de revalidação obrigatórios:**
  - **`R-04B` / `R-04C`:** substituição pelo novo modelo de construção e cancelamento (`D-01` / `D-02` `R2 simples` sem transporte física em obras) e retirada controlada do caminho legado `P-REC-1` (`SiteCancellationTransaction`, `CancellationRecoveryDispatcher` de obras, `BuildingInspectorPanel` legado), exigindo conformidade com `p95 <= 16,7 ms` nas duas resoluções.
  - **`R-05A` / `R-05B`:** revalidação dos custos de interface remanescentes durante a introdução e ativação do inspetor D2.2 (`D2BuildingInspectorMonolith`) e da HUD D2.2 na `MainScene`.
- **Dívida técnica estrutural registrada para os gates pertinentes:** o instrumento diagnóstico `diag_B_f4` identificou que, enquanto houver operações acumuladas no histórico do ledger, `CarryProvenanceLedger.restore_transaction_state()` e `UnitCarryLoad.provenance_snapshot()` executam reconstruções `O(N_ops)` (no caso legado `F4_CONFIRM_VALID_FRESH`, somando-se às `3` chamadas síncronas de `SiteCancellationTransaction.prepare()`). Mesmo após a retirada do caminho legado de obras em `R-04C`, esse custo estrutural de `CarryProvenanceLedger.restore_transaction_state()` e `provenance_snapshot()` deve ser considerado nos gates pertinentes (`R-04B`/`R-04C`, `T3.7`, `T3.9`) caso permaneça relevante na coleta e entrega seletiva.

### 7.4 Limitações metodológicas e erratas preservadas (`B4-A01` e `B4-A01.1`)

1. **Erratas da auditoria Codex sobre `B4-A01` (sem alterar documentos históricos):** o diff real de `src/ui/building_inspector_panel.gd` entre `5db7e5f9` e `72ced254` é `+51 / -9` linhas; `4_BUSHES_BATCH @ 1920×1080` variou de `6,972 ms` (`A`) para `13,058 ms` (`B`, dentro da meta); em `--resolution 1280x720`, `window_size`/`root_size` operam em `[1280, 720]` enquanto `logical_visible_rect` reporta `[1920.0, 1080.0]` por `window/stretch/mode="canvas_items"` em `project.godot`.
2. **Limitações metodológicas registradas da `B4-A01.1`:**
   - **Descartes e excesso de tentativas em `F4`:** das `33` execuções da campanha (`8` `S04`, `2` diagnósticas e `23` tentativas `F4` normativas), houve **`7` descartes (`rc=2`, zero JSON produzido)** antes de atingir os `16` processos normativos `F4` aceitos (arquivados em `04_f4_complementar/discarded/`). Nenhum processo concluído com `rc=0` foi reexecutado.
   - **Variante externa dedicada em `1080p`:** os `8` processos `F4` normativos e o diagnóstico em `1920×1080` usaram a variante `f4_complementar_bench_1080p.gd` (ajustando apenas sequência inicial pré-medição de `LeaderA`/`LeaderB`, fallback não medido e espera de quiescência pré-Fase B, com carga econômica/UI idêntica ao instrumento `f4_complementar_bench.gd` de `720p`).
   - **Amostragem restaurada e telemetria térmica/GPU:** os `20` eventos por célula em `F4` correspondem a `4` processos × `5` repetições com estado restaurado idêntico; a plataforma Windows/WMI não disponibilizou temperatura nem frequência dinâmica efetiva da GPU Intel UHD Graphics 620.

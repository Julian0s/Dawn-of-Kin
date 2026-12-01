# Dawn of Kin — Consolidação Documental Final da `R-03B`

> - **Status Consolidado:** **`HOMOLOGADO DEFINITIVAMENTE` (`8e7d00a0b28dd007897d4738e1760ea08297ccf1`) · `INTEGRADO À DEVELOP` (fast-forward sobre `94c718024359dc7ff8360949313969b3ceaf9776`) · `VALIDADO PÓS-INTEGRAÇÃO` · `PUBLICADO` · `ENCERRADO` · `R-03C PLANEJADA — NÃO AUTORIZADA`**
> - **Data de Referência:** `01/12/2026`
> - **Branch Histórica da Candidata (preservada):** `feat/r-03b-founding-house-control-mode` (`8e7d00a0b28dd007897d4738e1760ea08297ccf1`; validação integral final `116/116` suítes, `905/905` testes, `42.359` asserções, `validate.ps1` `0/0` em `244` scripts, smoke `29/29` em `headless`/`720p`/`1080p`; worktree `C:\Projetos\Dawn_of_Kin_wt_r_03b` encerrado)

Este documento consolida de forma única e rastreável todo o ciclo da **`R-03B — Casa Fundadora, ControlMode e Contrato D-05 R2`**, reconciliando os documentos normativos vigentes, o contrato final homologado, as exceções temporárias de desempenho individualizadas com seus gates de revalidação e a retirada controlada dos instrumentos temporários. Os relatórios históricos de etapa em [docs/testing/](../testing/) permanecem preservados integralmente como registros de suas respectivas candidatas.

---

## 1. Estado Real Verificado e Homologações Registradas (`01/12/2026`)

| Elemento / Marco | Status Oficial | Referência / Observação |
| --- | --- | --- |
| **`R-03A` (base de partida)** | **`HOMOLOGADO DEFINITIVAMENTE` / `INTEGRADO À DEVELOP` / `ENCERRADO`** | `develop` @ `94c718024359dc7ff8360949313969b3ceaf9776` (`46ed25a` / técnico `7c77e49`). |
| **`B5.4-R1` (`HB5-A01`)** | **`HOMOLOGADO DEFINITIVAMENTE`** / `HB5-A01` **`ENCERRADO`** | Executável `72ced254fa98c3d8e4a9250966182d5a5bbe91b4`, registro `a2ac8cfe64ac9bd29950de610fd2a20aacc6739f`. |
| **Aceite humano `HB5`** | **`HOMOLOGADO`** | **`8/8` cenários** e **`78/78` verificações finais** aprovadas pelo proprietário (`HB5-01`–`06` sobre `5db7e5f9`; `HB5-07 R1` e `HB5-08` sobre `72ced254`). |
| **Investigação `B4-A01.1`** | **Aceita com ressalvas metodológicas** | Evidências externas em `evidencias/R-03B/B4_A01_1_INVESTIGACAO_COMPLEMENTAR` (`MANIFEST_SHA256.txt` com `141` entradas). |
| **`B4-A01` e exceções temporárias** | **`ENCERRADO` (condicionado aos gates)** | Encerrado formalmente pelo proprietário mediante aprovação das exceções individualizadas (§4) e respectivos gates de revalidação em [KNOWN_ISSUES.md](../KNOWN_ISSUES.md) §7. Não representa aprovação irrestrita do orçamento. |
| **Retirada de instrumentos temporários** | **`HOMOLOGADO DEFINITIVAMENTE`** | Commit `3af25ebee44860f277437b5c6915ca135a438dd9` (retirada de `-EnableTestPauseKey`/`--b4-test-pause-hotkey` e `-PostMoveWaitSec`/`--experimental-post-move-wait-sec`). |
| **`OPT-1` a `OPT-4A`** | **`PRESERVADAS`** | Coalescência de flush, cache efêmero estrutural, indexação ativa em `CommunityWorkBoard` e busca única por fonte na HUD. |
| **`OPT-4B`** | **`ADIADA`** | Custo de aproximação duplicada na seleção/HUD preservado sem intervenção nesta etapa. |
| **`R-03B` (global)** | **`NÃO HOMOLOGADA INTEGRALMENTE` / `NÃO INTEGRADA À DEVELOP`** | Aguardando auditoria/homologação desta consolidação documental, **validação integral final** e **homologação integral** antes de qualquer integração à `develop`. |
| **`R-03C` (atribuição manual)** | **`PLANEJADA — BLOQUEADA`** | Permanece bloqueada até o encerramento completo da `R-03B`. |

---

## 2. Cadeia Linear e Contabilização Fiel de Evidências de Testes

Todas as entregas da `R-03B` evoluíram linearmente sobre `develop @ 94c718024359dc7ff8360949313969b3ceaf9776` em `feat/r-03b-founding-house-control-mode`. Os totais abaixo pertencem estritamente a cada SHA de origem; **reexecuções proporcionais posteriores não são somadas como novos testes únicos**:

| Subetapa | SHA(s) | Síntese e Evidência de Validação | Relatório de Origem |
| --- | --- | --- | --- |
| **`B0` → `B0-R1` → `B0-R2`** | `e502490` → `2cc8fbc` → `30b7915` | Arquitetura da Casa Fundadora, `ControlMode`, deliberações `B0-Q01`–`B0-Q07` e fechamento focal `F01`–`F04`. | [Plano B0](R_03B_B0_founding_house_control_mode_PLAN.md) · [B0-R2](../testing/R_03B_B0_R2_focal_contract_closure_candidate_report.md) |
| **`B1` → `B1-R1`** | `1ad8ac3` → `01ad509` | Metadados (`CharacterDefinition`), `UnitControlPermissions`, `OrderOrigin`, `DispatchLease` (`F01`), `issue_recovery_order` (`F02`), filtragem `B0-Q02 A`, `Worker3`/`Worker4` = `COMMUNITY` (`B0-Q03 B`). | [B1-R1](../testing/R_03B_B1_R1_focal_authority_and_coverage_candidate_report.md) |
| **`B2` → `B2-R1` → `B2-R2` → `B2-R3`** | `4c13db7`..`4801a6d` | `UnitControlState`, protocolo `F03` de 2 eventos e causa comprometida, teardown controlado. | [B2-R3](../testing/R_03B_B2_R3_terminal_teardown_failure_guard_candidate_report.md) |
| **`B3` → `B3-R1`** | `6bf2703` → `dd3bd43` | Espera pós-`MoveOrder` pausável (`D-05`), `T1c`, correlação de encerramento e retorno à mesma tarefa (`B0-Q05 B`). | [B3-R1](../testing/R_03B_B3_R1_focal_event_correlation_and_d03_coverage_candidate_report.md) |
| **`B4` + `OPT-1`–`OPT-4A` + `B4-R2.5`** | `2aa57cb`..`87d27be` | Em `9b30206`: **`114` suítes, `841/841` testes únicos, `40.389` asserções**, `242` scripts (`0/0`), smoke `26/26`. Protocolo humano histórico `HB-01`–`04` aprovados, **`HB-05` (`3/8/15 s`) rejeitado** (motivando `D-05 R2`), `HB-06`–`08` suspensos. | [R2.5](../testing/R_03B_B4_R2_5_relatorio_consolidacao.md) · [HB histórico](../testing/R_03B_B4_R2_5_protocolo_aceite_humano.md) |
| **`B5.0` → `B5.1` → `B5.1-R1` → `B5.2` → `B5.3`** | `d792c46`..`8bb7fb8` | Planejamento homologado da `D-05 R2`, núcleo individual desligado por padrão, correção `Q04` (`PERSONAL_DELIVERY = 5` em `b323368`), 24 provas adversariais `ADV-01`–`24` (`efb5faa`) e card transitório `Retorno automático` na `MainScene` (`8bb7fb8`). | [Plano B5.0](R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md) · [B5.1](R_03B_B5_1_D05_R2_authority_and_continuity.md) · [B5.1-R1](../testing/R_03B_B5_1_R1_Q04_delivery_continuity_candidate_report.md) · [B5.2](../testing/R_03B_B5_2_D05_R2_adversarial_economic_authority_candidate_report.md) · [B5.3](../testing/R_03B_B5_3_D05_R2_individual_return_ui_candidate_report.md) |
| **`B5.4`** | `5db7e5f` / `7b23ab3` | Regressão segmentada integral em `5db7e5f`: **`116/116` suítes únicas, `901/901` testes únicos, `42.308` asserções** (`86/86` lotes, `0` falhas/omissões/duplicatas), `244` scripts (`0/0`), smoke `29/29` (`headless`/`720p`/`1080p`) + ajuste de altura do inspetor em `720p`. | [B5.4](../testing/R_03B_B5_4_D05_R2_integral_consolidation_candidate_report.md) · [B5.4 CA](../testing/R_03B_B5_4_desempenho_CA.md) · [HB5](../testing/R_03B_B5_4_protocolo_aceite_humano_HB5.md) |
| **`B5.4-R1`** | `72ced25` / `a2ac8cf` | Correção `HB5-A01` em [building_inspector_panel.gd](../../src/ui/building_inspector_panel.gd) (`+51/-9` linhas) + `4` novos testes permanentes em [test_t3_6_4_cancellation_ui.gd](../../tests/integration/test_t3_6_4_cancellation_ui.gd) (`+146` linhas). Regressão focal de `60` suítes (`54` lotes, `471/471` testes, `26.080` asserções; `12/12` no inspetor), `244` scripts (`0/0`), smoke `29/29`. **Homologada definitivamente.** | [B5.4-R1](../testing/R_03B_B5_4_R1_HB5_A01_active_construction_cancellation_report.md) |
| **`B4-A01` & `B4-A01.1`** | `fb958d2` + arquivo externo | `72` processos em CA em `B4-A01` + `26` aceitos (`33` tentativas, `7` descartes `rc=2` sem JSON) em `B4-A01.1`; `0` quadros `> 100 ms`; `B4-A01` encerrado pelo proprietário com exceções e gates. | [B4-A01](../testing/R_03B_B4_A01_verificacao_focal_final.md) · [B4-A01.1](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B4_A01_1_INVESTIGACAO_COMPLEMENTAR/06_relatorio/R_03B_B4_A01_1_investigacao_complementar.md>) |
| **Limpeza de instrumentos** | `3af25eb` | Retirada cirúrgica (`src/main/main.gd` `-80`, `tools/run_game.ps1` `-23`); validação proporcional em **`11` suítes permanentes existentes (`143/143` testes, `3.964` asserções)** *(reexecução proporcional, não novos testes únicos)*, **`244` scripts validados (`0/0`)** e smoke `1280×720` (`ExitCode=0`). **Homologada definitivamente.** | [Inventário externo](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/RETIRADA_INSTRUMENTOS_TEMPORARIOS/02_inventario_e_diff/inventario_classificacao.md>) |

---

## 3. Consolidação do Contrato `D-05 R2` e Reconciliação de `Q04`

### 3.1 Regras Normativas Consolidadas (`DECIDIDO` / `IMPLEMENTADO` na candidata `3af25eb`)

1. **Controle individual dos integrantes aptos da Casa Fundadora (`D-04`, `DEC-04`, `DEC-07`):** pertencem à Casa Fundadora os 2 protagonistas originais (`ORIGINAL_FOUNDER`), descendentes diretos (`DIRECT_DESCENDANT`) e cônjuges externos (`EXTERNAL_SPOUSE`). A proteção contra morte definitiva permanece exclusiva de `ORIGINAL_FOUNDER` (`is_original_founder()`). Crianças fundadoras (`CHILD`) aceitam apenas tarefas leves/seguras compatíveis; bebês (`BABY`) são bloqueados de seleção, controle e recuperação.
2. **Retorno automático inicialmente desligado:** cada membro apto da Casa Fundadora inicia com a preferência individual **`Retorno automático` desligada (`false`)**, no painel singular (`SelectedUnitPanel`) com rótulos discretos e sem cronômetro regressivo (`B0-Q07 A` / `B0-A05`).
3. **Independência das preferências individuais (`Q07 A`):** a preferência reside na instância de `Unit`/`UnitControlState` (nunca compartilhada pelo `CharacterDefinition` entre unidades).
4. **Continuidade autorizada do trabalho existente (`Q01 B`, `Q02 A`, `Q03 B`):**
   - Desligar durante trabalho em curso **jamais** cancela ordem, reserva, corte ou custódia (a proposta antiga de interrupção por desligar permanece **REVOGADA**).
   - **Coleta comunitária ou coleta pessoal (`Q01 B` / `Q03 B`):** instala contexto válido para a **mesma categoria na região** (incluindo outros grupos autorizados e após esgotamento natural ou falta transitória de vaga); cancelar explicitamente todo o trabalho restante da categoria encerra o contexto.
   - **Construção (`Q02 A`):** ordem de construção mantém suprimento, transporte, montagem e devolução do canteiro atual; nova obra exige nova ordem pessoal.
   - **Ligar no ócio:** torna a unidade imediatamente elegível ao despacho comunitário válido, sem espera artificial.
5. **Prioridade absoluta das ordens pessoais:** ordens pessoais elegíveis da Casa Fundadora substituem trabalho comunitário preservando mochila, lotes, pesos, origem, região e liberando vaga (`D0-A04`).
6. **Espera de `10,0 s` de simulação após chegada de movimento pessoal elegível (`D-05 R2`, `B0-Q04 A`, `B0-Q05 B`, `Q06 A`):**
   - Após `MoveOrder` pessoal concluir com **`SUCCEEDED`**, se a preferência estiver **ligada** (`true`), inicia-se espera pausável (`Timer` lazy `PROCESS_MODE_PAUSABLE`) de **`10,0 s` de simulação** (com retorno permitido inclusive à mesma tarefa ainda elegível — `B0-Q05 B`).
   - Se a preferência estiver **desligada** (`false`), não há espera e o fundador permanece no destino (sem continuidade criada pelo movimento).
   - `MoveOrder` realmente iniciado que conclui com `FAILED`/parcial/`CANCELLED` (`Q06 A`) **não** inicia espera: libera para trabalho elegível se ligado ou mantém retenção se desligado; recusas ou falhas anteriores ao início efetivo preservam o contexto anterior válido.
7. **Autonomia e inspeção somente leitura dos moradores comuns (`B0-Q01 A`, `B0-Q02 A`, `B0-Q03 B`):** moradores comuns (`COMMUNITY`, incluindo `Worker3`/`Worker4` transitórios) atuam pelo trabalho comunitário autônomo, aceitam seleção apenas para inspeção somente leitura, são filtrados antes de planejamento/comandos em seleções mistas e nunca expõem interruptor de retorno automático nem recebem ordens pessoais.
8. **Autoridade regional e `F01`:** despacho comunitário via `CommunityWorkBoard.DispatchLease` valida as 10 condições estruturais/regionais/revisão/token de corte no ponto de instalação em `Unit` e lê a política individual ao vivo fora do cache estrutural `OPT-2`.
9. **Custódia, proveniência e recuperações `T1a`, `T1b`, `T1c` (`F02`, `Q05 A`) + `entry.manual`:**
   - **`T1a`:** fundador retido com retorno desligado recusa nova recuperação automática ociosa (`Q05 A`), preservando recuperação já em curso e integridade dos registros de custódia.
   - **`T1b`:** substituição de `ConstructOrder` do **exato canteiro cancelado** (`record.site_id`) prossegue mesmo com retorno desligado, com revisão e domínio verificados.
   - **`T1c`:** admissão explícita legítima via `CancellationRecoveryDispatcher.assign()` (`explicit == true`) continua permitida durante espera ou retenção sem alterar a preferência individual.
   - **Preservação de `entry.manual`:** interrupção pessoal durante recuperação preserva integralmente a carga e grava `entry.manual = true`, impedindo reatribuição automática até admissão explícita válida.
10. **Protocolo de encerramento e correlação (`F03`):** `_transition_seq` separado de `_order_revision`, pré-checagem `can_cancel_now()`, publicação única de `order_finished` e `order_interruption_cause_committed` (com `InterruptionCause.PERSONAL_DELIVERY = 5`).

### 3.2 Resolução Expressa da Divergência Histórica de Nomenclatura de `Q04`

Nos documentos da `R-03B`, ocorreram duas referências que exigem registro normativo inequívoco para evitar leitura conflitante:

1. **`B0-Q04 A` (fase `B0`):** refere-se à deliberação inicial sobre falha/cancelamento de `MoveOrder` pessoal (regra preservada de `D-05` somente após `MoveOrder` `SUCCEEDED`).
2. **`Q04` da revisão `D-05 R2` (fase `B5`):** na proposta preliminar [R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md](R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md) §10 (`Q2`), havia sido aventado encerrar a atividade anterior na entrega pessoal. Na deliberação seguinte do proprietário, a decisão correspondente sobre entrega pessoal chegou a ser rotulada como **`Q04 A`** em determinados materiais, enquanto os documentos técnicos de implementação e auditoria ([B5.1](R_03B_B5_1_D05_R2_authority_and_continuity.md), [B5.1-R1](../testing/R_03B_B5_1_R1_Q04_delivery_continuity_candidate_report.md) e [B5.4](../testing/R_03B_B5_4_D05_R2_integral_consolidation_candidate_report.md)) a registraram como **`Q04 B`**.

**Regra normativa consolidada (prevalecente em código, testes e documentação):** independentemente do rótulo alfabético histórico (`Q04 A` em material preliminar vs `Q04 B` nos documentos técnicos), **a entrega pessoal (`DeliverToCampOrder`, classificada por `InterruptionCause.PERSONAL_DELIVERY = 5`) preserva um contexto produtivo válido quando já existente (sem gravar exclusão em `excluded_unit_ids`), mas não cria um contexto produtivo novo quando inexistente**. A proposta descartada de `B5.0 §10 Q2` permanece explicitamente **`SUBSTITUÍDA`**.

---

## 4. Exceções de Desempenho, Diagnósticos e Gates de Revalidação

Permanecem **integralmente vigentes** para o projeto: meta geral de **$p95 \le 16,7\text{ ms}$** (Intel UHD Graphics 620, `1920×1080`, `gl_compatibility`, tomada CA), **zero quadros acima de `100 ms`**, conservação econômica sem discrepâncias (`D0-A04`), atomicidade, rollback e guardas transacionais, e proibição de novas campanhas investigativas de `B4-A01`. O encerramento condicionado de `B4-A01` **não** autoriza regressões genéricas fora das exceções delimitadas abaixo.

O detalhamento integral das subseções `6.1`–`6.4` (os **6 recortes originais** da `B5.4`, **`B4-S04 @ 1080p`** e o diagnóstico temporal **`B4-A01.1`**, os **8 recortes legados `F4`**, a variante aprovada `F4_RECOVERY_FOUNDER_SELECT_PANEL_OPEN @ 1080p`, a dívida técnica estrutural `O(N_ops)` de `CarryProvenanceLedger.restore_transaction_state()` e `provenance_snapshot()`, as erratas da auditoria Codex de `B4-A01`, as limitações metodológicas de `B4-A01.1` e os gates em **`R-04B`/`R-04C`**, **`R-05A`/`R-05B`** e **`T3.9`**) está normatizado em **[docs/KNOWN_ISSUES.md §7](../KNOWN_ISSUES.md#7-exceções-temporárias-individualizadas-de-desempenho-diagnósticos-e-gates-de-revalidação-da-r-03b-b54-b4-a01-e-b4-a011)**.

---

## 5. Retirada Controlada de Instrumentos Temporários (`3af25eb`)

Homologada definitivamente pelo proprietário:
- **Retirados:** atalho experimental de pausa pela tecla `P` (`_B4TestPauseHotkeyHandler`, `_b4_test_pause_*`), `--b4-test-pause-hotkey`, `-EnableTestPauseKey`, `--experimental-post-move-wait-sec` (`_apply_experimental_cli_overrides()`) e `-PostMoveWaitSec` em [main.gd](../../src/main/main.gd) (`-80` linhas) e [run_game.ps1](../../tools/run_game.ps1) (`-23` linhas), com `0` ocorrências residuais em `src/`, `tools/`, `tests/`, `levels/` e `data/`.
- **Preservados:** `D2SimulationPauseController` (pausa cooperativa real da simulação), APIs permanentes utilizadas pelos testes (`experimental_personal_post_move_wait_sec`, `_applying_experimental_wait`, `set_experimental_personal_post_move_wait_sec()`, `Unit.personal_post_move_wait_sec` com padrão `10,0 s`), contadores permanentes de desempenho (`CommunityTaskDispatcher`, `CommunityWorkBoard`, `CommunitySelectionActionsHud`, `SelectedUnitPanel`), teardown controlado, `TemporaryTestWorkersController` (`F8` / `Worker3`–`Worker4`), suítes permanentes e arquivos históricos externos.
- **Validação proporcional registrada sobre `3af25eb`:** `11` suítes diretamente afetadas com **`143/143` testes aprovados** e **`3.964` asserções** *(reexecução proporcional, sem contar como novos testes únicos)*, **`244` scripts validados** por `validate.ps1` com `0` erros e `0` avisos, e boot em janela `1280×720` (`ExitCode=0`).

---

## 6. Direção Futura Preservada (`P-REC-1`–`P-REC-4`, Construção Comunitária e `D2.2`)

- **`P-REC-1` a `P-REC-4`** e o contrato de evolução linear permanecem integralmente preservados.
- **Diretrizes previamente aprovadas para a construção comunitária (`R-04A`–`R-04C`):**
  - Seleção individual de canteiros por **clique esquerdo**.
  - Seleção múltipla por **`Shift+clique`** e **`Shift+arraste`**.
  - **Seleção heterogênea** de fontes naturais e canteiros.
  - **Ação contextual de construção comunitária na HUD inferior**.
  - **Preservação integral da autoridade e dos controles pessoais da Casa Fundadora.**
  - **Questão explicitamente `ABERTO`:** permanece aberta (sem decisão tomada nesta etapa) a escolha entre **autorização automática da construção no momento da colocação** vs **autorização explícita posterior pelo jogador**.
- **Sequência `R-04A` → `R-04B` → `R-04C`:** débito imediato atômico (`D-01`), montagem direta, reembolso `R2 simples` com arredondamento `floor` (`D-02`, sem `η = 0,50`) preservando exposição, e retirada controlada do caminho legado (`D2`/`D3`/`DEC-11B`/custódia de obra) **somente em `R-04C` após homologação de `R-04B`**.
- **Design System `D2.2` — Marcos de Pedra e Eclipse:** identidade visual vigente e protegida (`use_d2_2_hud = false` na `MainScene` até `R-05B`); proibido redesign ou alteração de identidade sem aprovação expressa.
- **Desacoplamento arquitetural:** preservada a separação estrita entre interface, seleção, ordens, tarefas, autoridade, economia e persistência.

---

## 7. Sequência Obrigatória de Governança Remanescente

1. **Consolidação documental** *(este incremento)*
2. **Auditoria independente e homologação documental**
3. **Validação integral final** *(regressão segmentada completa sobre a base consolidada, exclusivamente quando autorizada)*
4. **Homologação integral da `R-03B`**
5. **Integração controlada à `develop` mediante autorização expressa** *(fast-forward estrito preservando ancestralidade linear)*
6. **Validação pós-integração e encerramento** *(incluindo eventual encerramento do worktree temporário `C:\Projetos\Dawn_of_Kin_wt_r_03b`)*
7. **Eventual autorização de `R-03C`** *(atualmente estritamente **`BLOQUEADA`**)*

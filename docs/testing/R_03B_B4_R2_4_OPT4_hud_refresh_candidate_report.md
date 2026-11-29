# Dawn of Kin — R-03B B4-R2.4 / OPT-4

**29/11/2026 · CANDIDATA TÉCNICA B4-R2.4 / OPT-4 — AGUARDANDO AUDITORIA INDEPENDENTE.**

## Referências e escopo

| Referência | SHA |
| --- | --- |
| Base OPT-3 R1 homologada | `df6d66ca6c96148c780c2934b76ac2d400e1eb13` |
| Executável A, OPT-3 R1 | `9795f2e7bfec66a8ea884538cccd3ee4ffadf49a` |
| Executável B, OPT-4A | `86058e1c3354051eb1054cfcddecd94d46726ed2` |
| `develop` | `94c718024359dc7ff8360949313969b3ceaf9776` |
| `main` | `25e0a20f1d6a2f10a9e059afe69759fbe263db4a` |

Repositório `Julian0s/Dawn-of-Kin`. Branch de revisão `feat/r-03b-founding-house-control-mode`. Worktree de execução `C:\Projetos\Dawn_of_Kin_wt_r_03b`. O relatório é o único arquivo alterado em relação ao commit executável B. O SHA do commit documental e a confirmação do remoto constam no recibo de publicação externo.

O preflight confirmou a cadeia B4 → OPT-1 → OPT-2 R1 → OPT-3 R1, a equivalência executável entre `9795f2e7` e `df6d66c`, a igualdade das referências Git locais e remotas e a integridade das 521 entradas dos oito manifestos históricos. O manifesto OPT-3 R1 tinha 43 entradas e SHA-256 `C2E4073E0FF0364DC88061460E47CF1071545B9D04E0EE5CAF323EF00B3B079D`.

## Implementação e validade

- [CommunityWorkBoard](../../src/rts/community_work_board.gd) resolve uma tarefa ativa por fonte selecionada para obter os totais autorizado, bloqueado e cancelável. O predicado compartilhado exige tarefa ativa, categoria e região correspondentes. A leitura do HUD também verifica o domínio da fonte. A consulta efetiva de cancelamento conserva validação do domínio, descarte de duplicatas e resolução viva da tarefa antes do pedido de cancelamento.
- [CommunitySelectionActionsHud](../../src/ui/community_selection_actions_hud.gd) deriva o estado visual e a quantidade do selo a partir dessa única leitura por fonte. As fontes vêm da seleção deduplicada. O HUD continua usando os batches síncronos de autorização, cancelamento e despacho existentes. O clique revalida a seleção ao usar o selo. Cada refresh lê novamente o estado vivo.
- [Suíte OPT-4](../../tests/integration/test_r_03b_b4_r2_4_opt4_hud_refresh.gd) e seu `.gd.uid` registram a redução determinística, limites de domínio, reautorização, reentrância e `D2-P01` em `H=0` e `H=1024`.

**OPT-4B ficou sem implementação.** Em `_dispatch_group_tasks()`, a avaliação usa o navegador do Dispatcher e a ocupação logo antes de escolher o par. O pedido passa por revalidação de autoridade, lease e admissão na Unit. A ordem pode usar o navegador já instalado na Unit. Ela resgata a ocupação atual depois de adquirir a reserva da fonte e calcula a aproximação no ponto em que a posição será usada. A revisão do navegador sozinha não cobre alterações de posição, geometria da fonte e destinos reservados dos outros agentes. A reutilização teria de transportar e validar todas essas dependências até a ordem, além de preservar o caminho de fallback, os bloqueadores pendentes e a reconsulta de movimento em `UnitMovement.begin_move_to()`. O perfil confirmou a oportunidade no cenário medido. A igualdade observada ali não prova validade sob callbacks ou invalidação de domínio.

A navegação, seus raios, amostras, retries e replanning continuam usando o fluxo existente. A intervenção afeta a projeção visual de tarefas selecionadas e não modifica a autoridade da Unit, `DispatchLease`, `CutAuthorization` ou o protocolo B2-R2 de dois eventos com causa definitiva imutável.

## Perfil focal pós-OPT-3

`D2-P01: 6_TREES_KEEPING_STONE_FOOD_ACTIVE`, três execuções por histórico e por braço, Godot headless com `--fixed-fps 60`. Instrumentação aplicada somente a snapshots de archive. Contagens idênticas por execução em ambos os históricos.

| Trabalho por cancelamento | A | B |
| --- | ---: | ---: |
| Buscas de tarefa ativa por fonte, evento inteiro | 56 | 40 |
| Refreshes efetivos do HUD | 2 | 2 |
| Aplicações de estado de categoria | 6 | 6 |
| Sincronizações de seleção no evento | 0 | 0 |
| Sincronizações e remoções de marcadores | 2 + 6 | 2 + 6 |
| Feedbacks do Dispatcher / pedidos ao apresentador / chamadas de apresentação | 2 / 3 / 3 | 2 / 3 / 3 |
| Cálculos de aproximação / coletas de ocupação | 4 / 4 | 4 / 4 |
| Cálculos repetidos para o mesmo par | 2 | 2 |
| Consultas de caminho / projeções explícitas do NavigationServer | 14 / 40 | 14 / 40 |
| Flushes / atribuições | 1 / 2 | 1 / 2 |

A alteração elimina 16 buscas no evento, **28,6%** do total. O mesmo cancelamento preservou 14 fontes selecionadas, oito tarefas ativas de pedra e alimento e os mesmos pares e destinos para os dois fundadores. O feedback de cancelamento seguido pelos avisos dos fundadores apareceu na mesma sequência de chamadas ao componente visual. As três chamadas podem compartilhar o mesmo quadro. O perfil não mede três mensagens expostas separadamente ao jogador.

Os tempos instrumentados são inclusivos e não aditivos. Em `H=1024`, as medianas A → B foram HUD **878 → 812 µs**, aproximação **929 → 870 µs**, ocupação **27 → 26 µs** e Dispatcher **3.630 → 3.479 µs**. Em `H=0`, a variação ocorreu também em subsistemas com contagens idênticas. As amostras e medianas completas, incluindo feedback e marcadores, estão em `01_residual/summary.json`. A contagem do NavigationServer cobre as chamadas explícitas interceptadas em `WorldNavigation`.

## RED, GREEN e critérios funcionais

| Critério | Evidência |
| --- | --- |
| OPT4-T01 | RED genuíno, três buscas esperadas e seis observadas. GREEN, três buscas e um refresh no batch. |
| OPT4-T02 | Projeção síncrona de contagens, visibilidade, selos e estados. Caso adversarial com regiões divergentes na fonte e na tarefa. |
| OPT4-T03–T05 | OPT-4 T02/T17 e suíte histórica D2. Cancelamento seletivo, outras categorias ativas, feedback, seleção, marcadores bloqueados, reautorizados e encerrados. |
| OPT4-T06 | Atualização reentrante, unbind dentro do batch e reconfiguração em OPT-4 T06. Teardown durante dispatch na suíte D4-R2. |
| OPT4-T07 | Comparação visual automatizada em ambas as resoluções, clique real de viewport no selo e testes D2 de geometria e proteção contra clique através da interface. |
| OPT4-T08–T16 | **N/A** para otimização de navegação. Nenhum destino foi reaproveitado. A regressão focal inclui navegação, movimento e contratos de autoridade. |
| OPT4-T17 | Seis árvores canceladas, quatro pedras e quatro alimentos ativos, histórico íntegro, um flush e duas atribuições em `H=0` e `H=1024`. |
| OPT4-T18 | Conservação regional D0-A04, proveniência, OPT-1, OPT-2 e OPT-3 nas suítes acumuladas. |

O RED executou a mesma suíte antes da alteração em produção. O único teste que falhou foi T01. Os três contratos saudáveis passaram desde a base. O primeiro GREEN passou **18/18 testes em três suítes**, com 421 asserções.

## Benchmarks gráficos pareados

Godot 4.7.2 stable, Intel UHD Graphics 620, driver OpenGL 30.0.101.1339, GL Compatibility e Jolt. VSync desativado, FPS sem limite e plano Equilibrado. Os dois braços foram exportados com Git archive e importados com o mesmo procedimento de cache. A ordem A/B foi alternada por par e por bloco. Houve 76 execuções válidas. As 991 amostras de alimentação da campanha indicaram CA e as checagens de cada execução também aprovaram. O plano de energia conferido ao fim foi o mesmo do início.

O D2-P01 teve cinco pares por resolução e histórico, com duas rodadas de aquecimento e dez eventos medidos por execução. Os controles sustentados S01, S05 e S07 tiveram três pares por resolução, com três segundos de aquecimento. No S05, o harness usou o intervalo experimental de 0,35 s para observar o retorno dentro da janela e confirmou conclusão pessoal e retorno comunitário nas 12 execuções. O parâmetro da MainScene continua provisoriamente em 8 s.

Na tabela, as quatro métricas por braço são p50 / p95 / p99 / máximo em ms. O delta pareado é a mediana de p95 B − A por par, seguida pelo intervalo observado. D2-P01 mede o evento do clique até o quadro seguinte. S01, S05 e S07 medem intervalos entre quadros da janela sustentada.

| Cenário | Amostras A / B | A em ms | B em ms | Δ p95 pareado mediano e intervalo (ms) | >16,7 ms A / B | >100 ms A / B |
| --- | ---: | --- | --- | --- | ---: | ---: |
| D2-P01 H=0 720p | 50 / 50 | 13,537 / 26,427 / 48,163 / 48,163 | 13,152 / 19,657 / 24,679 / 24,679 | −1,809 [−23,484 a +3,683] | 9 / 5 | 0 / 0 |
| D2-P01 H=0 1080p | 50 / 50 | 16,297 / 21,829 / 30,846 / 30,846 | 16,227 / 18,804 / 19,067 / 19,067 | −2,337 [−12,290 a +1,549] | 19 / 17 | 0 / 0 |
| D2-P01 H=1024 720p | 50 / 50 | 13,499 / 17,346 / 19,621 / 19,621 | 13,486 / 19,255 / 20,103 / 20,103 | +1,531 [−2,690 a +3,072] | 4 / 6 | 0 / 0 |
| D2-P01 H=1024 1080p | 50 / 50 | 16,680 / 20,329 / 23,522 / 23,522 | 16,477 / 21,160 / 46,066 / 46,066 | −0,464 [−5,446 a +26,663] | 24 / 21 | 0 / 0 |
| B4-S01 720p | 2650 / 2735 | 4,327 / 6,253 / 7,465 / 17,971 | 4,164 / 6,163 / 7,445 / 8,755 | −0,036 [−0,645 a +0,336] | 1 / 0 | 0 / 0 |
| B4-S01 1080p | 1350 / 1342 | 8,695 / 12,402 / 14,213 / 17,414 | 8,707 / 12,476 / 14,545 / 16,416 | +0,016 [−0,105 a +0,411] | 1 / 0 | 0 / 0 |
| B4-S05 720p | 2556 / 2527 | 4,458 / 6,458 / 7,823 / 19,084 | 4,469 / 6,831 / 8,164 / 18,423 | +0,426 [−0,071 a +0,701] | 2 / 1 | 0 / 0 |
| B4-S05 1080p | 1346 / 1325 | 8,804 / 12,813 / 15,451 / 29,502 | 8,800 / 13,482 / 16,763 / 26,563 | +0,538 [+0,387 a +0,763] | 7 / 14 | 0 / 0 |
| B4-S07 720p | 2257 / 2266 | 4,265 / 7,031 / 10,910 / 19,534 | 4,298 / 6,748 / 10,901 / 18,668 | +0,145 [−1,333 a +0,459] | 4 / 2 | 0 / 0 |
| B4-S07 1080p | 1159 / 1186 | 8,682 / 13,546 / 16,753 / 27,636 | 8,462 / 14,123 / 19,443 / 27,551 | +0,411 [+0,020 a +1,042] | 13 / 27 | 0 / 0 |

Nos quatro blocos D2-P01, a mediana do Dispatcher por execução foi A → B de 5,683 → 5,701 ms, 6,799 → 6,867 ms, 6,142 → 5,774 ms e 6,888 → 7,197 ms, na ordem da tabela. Cada evento efetivou dois refreshes de HUD, um flush e duas atribuições. A recuperação para ≤16,7 ms ocorreu no primeiro quadro pós-evento em todas as amostras. O S01 registrou zero flushes, atribuições e refreshes na janela. Os controles ativos registraram essas contagens e os tempos de Dispatcher por janela em `04_benchmarks/run_index.jsonl`. O S07 tem gatilhos por quadro e a quantidade de ciclos pode variar com a taxa de quadros. As contagens de navegação permanecem na série instrumentada separada.

O p95 agregado de D2-P01 caiu com `H=0` em ambas as resoluções e subiu com `H=1024` em ambas. Em 1080p com histórico, um par desfavorável chegou a +26,663 ms, com pico de 46,066 ms em B. Os três pares de S05 e S07 em 1080p também tiveram delta p95 desfavorável, embora o p95 sustentado de ambos tenha ficado abaixo da meta. Nenhum recorte D2-P01 da candidata atingiu p95 ≤16,7 ms. **B4-A01 continua ABERTO.** O ganho confirmado é de trabalho redundante no HUD. As diferenças de latência não identificam uma causa para a variação de cauda.

## Validação do executável

| Verificação | Resultado desta execução |
| --- | --- |
| `validate.ps1` | 242 scripts, zero erros e avisos |
| OPT-4 | 4/4 testes, 52 asserções |
| OPT-1, OPT-2 e OPT-3 | 15/15, 21/21 e 18/18 testes, respectivamente |
| Regressão focal acumulada | 46 suítes, 374/374 testes, 16.441 asserções, zero falhas ou erros de suíte |
| Smoke `MainScene` reutilizado da OPT-3 R1 | 26/26 pontos |
| `git diff --check` e importações em `docs/design/` | Diff limpo e zero arquivos `.import` |
| Diagnósticos Godot | Zero erros, avisos e diagnósticos de vazamento nas execuções de validação |
| Comparação visual automatizada | Recortes do HUD idênticos pixel a pixel em A/B antes e depois do cancelamento nas duas resoluções |

O comparativo visual usa capturas da MainScene com clique injetado no centro do selo de madeira. O primeiro recorte de 720p usava coordenadas lógicas de 1080p. Ele foi preservado para rastreabilidade e excluído da conclusão visual. A repetição aplicou a escala da textura e verificou que a área ficou visível e dentro da imagem. Os recortes aprovados mostram selos, contagens e estados. Nas imagens de quadro inteiro a diferença ficou na área de depuração no canto superior esquerdo. A regressão inclui as hitboxes poligonais, proteção contra cliques através da interface e interação em 720p e 1080p.

A validação desta missão é **focal**. A regressão integral continua reservada para a consolidação. A homologação e o protocolo humano permanecem pendentes do proprietário.

## Pendências e evidências

**B4-A01** e **B4-A02** permanecem abertos. A consolidação mantém **B4-A03** (cobertura adversarial), **B4-A04** (instrumentação temporária), **B4-A05** (protocolo humano), **OPT1-OBS01**, **OPT1-OBS02** e **OPT2-R1-OBS04**. A ressalva da OPT-3 sobre o contador de pertencimento também permanece. Ele mede chamadas, e o custo da instrumentação deve ser considerado na consolidação. `R-03C` permanece bloqueada.

A MainScene preserva `use_provenance_economy=true`, `automatic_cancellation_recovery=true`, `use_d2_2_hud=false` e o valor provisório de 8 s para D-05. O diff executável preserva GDD v1.3, AGENTS.md, D2.2, Cláusula Pétrea e P-REC-1 a P-REC-4.

O checkout principal `C:\Projetos\Dawn of Kin` permaneceu em `develop`, com `project.godot` e `assets/Bestiario/` no estado local preexistente. O SHA-256 de `project.godot` é `AEEFDA2810DA5C4EDFA9BF5F2A47A5841F8597238C8DAB4C2E202FAF70307613`. O worktree candidato permanece ativo para a auditoria. A remoção foi limitada aos snapshots, perfis de usuário isolados e caches temporários criados nesta missão. As referências protegidas e os manifestos anteriores foram reconferidos.

Evidências em `C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B4\R2_4_OPT4\`.

| Evidência | Caminho relativo |
| --- | --- |
| Topologia, referências e verificação de hashes históricos | `00_preflight/preflight.json` |
| Perfil residual, traços, destinos e contagens | `01_residual/summary.json` e logs A/B |
| RED, GREEN e checkpoint | `02_red_green/` |
| Estática, regressão focal e smoke | `03_validation/` |
| Campanha gráfica, amostras pareadas e energia | `04_benchmarks/summary.json`, `run_index.jsonl`, `raw/` e `power_trace.jsonl` |
| Capturas finais e comparação raster | `05_visual/scaled/` |
| Estado Git e recibo de publicação | `06_git/pre_publicacao.json` e `06_git/publicacao_verificada.json` |

`MANIFEST_SHA256.txt` contém 200 arquivos verificados. SHA-256 `9D89DA9A154585D9B5373AE554C97023AFD5703359E9FE7DFEC31BC4882FB566`. O recibo da publicação é posterior ao manifesto e recebe hash independente.

**Próxima etapa autorizável** · Auditoria independente da candidata publicada na branch existente. A cadeia de integração aguarda a decisão expressa do proprietário.

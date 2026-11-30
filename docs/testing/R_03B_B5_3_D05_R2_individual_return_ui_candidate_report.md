# Dawn of Kin — R-03B B5.3 — Interface transitória de retorno automático individual

**R-03B B5.3 — CANDIDATA TÉCNICA PUBLICADA PARA AUDITORIA.**

O proprietário **homologou B5.2** em `efb5faaa99e43f4f688a8518abfadfe232fc293f`, preservou as ressalvas para a consolidação e autorizou a B5.3. A entrega inclui o interruptor individual na MainScene, a regressão focal e a evidência gráfica. A homologação anterior de B5.1/R1 e o encerramento de B5.1-A01 continuam registrados. [Relatório B5.2](R_03B_B5_2_D05_R2_adversarial_economic_authority_candidate_report.md) · [Decisões D-05 R2](../architecture/R_03B_B5_1_D05_R2_authority_and_continuity.md)

## Base e publicação

| Referência | SHA |
| --- | --- |
| Base homologada B5.2 | `efb5faaa99e43f4f688a8518abfadfe232fc293f` |
| B5.1-R1 homologada | `b323368b5eb02de02f762990c5d7e05667920403` |
| B5.1 original | `3b6544d61674800c8b13a7378bd19a90535c51b0` |
| B5.0 homologada | `d792c462dae7fe1daa5e5f9c55d1e303eca77aeb` |
| B4-R2.5 documental | `87d27be6df1ef8ff2843d80fe81f82b598aa9fd1` |
| Executável B4-R2.5 | `9b30206b49547e1581b06037f673186d5235f043` |
| `develop` | `94c718024359dc7ff8360949313969b3ceaf9776` |
| `main` | `25e0a20f1d6a2f10a9e059afe69759fbe263db4a` |
| `t1-complete` | `3dcbba9386cbbee70025b47f4254ef097688a6e1` |
| `t2-complete` | `049ba9c7714c9b90b5515ae6ac30a28830454773` |
| `t3-3-complete` | `c7947c9630c102a9d77603cac0bae68678247c95` |

A candidata usa `feat/r-03b-founding-house-control-mode` no worktree `C:/Projetos/Dawn_of_Kin_wt_r_03b`. O comprovante pós-publicação registra o SHA final, a concordância local/remota e a checagem dos arquivos preexistentes no checkout do proprietário. [Registro inicial](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/estado_inicial.txt>) · [Comprovante Git](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/publicacao_verificada.json>)

## Card transitório e ligação com o domínio

A MainScene já conecta `ResourceHud` a `SelectionManager.selection_changed`. O `SelectedUnitPanel` usa o mesmo vínculo para EMPTY, SINGLE e MULTI. O card de seleção individual mantém nome, estado operacional, linha de inspeção, carga, peso e materiais. A nova linha reaproveita a tipografia-base, as cores do `HudStyle` e o desenho existente dos painéis. Ela usa um `CheckButton` nativo com os textos “Retorno automático · Ligado” e “Retorno automático · Desligado”. O tooltip explica a chegada após movimento, a disponibilidade imediata no ócio e a preservação do trabalho atual.

A Unit é a fonte de verdade. O card usa `has_individual_work_control()`, `is_automatic_work_return_enabled()`, `set_automatic_work_return()` e `work_policy_changed`. No início do gesto, o painel registra a definição e a identidade que o receberam. Na ativação, revalida o vínculo de seleção, a unidade em árvore, a aptidão e a autoridade de entrada antes de ler e alternar a preferência viva. Um resultado recusado é projetado de novo conforme a Unit. A sincronização usa `set_pressed_no_signal()`, inclusive quando o valor já exibido pelo painel coincide com a chave de renderização.

A troca de seleção desconecta a política da unidade anterior e invalida seu callback. Remoção, perda de aptidão, alteração da definição durante o gesto, pausa e saída de foco descartam a interação pendente conforme aplicável. O estado ternário (oculto, desligado ou ligado) compõe a chave existente. A prova de mudanças consolidadas demonstra uma única atualização visual por estado efetivo. A seleção segue individual e definida pelas permissões da Unit, inclusive para unidades que compartilham o mesmo Resource de definição em fixture isolada.

O card mantém “Aguardando retorno” durante a espera e o estado operacional real durante a coleta, o transporte e a construção. Quando o fundador ocioso está com retorno desligado, “Aguardando ordens” identifica a retenção. Se houver contexto legítimo, “Pode continuar a coleta de ...” indica a categoria sem prometer uma atribuição. O formatter compartilhado e os outros modos preservam os rótulos existentes.

## Entrada, foco e pausa

A raiz de tela inteira e as áreas decorativas permanecem com `MOUSE_FILTER_IGNORE`. O interruptor é a única área sólida nova e consome os cliques esquerdo e direito localmente. A prova U04 posicionou a câmera para que o raio físico pelo controle acertasse terreno, árvore, pedra, alimento, Leader B e canteiro reais. Nenhum comando aceito ou recusado, tarefa registrada ou cancelada, seleção ou deslocamento de câmera foi emitido pelos cliques no controle. A margem do card permaneceu transparente.

A navegação Tab é nativa. A prova headless parte de um controle com foco em um SubViewport, atravessa Tab até o interruptor e o ativa por Espaço. Esc mantém a limpeza de seleção existente nessa situação e libera o foco. A interface transitória herda o processamento pausável. A prova cooperativa observou preferência, token, tempo da espera e movimento congelados sob pausa, além da retomada. Nenhum sistema de pausa, seleção, câmera ou ordens foi alterado.

## Matriz B5-U01 a U05

| ID | Resultado | Variantes verificadas |
| --- | --- | --- |
| B5-U01 | PASS | Clique real com padrão desligado. Coleta com carga positiva, transporte, descarga em callback da carga, construção com retirada reservada e recuperação T1b. Mudança durante movimento, retenção após chegada, adesão ociosa com despacho real e cancelamento da espera. As provas verificam ordem, revisão, vaga e proveniência quando aplicáveis. |
| B5-U02 | PASS | Vazio, fundador apto, bebê, morador, dois fundadores ligados/desligados/opostos, grupo misto e dois moradores. A inspeção continua disponível e a configuração segue individual. Prova de dois fundadores da MainScene e de duas unidades com o mesmo Resource de definição. |
| B5-U03 | PASS | Troca A → B entre pressionar e soltar, callback antigo, definição substituída mantendo aptidão, definição nula, unidade removida e cena encerrada com evento diferido. Estabilidade do botão após tentativa recusada, cliques rápidos, estado do domínio, renderização idempotente, zero polling e ausência de ciclos de sinal. |
| B5-U04 | PASS | Cliques reais contra seis alvos físicos no raio, entrada periférica transparente, movimento do cursor, foco nativo Tab/Espaço, Esc e pausa cooperativa com espera e movimento. Seleção, ordens, câmera e autorizações foram observadas. |
| B5-U05 | PASS | Layout exercitado nas duas resoluções, dimensões e interseções conferidas por teste e inspeção de PNG. Texto e estado reconhecíveis, card completo, caixa do interruptor integral e coexistência com aviso superior e estoque. |

As provas reutilizam as cenas, APIs e instrumentos existentes. O caso material arquiva o lote extraído, o lote em trânsito e o efeito da descarga, com ordem e revisão. O controle não altera F01/F02/F03, `PERSONAL_DELIVERY` ou as fronteiras de proteção da economia. Foram reexecutados os 45 testes da suíte B5.1/R1/B5.2, a autoridade de leases, a causa comprometida e os focais de coalescência e HUD. O diff de produção contém somente a composição e a apresentação do card transitório. A futura HUD D2.2 deverá consumir os mesmos quatro contratos da Unit e revalidar o próprio vínculo de seleção. [Evidências de entrada e carga](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/evidencias_gui.json>)

## Evidência gráfica

O instrumento externo `capture_b53.gd` abriu a MainScene real em GL Compatibility na Intel UHD 620. Os estados de preferência foram obtidos pela entrada GUI, e a espera e a coleta correspondem a ordens em execução. As duas séries usam o enquadramento padrão. Os recortes usam os pixels originais de cada card, sem redimensionamento ou retoque. A prancha foi inspecionada junto aos originais em ambas as resoluções. O overlay de depuração, quando visível, registra uma leitura incidental da captura.

| ID | Estado | 1280 × 720 | 1920 × 1080 |
| --- | --- | --- | --- |
| UI-B53-01 | Leader A com retorno desligado, ocioso e aguardando ordens | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1280x720/UI-B53-01.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1280x720/UI-B53-01.png>) | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1920x1080/UI-B53-01.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1920x1080/UI-B53-01.png>) |
| UI-B53-02 | Leader A com retorno ligado | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1280x720/UI-B53-02.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1280x720/UI-B53-02.png>) | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1920x1080/UI-B53-02.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1920x1080/UI-B53-02.png>) |
| UI-B53-03 | Leader A trabalhando com retorno desligado, com aviso superior | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1280x720/UI-B53-03.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1280x720/UI-B53-03.png>) | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1920x1080/UI-B53-03.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1920x1080/UI-B53-03.png>) |
| UI-B53-04 | Leader B com preferência ligada enquanto Leader A está desligado | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1280x720/UI-B53-04.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1280x720/UI-B53-04.png>) | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1920x1080/UI-B53-04.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1920x1080/UI-B53-04.png>) |
| UI-B53-05 | Morador selecionado com inspeção e carga | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1280x720/UI-B53-05.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1280x720/UI-B53-05.png>) | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1920x1080/UI-B53-05.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1920x1080/UI-B53-05.png>) |
| UI-B53-06 | Dois fundadores selecionados | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1280x720/UI-B53-06.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1280x720/UI-B53-06.png>) | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1920x1080/UI-B53-06.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1920x1080/UI-B53-06.png>) |
| UI-B53-07 | Seleção mista de fundador e morador | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1280x720/UI-B53-07.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1280x720/UI-B53-07.png>) | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1920x1080/UI-B53-07.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1920x1080/UI-B53-07.png>) |
| UI-B53-08 | Espera após movimento, sem contagem regressiva | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1280x720/UI-B53-08.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1280x720/UI-B53-08.png>) | [Original](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/capturas/1920x1080/UI-B53-08.png>) · [Card](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/recortes/1920x1080/UI-B53-08.png>) |

[Prancha comparativa](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/prancha_comparativa.png>) · [Índice com estados e retângulos](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/indice_capturas.json>) · [Comandos de captura](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/logs/14_capturas.json>)

## Arquivos versionados

| Arquivo | Mudança |
| --- | --- |
| [selected_unit_panel.tscn](../../src/ui/selected_unit_panel.tscn) | Acrescenta a linha interativa no card individual existente. |
| [selected_unit_panel.gd](../../src/ui/selected_unit_panel.gd) | Liga a preferência à seleção, ao evento de domínio e à chave de apresentação. |
| [resource_hud.gd](../../src/ui/resource_hud.gd) | Mantém a raiz transparente e delega aos painéis seus filtros de entrada locais. |
| [test_r_03b_b5_3_return_control_ui.gd](../../tests/integration/test_r_03b_b5_3_return_control_ui.gd) e UID associado | Matriz GUI permanente, entrada real, provas físicas e adversariais. |
| [test_t2_resource_hud.gd](../../tests/integration/test_t2_resource_hud.gd) | Mantém a prova de transparência de todo o HUD e verifica a exceção local do interruptor. |
| Este relatório | Rastreia arquitetura, testes, capturas e publicação. |

## Execuções

| Execução final | Suítes | Testes aprovados | Asserções | Exit |
| --- | ---: | ---: | ---: | ---: |
| [Matriz B5-U01–U05 e robustez da MainScene](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/logs/17_gui_final.log>) | 1 | 11 | 319 | 0 |
| [Seleção, comandos, entrada e pausa](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/logs/09_selecao_entrada_pausa.log>) | 9 | 50 | 775 | 0 |
| [HUD, HudFormatter, D-05 e OPT-4A](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/logs/15_hud_final.log>) | 6 | 19 | 854 | 0 |
| [B5.1, R1, B5.2, autoridade e OPT-1](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/logs/11_base_b51_b52.log>) | 4 | 72 | 1896 | 0 |
| **Total sem duplicação** | **20** | **152** | **3844** | **0** |

A matriz nova contém 11 testes e 319 asserções. Foram reexecutados 141 testes preexistentes. Os grupos usam o runner canônico com `--suites` e códigos de saída arquivados. [Comandos e resultados por suíte](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/resumo_focal.json>)

O RED, antes de qualquer mudança de produção, saiu 1 com três asserções e uma falha esperada. O GREEN saiu 0 com 12 asserções. A primeira tentativa GREEN funcional também foi preservada, com erro de ciclo de vida da liberação de foco na saída. As provas pareadas e as reexecuções não entram no total único. [RED](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/logs/00_red_ui.log>) · [GREEN](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/logs/02_green_ui_limpo.log>)

O `.\tools\validate.ps1` saiu 0 e concluiu importação, 244 verificações de script sem erro ou aviso e boot headless. Os três scripts tocados foram também checados diretamente. O smoke gráfico de 720p e 1080p encerrou com exit 0 nas duas resoluções. A captura foi concluída sem erros ou avisos na Godot 4.7.2 em GL Compatibility. [Validação estática](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/logs/08_validate.log>) · [Smoke](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/logs/16_smoke.json>)

O RED de entrada saiu 1 pelo controle ausente na MainScene e o GREEN pareado saiu 0 após o ajuste de ciclo de vida. As rodadas intermediárias preservam o erro de liberação de foco depois da saída de árvore, o erro de caminho do aviso no instrumento de captura e a falha de inicialização de foco da fixture headless. A correção de entrada em produção foi local ao ciclo de vida do interruptor. O teste definitivo de teclado usa o mecanismo nativo com um controle de origem da própria fixture.

## Limites e pendências

**`use_d2_2_hud=false`. B5.1-A01 ENCERRADO. B4-A01 ABERTO E BLOQUEANTE. OPT-4B ADIADA. B5.4 e R-03C BLOQUEADAS.** Permanecem a meta de p95 ≤ 16,7 ms em CA e zero quadros acima de 100 ms, as ressalvas de B4 e o instrumento de pausa do futuro roteiro HB5. A validação atual cobre apresentação, entrada e comportamento focal. O desempenho comparativo, a regressão integral e o aceite humano cabem à consolidação autorizada.

Ficam registradas as ressalvas B5.2 de B5-P03 (cônjuge e criança comum), B5-C03 (variante normativa mais ampla de `load_changed` na descarga, embora esta entrega prove um caso pela GUI), B5-C04 (variantes de montagem), B5-O05 (congestionamento e trajetos parciais), B5-O06 (alimento sob continuidade), B5-T06 (definição inválida durante espera ativa) e as demais variantes focais. A próxima etapa recomendável é a B5.4 após auditoria independente e autorização expressa, com reconciliação dos recortes pendentes, regressão segmentada e execução do protocolo gráfico e humano nos papéis definidos pelo proprietário. [Ressalvas B5.2](R_03B_B5_2_D05_R2_adversarial_economic_authority_candidate_report.md) · [Protocolo B0 §27](../architecture/R_03B_B0_founding_house_control_mode_PLAN.md#27-critérios-de-aceite-por-criticidade)

[Manifesto SHA-256](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_3_INTERFACE/MANIFEST_SHA256.txt>)

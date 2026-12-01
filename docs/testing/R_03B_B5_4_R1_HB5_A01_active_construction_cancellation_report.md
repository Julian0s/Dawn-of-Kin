# R-03B B5.4-R1 — HB5-A01 no cancelamento de construção ativa

**Classificação alta, bloqueante para o aceite humano.** A B5.4-R1 foi autorizada exclusivamente para HB5-A01. O escopo é o cancelamento legado na MainScene em transição por P-REC-1. A proposta de revisão está em `feat/r-03b-founding-house-control-mode`, no worktree `C:\Projetos\Dawn_of_Kin_wt_r_03b`.

| Referência | SHA |
| --- | --- |
| B5.4 documental e base da reprodução | `7b23ab37c7b1428900954bdaf6edacd8ce6ac480` |
| B5.4 executável da rodada humana relatada | `5db7e5f90dd630646c500de7a553098d9b0892ac` |
| B5.4-R1 executável | `72ced254fa98c3d8e4a9250966182d5a5bbe91b4` |

## Relato e disponibilidade de evidências

> Aparentemente não houve cancelamento da contrução, fica repetindo um ciclo de cancelar e confirmar cancelamento, e o líder continua indo e voltando ao canteiro trazendo mateirais.

O proprietário registrou HB5-01 a HB5-06 aprovados, oito verificações em cada cenário. HB5-07 teve dois passos aprovados, uma reprovação e cinco passos sem execução. HB5-08 foi suspenso. O total declarado é 50 aprovados, um reprovado e cinco não realizados. O proprietário aprovou 10 s para D-05 R2 e observou o restante da espera após a pausa em HB5-06 sem cronometrá-lo. A fluidez percebida foi satisfatória nos trechos jogados. Esses resultados continuam associados à B5.4.

Foram localizados os logs HB5-01 a HB5-07. O original de HB5-07 tem 178 bytes, data de 30/11/2026 às 21:42:05 (São Paulo) e SHA-256 `016D3A26A2A80F4FE64CFE2F8004F6B1A3674E08E23D6DC44F48CF78A8F2795A`. Registra somente o boot de Godot 4.7.2 e OpenGL Compatibility Intel UHD 620. O conteúdo disponível não identifica o SHA daquela partida, a sequência de cliques, uma recusa, um recibo ou a saída. HB5-06 também registra o atalho P. O diretório da sessão continha somente logs. A atribuição causal abaixo diz respeito à reprodução controlada, pois o relato original não dispõe de telemetria equivalente. [Inventário dos logs originais](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/01_preflight/hb5_logs.json>)

## Reprodução e diagnóstico

O instrumento executou a MainScene com janela real, escolheu **Construir → Abrigo Básico**, posicionou e selecionou o canteiro por clique no mundo, enviou Leader A com clique direito e clicou nos botões do inspetor. A madeira e a pedra foram extraídas, transportadas e depositadas pelos fundadores. Para encurtar apenas a preparação, o instrumento acelerou a simulação e ajustou os intervalos das fontes. A variante isolada de descarga aproximou Leader B da fonte e usou duas unidades de alimento, que ele transportou e depositou fisicamente. As fases de cancelamento usaram tempo normal e espera aferida em relógio monotônico. Leader A aderiu individualmente. Leader B recebeu uma ordem física independente de alimento. O instrumento externo registrou as projeções completas, revisões, materiais, operação, mundo, região, geração e participantes. Os REDs automatizados foram preservados com os códigos de saída e as capturas.

| RED | Delta entre prévia e plano atual | Resposta |
| --- | --- | --- |
| Transporte, 720p, 2.652 ms | Madeira saiu de trânsito para buffer e pedra de reserva para buffer. Mudaram `cargo`, `economics`, `resources`, `reserved`, revisões de canteiro, estoque, armazenamento e ledger. | Canteiro ativo, mesma ordem, zero recibo. Sonda com o plano comprovadamente antigo retornou `stale_plan`. |
| Montagem, 720p, 339 ms | Progresso de 100.002 para 616.679 μs, revisão de canteiro de 20 para 51, revisão de armazenamento de 19 para 20. Valores da prévia e carga iguais. | Mesmo retorno à tela inicial, canteiro ativo, zero recibo. Sonda retornou `stale_plan`. |
| Descarga independente, 720p, 2.757 ms | Leader B depositou alimento físico. Apenas a revisão de estoque subiu de 6 para 7 e a de armazenamento de 12 para 16. | Prévia descartada, canteiro ativo, zero recibo. Sonda retornou `stale_plan`. |
| Refresh entre pressionar e soltar, integração | A atualização já agendada ocultou e reexibiu o botão enquanto estava pressionado. O plano e o alvo continuaram válidos. | O clique não chegou à confirmação. O teste falhou sem commit. |

Na reprodução de `stale_plan`, o botão estava visível, o canteiro elegível, `prepare()` com sucesso e o inspetor exibiu a mensagem da recusa. O recibo vazio e o canteiro ativo demonstram que o commit não ocorreu. A comparação integral usada pelo coordenador é uma guarda útil contra um plano antigo, inclusive contra a mudança material de transporte. O defeito da interface era enviar a própria prévia antiga como plano de execução. A falha independente de entrada decorre da ocultação do botão durante o refresh, demonstrada por um teste que intercala o sinal do timer em um clique GUI. A reprodução de recusa obteve os mesmos sintomas relatados, inclusive continuidade da construção. Não houve perda, duplicação ou violação de custódia observada.

[RED transporte](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/02_red/run_5_transit_1280x720.log>) · [RED montagem](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/02_red/run_6_assembly_1280x720.log>) · [RED descarga independente](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/02_red/run_8_independent_1280x720.log>) · [Três REDs permanentes](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/02_red/permanent_integration_RED_02.log>)

## Alternativas e correção escolhida

| Alternativa | Avaliação |
| --- | --- |
| A — Plano fresco e equivalência estrita | Mantém a confirmação vinculada aos mesmos efeitos, identidade e custódia, com preparação nova no clique. Resolve revisões globais e progresso sem alteração de material. Escolhida dentro do inspetor. |
| B — Atualizar a prévia aberta | Necessita tratar consentimento quando números mudam entre mouse-down e mouse-up e gerenciar atualização da projeção. A atualização contínua seria desproporcional. A recusa atual com nova prévia explícita permanece para mudanças efetivas. |
| C — Estabilizar pausando | Altera simulação, input e concorrência para proteger uma operação individual. Exigiria decisão normativa do proprietário. |
| D — Proteger o botão de refresh | Corrige o segundo RED. O mesmo controle continua visível enquanto a prévia existe. Isoladamente, essa mudança não corrige `stale_plan`. |

O inspetor consome a intenção e prepara outra vez no instante da confirmação. Para a mesma operação, compara todos os campos fora dos cinco campos vivos de progresso e revisão. Isso inclui identidade e geração do canteiro, região e mundo, gerenciador, estoque e armazenamento, distribuição por recurso, resultados completos, participantes, lotes, snapshot da mochila, revisões de ordem e autoridade derivada de preparação legítima. A identidade física e a localização das pilhas, com recurso e quantidade reservada por pilha, também têm de coincidir. O avanço de progresso precisa ser monotônico. Uma alteração de revisão do canteiro com progresso igual requer nova prévia. A revisão de estoque que muda por descarga independente não autoriza efeitos distintos na obra.

O coordenador recebe o plano **fresco inteiro** e continua conferindo igualdade de snapshots na entrada e sob guarda. As validações de identidade, lotes, recibo único, reentrância, commit, rollback e publicação de sinais continuam no coordenador. Se os valores ou a custódia mudam, a interface descarta a intenção e exige abrir e confirmar outra prévia. Nenhum clique negado repete automaticamente a ação. O texto de retorno distingue a mudança dos valores ou da custódia da indisponibilidade de preparação. Saída, alvo removido e troca de seleção descartam a prova anterior.

A alteração de produção está concentrada no inspetor. A suíte de integração preservou todos os métodos e asserções anteriores, inclusive a recusa após saque, deterioração, outro alvo, conclusão ocupada, clique reentrante e replay. Foram adicionados testes para montagem, descarga independente, atualização durante um clique e **Voltar/Fechar** sem efeitos.

[Inspetor](../../src/ui/building_inspector_panel.gd) · [Coordenador transacional](../../src/economy/site_cancellation_transaction.gd) · [Testes](../../tests/integration/test_t3_6_4_cancellation_ui.gd)

## Matriz focal

| Caso | Resultado e prova |
| --- | --- |
| R1-01 | MainScene em 720p, com 10 madeiras em trânsito e Leader B em atividade, confirmou por clique após 500 ms e abriu Recuperações. Repetido em 1080p. |
| R1-02 | A prévia sem mudança foi confirmada uma vez. O teste histórico checa um commit, recibo original em replay e estoque físico preservado. |
| R1-03 | Leader B descarregou alimento físico durante a leitura. A operação usou plano fresco e cancelou sem afetar o crédito. Suite permanente e GREEN gráfico. |
| R1-04 | Em 3 s, reserva, trânsito e buffer mudaram. O clique original foi recusado sem recibo e sem interromper a obra. Uma nova prévia da montagem foi confirmada após 500 ms, com efeitos conferidos. |
| R1-05 | Montagem real avançou dentro da mesma faixa de consumo. Após 550 ms, o commit preservou a projeção que o jogador viu. |
| R1-06 | Após 5 s de montagem, passaram a existir perdas de 2 madeiras e 1 pedra. A prévia antiga não gerou recibo. O jogador automatizado abriu e confirmou nova prévia e o recibo registrou essas perdas. A conservação regional resultou em discrepância zero. |
| R1-07 | A suíte histórica comprova descarte ao trocar canteiro, remover alvo, deteriorar reserva e mudar para conclusão em processamento. Seleção real de canteiro conferida pela MainScene. |
| R1-08 | A suíte histórica comprova confirmação reentrante inerte e replay do recibo único. As provas transacionais verificam rollback e escopos protegidos. |
| R1-09 | **Voltar** e **Fechar** por GUI descartaram a prévia sem alterar estoque, reserva ou recibo. O canteiro permaneceu ativo. |
| R1-10 | Nas duas resoluções, T1b recebeu 10 madeiras com o mesmo lote reclassificado para `CANCEL_TRANSIT`. Desligar preservou ordem e revisão. A ordem de movimento manteve a mochila exata, avançou a revisão de 4 para 5 e registrou `entry.manual` na revisão 4 da recuperação. A custódia restante foi liquidada por admissão explícita na preparação de encerramento do ensaio. |
| R1-11 | Leader B preservou a ordem e a revisão durante confirmação, mudança de preferência e movimento de Leader A. Captura em 1080p mostra a coleta independente. |
| R1-12 | A prévia, os cliques, Recuperações, mochila e movimento foram exercitados em 720p e 1080p. A recuperação e o card ficaram separados. O teste de botão mantido pressionado atravessou o sinal de refresh e aprovou o clique. |

[Prévia RED](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/02_red/transit_preview.png>) · [Resposta RED](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/02_red/transit_confirmation.png>) · [Recuperações 720p](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/04_green/run_5_1280x720_transit_recovery_custody.png>) · [Ordem pessoal e coleta independente em 1080p](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/04_green/run_6_1920x1080_transit_after_manual_order.png>) · [GREEN transporte e mudança de valores](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/04_green/run_10_transit_1280x720.log>) · [GREEN perda material e conservação](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/04_green/run_12_material_assembly_1280x720.log>)

Os pilotos do instrumento preservados no arquivo externo incluíram ajustes de roteamento de ponteiro, janela de carga, revisão esperada da ordem interrompida e descarga independente antes da desmontagem técnica. As execuções listadas na matriz usam o mesmo executável final. As capturas registram estados de interface e custódia, com renderização real, e ficam fora da avaliação quantitativa de B4-A01.

## Regressão, validação e impacto computacional

A regressão selecionou e executou **60 suítes únicas em 54 lotes**, com **471/471 testes aprovados** e **26.080 asserções**. Todos os lotes terminaram sem aviso, erro ou timeout. O inspetor passou 12/12 com 207 asserções no seu lote. O validate.ps1 revisou **244 scripts**, importação e boot da MainScene, com zero erros e avisos. O smoke rodou **29/29** em cada modo, headless, 720p e 1080p. Cada execução gráfica principal encerrou com código zero. [Inventário e resultados](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/05_regressao/regressao_focal.json>) · [Estática](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/05_regressao/validate.log>) · [Smoke 720p](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/06_grafica/smoke_1280x720.log>) · [Smoke 1080p](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/06_grafica/smoke_1920x1080.log>)

A regressão usa o runner canônico e separa cada suíte de integração em seu próprio processo. O impacto é focal porque a comparação de consentimento é aplicada somente no caminho de confirmação do inspetor. Os contratos partilhados de economia, ordem, pausa, autoridade regional e persistência passam pelos caminhos originais. A seleção da regressão inclui inspeção, entrada, seleção, pausa, construção, custódia, reserva, saque, entrega seletiva, reembolso, rollback, idempotência, teardown, autoridade, proveniência, B5.1/R1, B5.2, B5.3, complementos B5.4 e OPT-1 a OPT-4A. Os 901 testes da B5.4 pertencem à entrega anterior.

A abertura guarda a identidade das pilhas reservadas. Cada clique de confirmação faz uma preparação adicional de leitura e até uma nova leitura das pilhas da reserva antes de chamar o coordenador. A operação ficou vinculada à interação. O timer existente preserva seu intervalo e não dispara nova preparação econômica durante a espera. Nas seis reproduções gráficas concluídas, a preparação amostrada levou de 780 a 2.106 μs. A entrega síncrona do evento de soltura, que inclui entrada, atualização de GUI e eventualmente commit, ficou entre 1.807 e 14.992 μs. São amostras pontuais durante a validação funcional, sem campanha A/B de frame time. O trabalho extra está limitado à confirmação.

B4-A01 permanece aberto e bloqueante. OPT-4B permanece adiada. `use_d2_2_hud=false` e os instrumentos autorizados de pausa continuam vigentes. R-03C permanece bloqueada.

## Impacto no aceite e reteste de HB5-07

HB5-01 a HB5-06 continuam aprovados conforme declaração na B5.4. HB5-05 exercitou construção, suprimento e montagem, que seguem com seus fluxos próprios. A mudança incide na confirmação de cancelamento e na apresentação do botão durante a prévia. O reteste humano focal é HB5-07, com controle de geometria do inspetor nas duas resoluções. HB5-07 continua reprovado até reteste do proprietário, e HB5-08 permanece suspenso.

### Comandos para o reteste após autorização

~~~powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
$branch = 'feat/r-03b-founding-house-control-mode'
$executavel = '72ced254fa98c3d8e4a9250966182d5a5bbe91b4'
if ((git branch --show-current) -ne $branch) { throw 'Branch incorreta.' }
if (git status --porcelain) { throw 'O worktree tem alterações.' }
$sha = git rev-parse HEAD
$remote = git ls-remote --refs origin "refs/heads/$branch"
if ($LASTEXITCODE -ne 0 -or !$remote -or ($remote -split '\s+')[0] -ne $sha) { throw 'SHA remoto divergente.' }
git merge-base --is-ancestor $executavel HEAD
if ($LASTEXITCODE -ne 0) { throw 'Executável validado ausente.' }
$delta = @(git diff --name-only $executavel HEAD)
if ($delta | Where-Object { $_ -ne 'docs/testing/R_03B_B5_4_R1_HB5_A01_active_construction_cancellation_report.md' }) {
    throw 'O checkout contém diferenças no executável validado.'
}
$sha
$res = '1280x720'
$logs = 'C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B5_4_R1_CANCELAMENTO\HB5_RETESTE_PROPRIETARIO'
New-Item -ItemType Directory -Path $logs -Force | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss_fff'
$log = Join-Path $logs "HB5-07_R1_${res}_$stamp.log"
if (Test-Path -LiteralPath $log) { throw 'O log já existe.' }
.\tools\run_game.ps1 -Resolution $res -FailOnWarnings -LogFile $log
~~~

1. Em uma nova partida, faça Leader B trabalhar em atividade independente. Reúna madeira e pedra e posicione o Abrigo Básico a alguns passos do estoque. Habilite o retorno de Leader A e envie-o ao canteiro.
2. Aguarde Leader A transportar materiais. Selecione o canteiro, abra **Cancelar construção** e leia a prévia antes de clicar em **Confirmar cancelamento**. Registre quais quantidades estão reservadas, em trânsito e no local. Se materiais mudarem durante a leitura, a confirmação deve exigir uma nova prévia. Confira os novos valores e confirme em outro intervalo com valores equivalentes.
3. Depois do commit, confirme o fim da construção, a abertura de **Recuperações** e o material na mochila ou no local. Com Leader A em recuperação e mochila positiva, desligue o retorno no card, confirme que a recuperação prossegue e emita um movimento pessoal. Confira novamente a mochila e a atividade de Leader B. Repita com `$res = '1920x1080'` em uma nova partida para verificar geometria.
4. Aprove se a confirmação legítima encerrar a obra, os materiais permanecerem rastreáveis e Leader B continuar independente. Reprove se valores efetivamente alterados forem aceitos sem nova prévia, se a confirmação insistir em voltar à tela inicial com valores estáveis, se materiais desaparecerem ou duplicarem ou se a ordem de Leader B for interrompida. Se a carga já tiver sido descarregada antes do passo 3, marque essa parte como não verificada e repita com o abrigo mais distante.
5. Preserve o log, o SHA, capturas da prévia, da recuperação, da mochila antes e depois do movimento e da atividade de Leader B. Se houver recusa, inclua as duas telas e anote o intervalo, o que mudou e a resolução. Registre o aceite no diálogo de supervisão.

## Evidências, publicação e pendências

O SHA de publicação e sua correspondência com o remoto constam do comprovante de publicação. O delta posterior ao executável validado é este relatório. A branch candidata mantém o worktree ativo. A conferência protege develop, main, as três tags históricas, o project.godot modificado pelo proprietário e o ZIP em assets/Bestiario/. O manifesto anterior foi conferido com suas 230 entradas. [Comprovante Git](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/07_publicacao/git_AfterPush.json>) · [Manifesto SHA-256](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_R1_CANCELAMENTO/MANIFEST_SHA256.txt>)

Auditoria independente e reteste do proprietário permanecem pendentes para HB5-A01. A preservação de B4-A01, HB5-08 e R-03C segue a cadeia vigente.

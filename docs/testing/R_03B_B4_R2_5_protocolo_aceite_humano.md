# Dawn of Kin — R-03B B4-R2.5 — Roteiro HB-01 a HB-08

**PENDENTE — execução reservada ao proprietário após auditoria e autorização expressa.**
Worktree: `C:\Projetos\Dawn_of_Kin_wt_r_03b`. Branch: `feat/r-03b-founding-house-control-mode`. Executável de referência: `9b30206b49547e1581b06037f673186d5235f043`.

## Preparação

- Execute em tomada CA, com Godot 4.7.2 e um único jogo aberto. Use a MainScene padrão. Cada novo processo começa com uma partida nova.
- Confirme o SHA acima ou um commit documental posterior sem diferenças em código, cenas ou parâmetros. Crie uma pasta para os logs e mantenha os arquivos separados por cenário, resolução e tentativa.
- Registre data, resolução, cenário, estado inicial, evidência e resultado. Use **APROVADO**, **REPROVADO** ou **NÃO VERIFICADO**. Se a pré-condição não ocorreu na prática, registre o que impediu sua verificação.

```powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
git branch --show-current
git rev-parse HEAD
git status --short
git diff --name-only 9b30206b49547e1581b06037f673186d5235f043..HEAD

$hbLogs = 'C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B4\HB_SESSAO_PROPRIETARIO'
New-Item -ItemType Directory -Path $hbLogs -Force
.\tools\run_game.ps1 -Resolution '1280x720' -FailOnWarnings -LogFile "$hbLogs\HB-01_720p_01.log"
.\tools\run_game.ps1 -Resolution '1920x1080' -FailOnWarnings -LogFile "$hbLogs\HB-08_1080p_01.log"
```

Feche o jogo entre as execuções. Ajuste o nome do log para o cenário e a tentativa. HB-01 a HB-04, HB-07 e HB-08 usam o padrão provisório de 8 s. HB-08 deve ser conferido nas duas resoluções.

## HB-01 — Fundadores e trabalhadores temporários

1. Selecione LeaderA e LeaderB separadamente. Com cada um, clique com o botão direito no terreno e observe o deslocamento.
2. Pressione **F8** para abrir o painel **Construção e testes temporários (T3.2/T3.3)**. Clique em **Adicionar 2 trabalhadores de teste — C4**. Feche o painel com **F8** e selecione Worker3 e Worker4 individualmente. Registre nome, mochila, tarefa e o rótulo **Morador — somente leitura**.
3. Para cada morador selecionado sozinho, clique com o botão direito no terreno e observe o aviso breve e a ausência de ordem de movimento. Depois selecione e autorize várias fontes por categoria na barra inferior. Aguarde até observar os dois moradores em tarefas comunitárias.

**Esperado** · Os dois fundadores obedecem à ordem pessoal. Ambos os moradores podem ser inspecionados e trabalham quando despachados. A ordem pessoal é recusada para ambos.

## HB-02 — Seleção mista

1. Parta de Worker3 trabalhando em fonte autorizada. Posicione LeaderA perto o suficiente para selecionar ambos em uma caixa sem outros trabalhadores.
2. Arraste a caixa, confira os dois selecionados e clique com o botão direito em terreno livre.
3. Compare o ponto final de LeaderA com um movimento repetido a partir da mesma posição com LeaderA sozinho. Observe Worker3 e sua vaga durante a ordem.

**Esperado** · LeaderA recebe a MoveOrder e ocupa a posição destinada a uma formação de uma unidade. Worker3 segue a tarefa e mantém a vaga. Caso a seleção inclua outro fundador, repita com a composição correta.

## HB-03 — Carga individual e retorno à mesma árvore

1. Abra uma partida nova sem trabalhadores temporários. Posicione LeaderB junto a uma rocha e autorize sua coleta. Confirme que LeaderB continua ocupado nela. Posicione LeaderA próximo da árvore a testar.
2. Selecione e autorize uma única árvore. Confirme LeaderA na tarefa. Aguarde madeira surgir na mochila de LeaderA após extração real, com quantidade e peso acima de zero. Faça uma captura do painel individual e da árvore.
3. Antes de LeaderA começar a entrega, selecione-o e clique com o botão direito em terreno livre, distante da árvore. Registre logo após o comando a quantidade, o peso e a saída da posição de trabalho. Mantenha LeaderB ocupado na rocha por toda a observação.
4. Na chegada, meça a espera pelo tempo real e observe **Aguardando retorno**. Confira a mochila antes do retorno. Após a espera, observe LeaderA assumir a mesma árvore ainda autorizada.

**Esperado** · A quantidade e o peso individuais se mantêm durante a ordem pessoal e a espera, a vaga anterior é liberada e LeaderA retoma a mesma tarefa quando elegível. Se outro trabalhador assumir a árvore durante o teste, registre a interferência e repita com a rocha ativa e apenas os dois fundadores. Caso o jogo não exponha visualmente a vaga ou a identidade do lote, registre esse limite da observação humana. A suíte técnica cobre reserva e lotes.

## HB-04 — Cancelamento e ordem sucessora

1. Em uma partida com uma árvore autorizada e LeaderA trabalhando, emita MoveOrder para terreno livre. Aguarde o rótulo **Aguardando retorno**. Durante os 8 s, selecione a árvore e clique no selo **×** da categoria madeira.
2. Após o prazo da espera, confira que a tarefa segue cancelada e que LeaderA não volta à árvore. Mantenha as outras categorias desautorizadas neste ensaio para isolar a observação.
3. Autorize outra fonte, confirme uma nova tarefa e repita o movimento. Durante a espera, emita uma segunda MoveOrder para outro destino. Observe a partida imediata e o início de uma nova espera somente após a chegada ao novo destino.

**Esperado** · A tarefa cancelada fica encerrada. A ordem sucessora interrompe a espera anterior e a expiração antiga não antecipa o retorno.

## HB-05 — Calibração provisória

```powershell
.\tools\run_game.ps1 -Resolution '1280x720' -PostMoveWaitSec 3 -FailOnWarnings -LogFile "$hbLogs\HB-05_03s.log"
.\tools\run_game.ps1 -Resolution '1280x720' -PostMoveWaitSec 8 -FailOnWarnings -LogFile "$hbLogs\HB-05_08s.log"
.\tools\run_game.ps1 -Resolution '1280x720' -PostMoveWaitSec 15 -FailOnWarnings -LogFile "$hbLogs\HB-05_15s.log"
```

Em execuções separadas, autorize várias fontes de categorias distintas. Faça movimentos curtos e longos com ambos os fundadores enquanto trabalham. Conte o intervalo da chegada ao retorno comunitário observável, e anote casos em que a tarefa original ficou indisponível. Registre a sensação de controle e o ritmo para 3, 8 e 15 s em separado. A definição final pertence ao proprietário.

## HB-06 — Pausa cooperativa

```powershell
.\tools\run_game.ps1 -Resolution '1280x720' -PostMoveWaitSec 8 -EnableTestPauseKey -FailOnWarnings -LogFile "$hbLogs\HB-06.log"
```

1. Autorize uma árvore e emita MoveOrder após observar trabalho de LeaderA. Na chegada, espere aproximadamente 2 s do estado **Aguardando retorno** e pressione **P**. Registre o aviso e o horário da pausa.
2. Espere mais de 8 s de relógio. Durante a pausa, confirme posição e estado.
3. Pressione **P** para retomar e meça o tempo restante até a retomada do trabalho.

**Esperado** · A espera fica congelada durante a pausa. O retorno ocorre depois dos aproximadamente 6 s simulados restantes. O atalho experimental P é exclusivo desta execução.

## HB-07 — Construção legada e recuperação

1. Colete madeira e pedra, observe o estoque do acampamento e use **Construir** para posicionar um **Abrigo Básico**. Com um fundador selecionado, clique com o botão direito no canteiro e confirme trabalho legítimo.
2. Com o canteiro selecionado, use **Cancelar construção** e **Confirmar cancelamento** no inspetor enquanto existe material em trânsito ou incorporado. Abra **Recuperações** e observe a carga e a recuperação automática T1b com obrigação real. Registre estado do canteiro, estoque e mochila dos envolvidos.
3. Interrompa o trabalhador que executa a recuperação com uma ordem pessoal. Observe a prioridade da nova ordem e acompanhe a obrigação material até entrega legítima ou liberação explícita pelo fluxo existente.

**Esperado** · A interrupção respeita o comportamento manual de recuperação. Os recursos permanecem rastreáveis em mochila, canteiro, pilha ou estoque, com conservação compatível com perdas legítimas registradas. Se a tentativa não gerar recuperação real, reinicie com material efetivamente em trânsito ou incorporado. O marcador interno `entry.manual` é verificado pela suíte técnica.

## HB-08 — Visual, remoção e saída

1. Repita em 1280×720 e 1920×1080. Observe os rótulos **Morador — somente leitura** e **Aguardando retorno** em seus estados correspondentes. Confira legibilidade, ausência de cronômetro regressivo e coexistência dos avisos no topo.
2. Teste seleção, zoom e movimento de câmera. Com Worker3 e Worker4 ociosos, sem cargas ou reservas, abra o painel com **F8** e clique em **Remover temporários**. Confirme a saída das unidades e a limpeza da seleção.
3. Resolva antes do fechamento qualquer obrigação material ainda ativa. Feche pelo **X** e confirme o retorno do PowerShell, o log sem erros e a ausência de novo processo Godot remanescente.

## Registro do proprietário

| Cenário | Resolução / variante | Resultado | Evidência e observações |
| --- | --- | --- | --- |
| HB-01 | | PENDENTE | |
| HB-02 | | PENDENTE | |
| HB-03 | | PENDENTE | |
| HB-04 | | PENDENTE | |
| HB-05 | 3 s / 8 s / 15 s | PENDENTE | |
| HB-06 | 8 s com pausa | PENDENTE | |
| HB-07 | | PENDENTE | |
| HB-08 | 720p / 1080p | PENDENTE | |

Rótulos de resultado: **APROVADO**, **REPROVADO**, **NÃO VERIFICADO**. Anexe evidência válida por cenário e registre a preferência de HB-05 separadamente.

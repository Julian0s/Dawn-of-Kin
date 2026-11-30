# R-03B B5.4 — Protocolo de aceite humano HB5

**PENDENTE — execução do proprietário após auditoria e autorização expressa.** Todos os cenários começam em uma nova partida. A espera vigente é de 10 segundos de simulação. A avaliação visual pertence ao proprietário. Cada resultado deve ser registrado como **APROVADO**, **REPROVADO** ou **NÃO VERIFICADO**, com anotações e log da tentativa.

## Preparação

Copie o bloco abaixo no PowerShell. Execute apenas a linha do cenário que vai testar. Para repetir, altere `$tentativa` antes de relançar. Para HB5-08, execute as duas resoluções.

~~~powershell
Set-Location 'C:\Projetos\Dawn_of_Kin_wt_r_03b'
$branch = 'feat/r-03b-founding-house-control-mode'
$executavel = '5db7e5f90dd630646c500de7a553098d9b0892ac'
if ((git branch --show-current) -ne $branch) { throw 'Branch incorreta.' }
if (git status --porcelain) { throw 'O worktree tem alterações locais.' }
$sha = git rev-parse HEAD
$remote = git ls-remote --refs origin "refs/heads/$branch"
if ($LASTEXITCODE -ne 0 -or !$remote) { throw 'Referência de revisão remota indisponível.' }
if (($remote -split '\s+')[0] -ne $sha) { throw 'O SHA local difere da revisão publicada.' }
$sha
git show -s --format='%h %s' HEAD
git merge-base --is-ancestor $executavel HEAD
if ($LASTEXITCODE -ne 0) { throw 'Executável B5.4 ausente.' }
$delta = @(git diff --name-only $executavel HEAD)
if ($delta | Where-Object { $_ -notmatch '^docs/testing/R_03B_B5_4_.*\.md$' }) { throw 'O HEAD difere do executável validado.' }
$delta
$hbLogs = 'C:\Projetos\Backups\Dawn_of_Kin_Archive_Local\evidencias\R-03B\B5_4_CONSOLIDACAO\HB5_SESSAO_PROPRIETARIO'
New-Item -ItemType Directory -Path $hbLogs -Force | Out-Null
$tentativa = '01'
~~~

LeaderA e LeaderB são os dois fundadores presentes na abertura. Selecione personagens e fontes com o botão esquerdo. Para mover um fundador selecionado, clique com o botão direito no terreno. Para mandar trabalhar, clique com o botão direito na fonte ou no canteiro. Com fontes selecionadas, a barra inferior autoriza trabalho por categoria. O selo **×** cancela as fontes daquela categoria na seleção atual. Quando precisar comparar o estoque com a mochila, capture os dois imediatamente antes e depois da ação e evite a chegada de outras cargas nesse intervalo.

## HB5-01 — Estado inicial e independência

**Criticidade alta.** Nova partida. Selecione LeaderA e LeaderB separadamente. Confirme **Retorno automático · Desligado** nos dois. Ligue somente LeaderA, troque para LeaderB e volte. Arraste uma caixa englobando os dois. Pressione **F8** e use **Adicionar 2 trabalhadores de teste — C4**, feche com **F8**, depois selecione um morador sozinho. Tente movê-lo e registre a resposta.

**Aprovação.** LeaderA continua ligado, LeaderB continua desligado e a troca de seleção preserva ambos. A seleção múltipla mostra o resumo, o morador segue inspecionável como **somente leitura** e o interruptor fica ausente nesses dois casos. Mudança indevida, controle coletivo, ordem pessoal aceita em morador ou interruptor em morador reprovam.

**Evidência.** Capturas de ambos os fundadores, da seleção múltipla e do morador, mais o log.

~~~powershell
.\tools\run_game.ps1 -Resolution '1280x720' -FailOnWarnings -LogFile "$hbLogs\HB5-01_720p_$tentativa.log"
~~~

## HB5-02 — Continuidade da coleta

**Criticidade crítica.** Nova partida sem trabalhadores extras. Com LeaderA desligado, selecione-o e clique com o botão direito em uma árvore inteira. Autorize duas outras árvores pelo controle de madeira e uma rocha pelo controle de pedra. Durante a atividade, acompanhe corte, coleta, mochila, transporte e descarga no acampamento. Aguarde esgotar a sequência de árvores. Depois autorize outra árvore fora do grupo anterior.

**Aprovação.** A madeira chega ao acampamento, LeaderA continua nas árvores autorizadas sem precisar ligar o retorno e volta a trabalhar ao surgir outra oportunidade da categoria. Interrupção atribuível ao interruptor, sumiço da carga, trabalho em fonte cancelada ou mudança espontânea para pedra reprovam.

**Evidência.** Vídeo ou sequência com a ordem inicial, a descarga, a fonte seguinte e a nova autorização, mais o log.

~~~powershell
.\tools\run_game.ps1 -Resolution '1280x720' -FailOnWarnings -LogFile "$hbLogs\HB5-02_720p_$tentativa.log"
~~~

## HB5-03 — Reposicionamento com retorno desligado

**Criticidade crítica.** Nova partida. Autorize uma árvore próxima a LeaderA e ligue seu retorno para ele assumir a tarefa. Ao ver madeira com peso positivo na mochila, desligue e observe que a ordem de coleta se mantém. Selecione LeaderA e clique com o botão direito em terreno livre a alguns passos, antes de iniciar descarga. Anote quantidade e peso no momento do clique e da chegada. Aguarde mais de 10 segundos de simulação com a árvore disponível. Ligue o retorno enquanto LeaderA estiver ocioso.

**Aprovação.** LeaderA preserva o conteúdo da mochila, chega, permanece no destino enquanto desligado e volta a ficar disponível quando ligado, sem nova espera. Perda ou aumento inexplicado da carga, retorno automático desligado, espera indevida ou parada ao desligar durante o trabalho reprovam.

**Evidência.** Vídeo da ordem, permanência e reativação, capturas de quantidade e peso, mais o log.

~~~powershell
.\tools\run_game.ps1 -Resolution '1280x720' -FailOnWarnings -LogFile "$hbLogs\HB5-03_720p_$tentativa.log"
~~~

## HB5-04 — Retorno automático após a chegada

**Criticidade crítica.** Nova partida. Ligue apenas LeaderA, autorize uma árvore próxima e espere que ele comece a trabalhar. Dê uma ordem para um ponto suficientemente distante para observar o trajeto. Na chegada, marque o horário em que surge **Aguardando retorno**. Observe até ele iniciar trabalho elegível. Repita o movimento e, durante a nova espera, desligue o retorno. Aguarde mais de 10 segundos com a tarefa disponível.

**Aprovação.** A espera começa na chegada, dura aproximadamente 10 segundos de simulação e permite retomar trabalho elegível. Nenhum contador numérico aparece. Na segunda execução, o desligamento encerra a espera e LeaderA permanece no destino. Espera durante o deslocamento, retorno antecipado ou disparo após desligar reprovam.

**Evidência.** Tempos de chegada, transição e retomada, vídeo do estado e o log.

~~~powershell
.\tools\run_game.ps1 -Resolution '1280x720' -FailOnWarnings -LogFile "$hbLogs\HB5-04_720p_$tentativa.log"
~~~

## HB5-05 — Montagem e entrega de materiais

**Criticidade crítica.** Nova partida. Colete madeira e pedra suficientes para dois **Abrigos Básicos**. Abra **Construir** e confirme os dois locais. Ligue o retorno de LeaderA e, com ele selecionado, clique com o botão direito no primeiro canteiro. Observe os materiais chegarem da área de estoque e o progresso da montagem. Após o progresso começar, desligue o retorno no card de LeaderA. Observe até concluir o primeiro abrigo e aguarde ao lado da segunda obra sem emitir outra ordem.

**Aprovação.** As viagens de suprimento e os materiais já entregues permanecem válidos. A montagem continua após desligar, o primeiro abrigo termina e LeaderA não começa o segundo por conta própria. Progresso perdido, devolução indevida, abandono da montagem ou início automático do segundo reprovam. A descarga da coleta e o suprimento do canteiro têm caminho jogável. A ordem de entrega pessoal seletiva ao acampamento é exercitada pela API de domínio em teste automatizado.

**Evidência.** Capturas da primeira entrega, da montagem antes e depois do interruptor e dos dois locais ao final, mais o log.

~~~powershell
.\tools\run_game.ps1 -Resolution '1280x720' -FailOnWarnings -LogFile "$hbLogs\HB5-05_720p_$tentativa.log"
~~~

## HB5-06 — Pausa durante a espera

**Criticidade alta.** Nova partida com o atalho de teste habilitado pelo comando abaixo. Faça LeaderA ligado assumir uma árvore e depois mova-o para terreno livre. Quando **Aguardando retorno** estiver visível por cerca de 2 segundos, pressione **P**. Aguarde pelo menos 12 segundos de relógio. Observe a posição, o estado e a preferência. Tente uma ordem de movimento enquanto pausado e observe a câmera conforme o controle de pausa vigente. Pressione **P** e meça o intervalo restante.

**Aprovação.** A pausa impede movimentação e avanço do timer, preserva a preferência e retoma depois de aproximadamente 8 segundos simulados restantes. Movimento de unidade, despacho durante a pausa, perda da preferência ou expiração imediata ao retomar reprovam.

**Evidência.** Vídeo que alcance os 12 segundos completos e mostre a retomada, mais o log.

~~~powershell
.\tools\run_game.ps1 -Resolution '1280x720' -EnableTestPauseKey -FailOnWarnings -LogFile "$hbLogs\HB5-06_720p_$tentativa.log"
~~~

## HB5-07 — Segurança dos materiais em trânsito

**Criticidade crítica.** Nova partida. Faça LeaderB trabalhar numa rocha ou árvore independente. Colete madeira e pedra, posicione um **Abrigo Básico** e envie LeaderA com clique direito no canteiro. Aguarde mochila com carga em trânsito antes de concluir a obra. Selecione o canteiro, pressione **Cancelar construção** e depois **Confirmar cancelamento**. Abra **Recuperações**. Ao observar LeaderA recuperando material, confira mochila e estoque, altere o retorno e mova-o a outro ponto livre. Acompanhe onde ficam materiais e obrigação, mantendo a observação de LeaderB.

**Aprovação.** O cancelamento deixa o material rastreável em mochila, pilha, recuperação ou estoque. A ordem pessoal tem precedência, o outro fundador continua sua tarefa e o retorno à recuperação segue as admissões do fluxo vigente. Perda, duplicação, mudança inexplicada de mochila ou interrupção do outro fundador reprovam. Marque **NÃO VERIFICADO** se a primeira tentativa não chegar a gerar carga e recuperação reais. Lote, recibo e registro de custódia são confirmados pela regressão automatizada.

**Evidência.** Sequência de mochila, canteiro, recuperações e estoque antes e depois da ordem, mais o log.

~~~powershell
.\tools\run_game.ps1 -Resolution '1280x720' -FailOnWarnings -LogFile "$hbLogs\HB5-07_720p_$tentativa.log"
~~~

## HB5-08 — Leitura, comandos e saída nas duas resoluções

**Criticidade alta.** Duas partidas novas. Selecione cada fundador e inspecione ligado e desligado, trabalho, mochila e **Aguardando retorno**. Abra seleção múltipla e inspecione um morador temporário via **F8**. Clique com os botões esquerdo e direito no interruptor, passe o mouse pelo controle, faça zoom e mova a câmera. Acompanhe os avisos no topo. Finalize obrigações em andamento e feche pelo **X**. Registre o resultado por resolução.

**Aprovação.** O controle e as informações de carga ficam legíveis sem sobreposição. O clique esquerdo altera apenas o retorno e o direito sobre o controle não manda a unidade ao terreno. Seleção, foco, câmera e avisos seguem utilizáveis. Corte de texto, comandos disparados atrás do controle, estados incoerentes, erro no log ou processo novo persistente reprovam. Registre fluidez percebida como observação complementar.

**Evidência.** Capturas por resolução, vídeo breve de entrada e câmera, os dois logs e a observação do fechamento.

~~~powershell
.\tools\run_game.ps1 -Resolution '1280x720' -FailOnWarnings -LogFile "$hbLogs\HB5-08_720p_$tentativa.log"
.\tools\run_game.ps1 -Resolution '1920x1080' -FailOnWarnings -LogFile "$hbLogs\HB5-08_1080p_$tentativa.log"
~~~

Ao registrar cada cenário, anote resolução, tentativa, resultado, caminho do log e das capturas e o ponto exato onde observou desvios. Preserve tentativas reprovadas com seus próprios logs.

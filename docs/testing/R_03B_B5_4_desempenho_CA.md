# R-03B B5.4 — Desempenho em tomada CA

**B4-A01 ABERTA E BLOQUEANTE.** O orçamento é p95 de até 16,7 ms nas duas resoluções e zero quadros acima de 100 ms. A decisão sobre desempenho pertence ao proprietário após auditoria. A exceção de R-03A está vinculada àquela etapa.

## Executáveis e protocolo

- A é B4-R2.5 `9b30206b49547e1581b06037f673186d5235f043`. B é B5.4 `5db7e5f90dd630646c500de7a553098d9b0892ac`. O delta desde B5.3 contém testes e uma correção de altura do inspetor de recuperação. Cada braço usa um `git archive` e importação próprios, com caches isolados e o mesmo executável Godot 4.7.2. Os scripts de medição vivem no arquivo de evidências.
- O plano reaproveita R2.5, com cinco pares H=0, dois H=1024, um dos seis cenários literais e dois das nove janelas sustentadas, em cada resolução. Isso produz 40 processos. Alternamos A/B e B/A por bloco, resolução e par. Os recortes de evento usam dois aquecimentos e dez eventos medidos por processo. As janelas sustentadas conservam a duração B4, incluindo ocioso e os mesmos intervalos técnicos de S05/S06/S09.
- B faz adesão explícita dos dois fundadores nas séries equivalentes, antes da medição. A utiliza a política anterior. Registra-se, a cada recorte, tarefas, ordens, carga, atribuições e sinais para enxergar diferenças remanescentes. Os cenários sustentados reproduzem o mesmo roteiro. As contagens de eventos guiados por quadros e as fases de execução podem variar conforme o número de quadros por janela. A análise compara carga observada e não infere causalidade só pelo delta de frame time.
- A série específica B5 usa o padrão de 10 s, sem parâmetros da série técnica. Inclui uma janela ociosa com card e uma sem card. Três execuções por resolução. A redução de atividade em OFF é parte do novo comportamento e não conta como ganho de eficiência A/B.
- AC é aferida no início, durante e no fim de cada rodada pelo mesmo monitor da B4; a trilha global registra amostras por segundo. O motor reporta adaptador Intel UHD Graphics 620, GL Compatibility, resolução de janela, Jolt nas séries pareadas, VSync desligado e ausência de teto nominal de FPS. A alteração de tamanho usa `canvas_items` e preserva a geometria lógica da HUD. O ambiente inclui plano de energia, CPU/GPU, memória e processos nos marcos, frequências por rodada e memória de processo/recursos disponível via Godot. Amostras gráficas pilóticas concorrentes com validação ficam arquivadas fora do resultado normativo.
- Para eventos controlados, o valor principal representa clique até o quadro seguinte. O literal conserva a amostragem clique até pós-desenho da B4. Contamos os oito quadros posteriores e a primeira recuperação ≤16,7 ms à parte. Para os sustentados, o valor representa quadros consecutivos em janela de tempo. O p95 agregado é de rank superior no conjunto de amostras; Δ é a mediana de p95(B) − p95(A) calculados por par, seguida da faixa. Os JSONs conservam métricas e amostras por rodada.
- A instrumentação mede flushes, solicitações, reavaliações estruturais, autoridade, passos de consulta ativa e de propriedade, atribuições, atualizações da HUD e aplicações do card. O tempo acumulado do Dispatcher é observável pelos sinais de começo e fim. O instrumento sustentado reporta tempo da navegação e outras métricas do motor. A campanha principal mede tempo e os contadores permanentes. Uma série complementar registra chamadas à navegação em cópias instrumentadas isoladas. Leitura térmica e ocupação exata da GPU por rodada dependem da disponibilidade local. As contagens e cargas medem o trabalho observado; o custo interno de cada chamada de navegação, política, foco ou renderização não é identificado individualmente.

[Plano R2.5](R_03B_B4_R2_5_relatorio_consolidacao.md) · [Parâmetros e sessões](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_CONSOLIDACAO/05_desempenho/run_index.jsonl>) · [Amostras brutas](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_CONSOLIDACAO/05_desempenho/raw>) · [Trilha de energia](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_CONSOLIDACAO/05_desempenho/power_trace.jsonl>)

## Resultados

| Recorte | Resolução | Pares | A p50/p95/p99/máx. ms | B p50/p95/p99/máx. ms | Δ pareado mediano [faixa] ms | >16,7 A/B | >100 A/B | Estado B |
| --- | --- | ---: | --- | --- | --- | ---: | ---: | --- |
| D2-P01_H0 | 1280x720 | 5 | 13,578 / 20,827 / 27,697 / 27,697 | 13,803 / 19,058 / 19,819 / 19,819 | -1,424 [-9,127 a 1,189] | 7 / 9 | 0 / 0 | p95 > 16,7 |
| D2-P01_H0 | 1920x1080 | 5 | 16,788 / 20,398 / 21,837 / 21,837 | 17,159 / 29,422 / 35,156 / 35,156 | -0,079 [-2,484 a 13,319] | 26 / 32 | 0 / 0 | p95 > 16,7 |
| D2-P01_H1024 | 1280x720 | 2 | 15,099 / 17,019 / 17,489 / 17,489 | 14,368 / 18,286 / 20,424 / 20,424 | 2,101 [0,797 a 3,405] | 3 / 3 | 0 / 0 | p95 > 16,7 |
| D2-P01_H1024 | 1920x1080 | 2 | 17,397 / 24,734 / 32,158 / 32,158 | 17,478 / 35,294 / 35,957 / 35,957 | -0,649 [-5,098 a 3,799] | 13 / 14 | 0 / 0 | p95 > 16,7 |
| 1_TREE_SINGLE | 1280x720 | 1 | 5,656 / 6,217 / 6,217 / 6,217 | 5,800 / 6,279 / 6,279 / 6,279 | 0,062 [0,062 a 0,062] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| 6_TREES_LARGEST_BATCH | 1280x720 | 1 | 8,972 / 10,462 / 10,462 / 10,462 | 9,016 / 9,941 / 9,941 / 9,941 | -0,521 [-0,521 a -0,521] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| 4_ROCKS_BATCH | 1280x720 | 1 | 8,412 / 9,877 / 9,877 / 9,877 | 8,625 / 10,375 / 10,375 / 10,375 | 0,498 [0,498 a 0,498] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| 4_BUSHES_BATCH | 1280x720 | 1 | 8,325 / 9,558 / 9,558 / 9,558 | 8,918 / 9,698 / 9,698 / 9,698 | 0,140 [0,140 a 0,140] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| 6_TREES_IN_HETEROGENEOUS_14SEL | 1280x720 | 1 | 8,905 / 10,338 / 10,338 / 10,338 | 10,129 / 12,450 / 12,450 / 12,450 | 2,112 [2,112 a 2,112] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| 6_TREES_KEEPING_STONE_FOOD_ACTIVE | 1280x720 | 1 | 14,188 / 18,727 / 18,727 / 18,727 | 13,924 / 16,026 / 16,026 / 16,026 | -2,701 [-2,701 a -2,701] | 2 / 0 | 0 / 0 | Dentro dos limites medidos |
| 1_TREE_SINGLE | 1920x1080 | 1 | 6,938 / 8,549 / 8,549 / 8,549 | 7,471 / 8,463 / 8,463 / 8,463 | -0,086 [-0,086 a -0,086] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| 6_TREES_LARGEST_BATCH | 1920x1080 | 1 | 11,280 / 13,439 / 13,439 / 13,439 | 11,155 / 13,111 / 13,111 / 13,111 | -0,328 [-0,328 a -0,328] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| 4_ROCKS_BATCH | 1920x1080 | 1 | 10,871 / 16,824 / 16,824 / 16,824 | 10,133 / 14,647 / 14,647 / 14,647 | -2,177 [-2,177 a -2,177] | 1 / 0 | 0 / 0 | Dentro dos limites medidos |
| 4_BUSHES_BATCH | 1920x1080 | 1 | 10,676 / 24,355 / 24,355 / 24,355 | 9,610 / 19,600 / 19,600 / 19,600 | -4,755 [-4,755 a -4,755] | 2 / 2 | 0 / 0 | p95 > 16,7 |
| 6_TREES_IN_HETEROGENEOUS_14SEL | 1920x1080 | 1 | 9,245 / 29,011 / 29,011 / 29,011 | 8,776 / 10,113 / 10,113 / 10,113 | -18,898 [-18,898 a -18,898] | 1 / 0 | 0 / 0 | Dentro dos limites medidos |
| 6_TREES_KEEPING_STONE_FOOD_ACTIVE | 1920x1080 | 1 | 18,680 / 24,680 / 24,680 / 24,680 | 17,047 / 19,687 / 19,687 / 19,687 | -4,993 [-4,993 a -4,993] | 8 / 8 | 0 / 0 | p95 > 16,7 |
| B4-S01 | 1280x720 | 2 | 3,560 / 5,426 / 6,661 / 8,511 | 3,739 / 5,589 / 7,090 / 9,732 | 0,138 [-0,117 a 0,393] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| B4-S02 | 1280x720 | 2 | 4,337 / 6,617 / 7,756 / 9,418 | 4,552 / 7,163 / 8,808 / 11,227 | 0,316 [-0,446 a 1,078] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| B4-S03 | 1280x720 | 2 | 4,496 / 7,128 / 8,751 / 13,238 | 4,471 / 6,591 / 7,751 / 10,010 | -0,385 [-1,063 a 0,292] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| B4-S04 | 1280x720 | 2 | 4,420 / 9,451 / 19,563 / 26,969 | 4,267 / 8,773 / 18,582 / 28,091 | -0,370 [-0,958 a 0,218] | 35 / 34 | 0 / 0 | Dentro dos limites medidos |
| B4-S05 | 1280x720 | 2 | 4,212 / 5,998 / 7,317 / 16,966 | 4,182 / 5,890 / 7,017 / 21,688 | -0,034 [-0,109 a 0,041] | 1 / 2 | 0 / 0 | Dentro dos limites medidos |
| B4-S06 | 1280x720 | 2 | 4,291 / 6,466 / 7,743 / 11,635 | 4,199 / 6,539 / 9,245 / 12,860 | 0,601 [-0,423 a 1,626] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| B4-S07 | 1280x720 | 2 | 4,408 / 7,345 / 15,270 / 22,179 | 4,354 / 7,010 / 13,622 / 22,086 | -0,252 [-0,357 a -0,147] | 9 / 4 | 0 / 0 | Dentro dos limites medidos |
| B4-S08 | 1280x720 | 2 | 4,247 / 6,352 / 8,042 / 18,954 | 4,127 / 5,887 / 7,610 / 25,667 | -0,276 [-0,852 a 0,300] | 2 / 2 | 0 / 0 | Dentro dos limites medidos |
| B4-S09 | 1280x720 | 2 | 4,377 / 7,594 / 10,345 / 16,320 | 4,156 / 5,912 / 7,039 / 8,820 | -1,516 [-3,236 a 0,205] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| B4-S01 | 1920x1080 | 2 | 7,355 / 10,843 / 12,485 / 14,724 | 7,910 / 11,495 / 13,214 / 16,117 | 0,714 [0,482 a 0,945] | 0 / 0 | 0 / 0 | Dentro dos limites medidos |
| B4-S02 | 1920x1080 | 2 | 7,775 / 11,656 / 15,396 / 23,060 | 8,767 / 13,641 / 16,522 / 19,726 | 1,883 [0,295 a 3,470] | 7 / 8 | 0 / 0 | Dentro dos limites medidos |
| B4-S03 | 1920x1080 | 2 | 7,770 / 12,059 / 14,969 / 20,223 | 8,649 / 13,672 / 15,413 / 22,638 | 1,786 [0,721 a 2,852] | 6 / 3 | 0 / 0 | Dentro dos limites medidos |
| B4-S04 | 1920x1080 | 2 | 7,608 / 13,675 / 23,458 / 48,031 | 8,101 / 15,387 / 31,490 / 49,658 | 1,400 [-0,025 a 2,825] | 39 / 41 | 0 / 0 | Dentro dos limites medidos |
| B4-S05 | 1920x1080 | 2 | 8,280 / 12,714 / 15,172 / 19,199 | 8,515 / 12,851 / 15,489 / 24,092 | -0,033 [-0,422 a 0,357] | 2 / 5 | 0 / 0 | Dentro dos limites medidos |
| B4-S06 | 1920x1080 | 2 | 8,018 / 12,442 / 15,054 / 20,717 | 8,521 / 12,830 / 14,808 / 23,688 | 0,156 [-0,700 a 1,013] | 3 / 4 | 0 / 0 | Dentro dos limites medidos |
| B4-S07 | 1920x1080 | 2 | 7,896 / 13,496 / 21,795 / 37,795 | 7,944 / 13,038 / 26,118 / 51,511 | -0,815 [-2,413 a 0,782] | 25 / 21 | 0 / 0 | Dentro dos limites medidos |
| B4-S08 | 1920x1080 | 2 | 8,773 / 13,245 / 15,650 / 38,889 | 8,058 / 12,153 / 13,844 / 32,455 | -0,892 [-2,862 a 1,078] | 4 / 4 | 0 / 0 | Dentro dos limites medidos |
| B4-S09 | 1920x1080 | 2 | 8,466 / 13,631 / 15,779 / 18,630 | 7,942 / 11,504 / 13,437 / 14,217 | -2,065 [-3,971 a -0,158] | 4 / 0 | 0 / 0 | Dentro dos limites medidos |

Recortes sinalizados e dispersão de p95 por rodada B

- D2-P01_H0, 1280x720: 9/50 amostras acima de 16,7 ms. Faixa de p95 18,504 a 19,819 ms.
- D2-P01_H0, 1920x1080: 32/50 amostras acima de 16,7 ms. Faixa de p95 18,220 a 35,156 ms.
- D2-P01_H1024, 1280x720: 3/20 amostras acima de 16,7 ms. Faixa de p95 18,286 a 20,424 ms.
- D2-P01_H1024, 1920x1080: 14/20 amostras acima de 16,7 ms. Faixa de p95 19,636 a 35,957 ms.
- 4_BUSHES_BATCH, 1920x1080: 2/10 amostras acima de 16,7 ms. Faixa de p95 19,600 a 19,600 ms.
- 6_TREES_KEEPING_STONE_FOOD_ACTIVE, 1920x1080: 8/10 amostras acima de 16,7 ms. Faixa de p95 19,687 a 19,687 ms.

### Primeiros quadros e recuperação

| Recorte | Resolução | Primeiro quadro posterior p95 A / B (ms) | Todos os posteriores p95 A / B (ms) | >100 A / B | Recuperação mediana em quadros A / B | Estado antes do evento, exato / por categoria / total |
| --- | --- | --- | --- | --- | --- | --- |
| D2-P01_H0 | 1280x720 | 5,996 / 5,065 | 5,872 / 5,302 | 0 / 0 | 1 / 1 | 50 / 50 / 50 |
| D2-P01_H0 | 1920x1080 | 7,344 / 7,374 | 9,589 / 9,725 | 0 / 0 | 1 / 1 | 50 / 50 / 50 |
| D2-P01_H1024 | 1280x720 | 5,174 / 5,405 | 5,590 / 5,706 | 0 / 0 | 1 / 1 | 20 / 20 / 20 |
| D2-P01_H1024 | 1920x1080 | 6,288 / 8,300 | 9,742 / 10,181 | 0 / 0 | 1 / 1 | 20 / 20 / 20 |
| 1_TREE_SINGLE | 1280x720 | 3,985 / 5,040 | 4,642 / 4,360 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 6_TREES_LARGEST_BATCH | 1280x720 | 4,118 / 4,719 | 4,469 / 4,598 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 4_ROCKS_BATCH | 1280x720 | 4,371 / 4,612 | 4,784 / 4,612 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 4_BUSHES_BATCH | 1280x720 | 5,042 / 4,981 | 4,652 / 4,446 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 6_TREES_IN_HETEROGENEOUS_14SEL | 1280x720 | 4,496 / 3,979 | 4,397 / 4,533 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 6_TREES_KEEPING_STONE_FOOD_ACTIVE | 1280x720 | 5,863 / 4,276 | 5,599 / 5,289 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 1_TREE_SINGLE | 1920x1080 | 9,244 / 9,014 | 9,234 / 9,263 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 6_TREES_LARGEST_BATCH | 1920x1080 | 5,142 / 6,122 | 9,692 / 9,301 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 4_ROCKS_BATCH | 1920x1080 | 15,798 / 6,783 | 9,941 / 9,542 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 4_BUSHES_BATCH | 1920x1080 | 10,802 / 13,222 | 11,991 / 11,489 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 6_TREES_IN_HETEROGENEOUS_14SEL | 1920x1080 | 9,581 / 7,790 | 11,060 / 9,243 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |
| 6_TREES_KEEPING_STONE_FOOD_ACTIVE | 1920x1080 | 7,627 / 4,775 | 10,285 / 9,567 | 0 / 0 | 1 / 1 | 10 / 10 / 10 |

### Série própria B5

| Cenário | Resolução | Quadros | p50/p95/p99/máx. ms | >16,7 ms | >100 ms | p95 por rodada (ms) |
| --- | --- | ---: | --- | ---: | ---: | --- |
| OFF_IDLE_INITIAL | 1280x720 | 2939 | 3,918 / 5,678 / 6,935 / 8,735 | 0 | 0 | 5,553 / 5,429 / 5,946 |
| OFF_IDLE_WITHOUT_CARD | 1280x720 | 2888 | 3,986 / 5,766 / 7,121 / 10,223 | 0 | 0 | 5,533 / 6,011 / 5,805 |
| ON_IDLE_OPT_IN_AND_CARD_WORK | 1280x720 | 1362 | 4,223 / 6,029 / 8,363 / 10,401 | 0 | 0 | 5,442 / 7,144 / 5,460 |
| OFF_CONTINUOUS_GATHER_VISIBLE_CARD | 1280x720 | 2045 | 4,159 / 6,304 / 7,759 / 10,489 | 0 | 0 | 6,304 / 6,374 / 6,237 |
| OFF_AFTER_NATURAL_DEPLETION | 1280x720 | 1361 | 4,109 / 6,568 / 8,185 / 10,571 | 0 | 0 | 6,936 / 7,024 / 5,676 |
| OFF_AFTER_REPOSITION | 1280x720 | 2531 | 4,363 / 7,557 / 10,150 / 13,005 | 0 | 0 | 8,946 / 6,011 / 8,241 |
| OFF_NEW_AUTHORIZATION_NO_CONTEXT | 1280x720 | 1371 | 4,149 / 6,196 / 7,589 / 10,069 | 0 | 0 | 5,464 / 5,952 / 6,813 |
| RAPID_SELECTION_AND_INDIVIDUAL_GUI | 1280x720 | 2539 | 4,462 / 7,098 / 9,158 / 16,005 | 0 | 0 | 6,631 / 8,141 / 6,586 |
| ON_WAIT_WITH_VISIBLE_CARD | 1280x720 | 1290 | 4,196 / 7,708 / 11,471 / 14,937 | 0 | 0 | 5,800 / 11,034 / 5,201 |
| GUI_TOGGLE_DURING_NORMATIVE_WAIT | 1280x720 | 2072 | 4,107 / 6,143 / 7,724 / 9,584 | 0 | 0 | 6,314 / 5,684 / 6,406 |
| REACTIVATION_DISPATCH_AFTER_AUTHORIZATION | 1280x720 | 1935 | 4,312 / 7,127 / 8,823 / 11,008 | 0 | 0 | 6,900 / 8,151 / 6,377 |
| OFF_IDLE_INITIAL | 1920x1080 | 1470 | 7,624 / 12,645 / 15,118 / 18,293 | 3 | 0 | 11,124 / 14,386 / 11,774 |
| OFF_IDLE_WITHOUT_CARD | 1920x1080 | 1445 | 7,989 / 11,956 / 14,042 / 17,880 | 2 | 0 | 11,213 / 12,412 / 12,068 |
| ON_IDLE_OPT_IN_AND_CARD_WORK | 1920x1080 | 708 | 8,250 / 12,303 / 13,966 / 17,893 | 1 | 0 | 9,491 / 12,950 / 13,055 |
| OFF_CONTINUOUS_GATHER_VISIBLE_CARD | 1920x1080 | 1046 | 8,394 / 12,497 / 14,241 / 17,623 | 2 | 0 | 11,068 / 12,248 / 13,102 |
| OFF_AFTER_NATURAL_DEPLETION | 1920x1080 | 733 | 8,121 / 11,721 / 14,282 / 15,653 | 0 | 0 | 10,746 / 13,079 / 11,765 |
| OFF_AFTER_REPOSITION | 1920x1080 | 1435 | 8,095 / 11,854 / 13,500 / 16,650 | 0 | 0 | 10,728 / 12,373 / 12,107 |
| OFF_NEW_AUTHORIZATION_NO_CONTEXT | 1920x1080 | 718 | 8,079 / 11,763 / 13,349 / 16,840 | 1 | 0 | 10,755 / 10,607 / 12,958 |
| RAPID_SELECTION_AND_INDIVIDUAL_GUI | 1920x1080 | 1440 | 8,127 / 11,860 / 14,772 / 24,528 | 6 | 0 | 10,903 / 12,253 / 13,070 |
| ON_WAIT_WITH_VISIBLE_CARD | 1920x1080 | 710 | 8,372 / 12,229 / 14,117 / 17,986 | 2 | 0 | 11,870 / 12,865 / 11,740 |
| GUI_TOGGLE_DURING_NORMATIVE_WAIT | 1920x1080 | 1094 | 8,093 / 12,139 / 13,932 / 16,189 | 0 | 0 | 10,896 / 12,279 / 12,725 |
| REACTIVATION_DISPATCH_AFTER_AUTHORIZATION | 1920x1080 | 1083 | 8,079 / 11,967 / 14,305 / 17,699 | 2 | 0 | 11,736 / 11,827 / 12,273 |

## Comparação histórica e diagnóstico

R2.5 mediu p95 agregado controlado de 14,254 ms (H0, 720p), 35,267 ms (H0, 1080p), 17,448 ms (H1024, 720p) e 22,854 ms (H1024, 1080p), com B4 original em 35,542, 38,496, 30,366 e 32,177 ms, respectivamente. O literal seis árvores com pedra/alimento ativos registrou 17,443 ms em 1080p, e o sustentado S04 registrou 16,925 ms nessa resolução. São referências históricas por metodologia e SHA. [R2.5, recortes e agregações](R_03B_B4_R2_5_relatorio_consolidacao.md)

A B5.4 excedeu o envelope em **6 recortes pareados** segundo as colunas de estado. As tabelas mostram frequência, p99, máximos e dispersão por recorte. Os resultados controlados foram D2-P01_H0 1280x720 A 20,827 → B 19,058 ms, D2-P01_H0 1920x1080 A 20,398 → B 29,422 ms, D2-P01_H1024 1280x720 A 17,019 → B 18,286 ms, D2-P01_H1024 1920x1080 A 24,734 → B 35,294 ms.

A trilha registrou 801/801 amostras em CA. Os 40 processos A/B aceitos têm confirmação de CA dentro de cada rodada. A comparação separa cenário sustentado, evento e primeira recuperação. Quando as cargas, fases ou o número de eventos divergem, o delta inclui o efeito dessa diferença. O relatório bruto registra atribuições, contadores e memória junto das séries. Sem isolamento causal das chamadas internas da política e da renderização, diferenças gráficas pontuais permanecem inconclusivas quanto à causa.

O proprietário pode manter o bloqueio e priorizar nova investigação de B4-A01, ou avaliar uma exceção expressa e documentada depois da auditoria. A meta de 16,7 ms e o limite de 100 ms permanecem vigentes nesta candidata.

## Evidência sobre o custo incremental

- **Trabalho controlado equivalente.** Os 140 eventos pareados coincidiram ao comparar a quantidade e a categoria das tarefas ativas, as unidades, suas ordens e suas cargas antes do clique. Nos quatro recortes cada evento manteve 1 flush, 2 atribuições, 8 avaliações estruturais, 2 revalidações de autoridade, 2 refreshes de HUD e zero aplicações do card. B registrou 15 solicitações contra 13 de A e 40 passos de consulta ativa contra 32. O código da B5 consulta as tarefas restantes ao reconciliar a continuidade depois do cancelamento e solicita despacho quando `work_policy_changed` encontra unidade elegível. As contagens mostram trabalho adicional sem cascata. A mediana do tempo do Dispatcher variou de −0,734 a +0,112 ms conforme o recorte. Esse resultado não atribui os picos gráficos ao Dispatcher.
- **H0 e H1024.** Todos os recortes controlados excederam a meta nos dois braços. Em 1080p, o p95 agregado de B foi maior, mas a mediana dos deltas pareados foi −0,079 ms em H0 e −0,649 ms em H1024, com diferenças de ambos os sentidos. Em H1024 a 720p, os dois pares pioraram na B5, com +0,797 e +3,405 ms. A amostra de dois pares dá confiança baixa para generalizar. Nesse recorte a mediana do despachante caiu de 6,459 para 6,090 ms.
- **Literal e sustentado a 1080p.** O lote literal de quatro arbustos e o de seis árvores mantendo pedra e alimento ativos excederam 16,7 ms em A e B. Os p95 de B foram 19,600 e 19,687 ms. No sustentado S04, B registrou 15,387 ms, abaixo do valor histórico de 16,925 ms de B4-R2.5. A mediu 13,675 ms na rodada atual. As janelas da B processaram 14 e 15 cancelamentos contra 17 e 16 em A, preservando duas atribuições em cada janela. A diferença de volume impede concluir ganho equivalente. O recorte ocioso S01 manteve zero atribuições e zero refreshes de HUD em ambos os braços.
- **Custo observado da interface.** Os 22 recortes agregados da série específica B5 ficaram dentro do orçamento de p95. O ocioso com card registrou 5,678 ms em 720p e 12,645 ms em 1080p. Sem card foram 5,766 e 11,956 ms. Troca rápida e alternância individual registraram 7,098 e 11,860 ms. Esses ensaios não isolam custo puro de renderização nem o custo do foco. Os 40 processos pareados e as seis rodadas próprias registraram zero quadros acima de 100 ms nas séries medidas. A recuperação dos seis recortes fora da meta ocorreu no primeiro quadro posterior.
- **Ambiente.** O plano foi Equilibrado e a trilha comparativa registrou 801/801 amostras em CA. A interface WMI não disponibilizou temperatura. Leituras de processos, CPU/GPU e memória nos marcos, frequências por rodada e memória observada pela Godot constam dos dados brutos.

[Comparação de contadores](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_CONSOLIDACAO/05_desempenho/analise_incremental.log>) · [Detalhes por par](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_CONSOLIDACAO/05_desempenho/diagnostic.json>)


## Contagem direta de navegação

Em cópias CA instrumentadas de A e B, o mesmo evento incrementa um contador ao entrar em `WorldNavigation.query_path_on_map` e outro antes de chamar o servidor de navegação. A intervenção ficou restrita às cópias de diagnóstico. Houve um par por recorte em 1080p. Os valores são mediana e faixa por evento, ou o total da janela nos sustentados. A série identifica volume de trabalho observado. Os tempos instrumentados ficaram fora do julgamento do envelope.

Nos controlados H0 e H1024, A e B fizeram 14 chamadas ao servidor em todos os eventos, preservando a independência desse volume em relação às 1.024 tarefas encerradas. Os sustentados têm janelas com volumes de eventos diferentes. As contagens do wrapper não incluem avaliações de navegação que não passem por essa API.

| Cenário em 1080p | n A/B | Chamadas ao wrapper A / B | Chamadas ao servidor A / B |
| --- | ---: | --- | --- |
| D2-P01_H0 | 10/10 | 14 [14–14] / 14 [14–14] | 14 [14–14] / 14 [14–14] |
| D2-P01_H1024 | 10/10 | 14 [14–14] / 14 [14–14] | 14 [14–14] / 14 [14–14] |
| 1_TREE_SINGLE | 10/10 | 0 [0–0] / 0 [0–0] | 0 [0–0] / 0 [0–0] |
| 6_TREES_LARGEST_BATCH | 10/10 | 17 [17–17] / 17 [17–17] | 17 [17–17] / 17 [17–17] |
| 4_ROCKS_BATCH | 10/10 | 17 [0–63] / 17 [0–63] | 17 [0–63] / 17 [0–63] |
| 4_BUSHES_BATCH | 10/10 | 0 [0–0] / 0 [0–0] | 0 [0–0] / 0 [0–0] |
| 6_TREES_IN_HETEROGENEOUS_14SEL | 10/10 | 0 [0–0] / 0 [0–0] | 0 [0–0] / 0 [0–0] |
| 6_TREES_KEEPING_STONE_FOOD_ACTIVE | 10/10 | 14 [14–14] / 14 [14–14] | 14 [14–14] / 14 [14–14] |
| B4-S01 | 1/1 | 0 [0–0] / 0 [0–0] | 0 [0–0] / 0 [0–0] |
| B4-S02 | 1/1 | 0 [0–0] / 0 [0–0] | 0 [0–0] / 0 [0–0] |
| B4-S03 | 1/1 | 0 [0–0] / 0 [0–0] | 0 [0–0] / 0 [0–0] |
| B4-S04 | 1/1 | 139 [139–139] / 139 [139–139] | 139 [139–139] / 139 [139–139] |
| B4-S05 | 1/1 | 10 [10–10] / 10 [10–10] | 10 [10–10] / 10 [10–10] |
| B4-S06 | 1/1 | 23 [23–23] / 21 [21–21] | 23 [23–23] / 21 [21–21] |
| B4-S07 | 1/1 | 102 [102–102] / 106 [106–106] | 102 [102–102] / 106 [106–106] |
| B4-S08 | 1/1 | 74 [74–74] / 74 [74–74] | 74 [74–74] / 74 [74–74] |
| B4-S09 | 1/1 | 0 [0–0] / 0 [0–0] | 0 [0–0] / 0 [0–0] |

[Amostras e energia da série instrumentada](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_CONSOLIDACAO/05_desempenho/profiling/navigation_counts.json>)

## Otimizações preservadas

A regressão OPT-1 cobre coalescência, silêncio no ócio e eventos externos legítimos. OPT-2 revalida identidade e autoridade sob mudança real de estado e conserva invalidações do cache de flush. OPT-3 verifica independência dos predicados ativos em relação ao histórico e preserva os limites dos contadores. OPT-4A verifica a busca única por fonte e a deduplicação de atualização. A B5.3 e os testes B5.4 preservam a preferência orientada a evento, sem processamento por quadro da HUD. OPT-4B permanece adiada.

[Diagnóstico por par e por evento](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_CONSOLIDACAO/05_desempenho/diagnostic.json>) · [Série específica B5](<C:/Projetos/Backups/Dawn_of_Kin_Archive_Local/evidencias/R-03B/B5_4_CONSOLIDACAO/05_desempenho/specific_index.jsonl>)

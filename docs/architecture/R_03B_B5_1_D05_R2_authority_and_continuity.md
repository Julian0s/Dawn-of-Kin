# Dawn of Kin — R-03B B5.1 — Decisões da D-05 R2

O proprietário homologou definitivamente o planejamento B5.0 no commit `d792c462dae7fe1daa5e5f9c55d1e303eca77aeb`, decidiu Q01–Q07 e autorizou a implementação do núcleo B5.1. Esta seção é a leitura operacional das decisões para a B5. As alternativas, recomendações e perguntas do planejamento original permanecem como histórico. [Planejamento B5.0](R_03B_B5_0_D05_R2_individual_work_continuity_PLAN.md)

## Decisões aprovadas

| Decisão | Comportamento da B5 |
| --- | --- |
| D-05 R2 | Preferência individual inicialmente desligada em membros aptos da Casa Fundadora. Moradores comuns mantêm autonomia. Desligar preserva trabalho, ordem, reserva e custódia. Ligar no ócio permite tarefas elegíveis sem espera. Após chegada bem-sucedida de um movimento pessoal, a preferência efetiva ligada inicia 10 s de simulação. Desligada, a unidade permanece no destino. |
| Q01 B | Continuidade de coleta por categoria na região, inclusive entre grupos autorizados. Esgotamento natural e falta de vaga preservam o contexto. A tarefa seguinte depende de autorização, possibilidade de trabalho e distribuição normal. Ao cancelar explicitamente todo o trabalho restante da categoria, o contexto termina. |
| Q02 A | A ordem de construção mantém suprimento, transporte, montagem e devolução do canteiro atual. Nova obra depende de nova ordem. Ao terminar, fundador ligado pode voltar a disputar tarefas comunitárias de coleta. |
| Q03 B | Coleta pessoal legítima iniciada pelo clique direito instala contexto de sua categoria, inclusive com retorno desligado. Redirecionar o trabalho para outra categoria substitui o contexto quando a nova coleta começa efetivamente. Autorizar pela barra preserva a distinção coletiva. |
| Q04 B | Entrega pessoal legítima conserva um contexto anterior válido. Unidade sem contexto permanece sem contexto após entrega. Esta decisão substitui a proposta histórica de encerrar a atividade na entrega pessoal da §10 da B5.0. O gesto público de entrega isolada segue fora desta etapa. |
| Q05 A | Fundador retido com retorno desligado recusa nova recuperação automática ociosa. Preservar recuperação em curso e T1b do próprio canteiro cancelado. Admissão explícita legítima continua possível durante a espera ou retenção, sem mudar a preferência. `entry.manual` e a custódia continuam sob autoridade econômica. |
| Q06 A | Movimento realmente iniciado e depois malsucedido libera trabalho elegível quando ligado e mantém retenção quando desligado, sem espera. Tentativas recusadas ou falhas anteriores ao início efetivo preservam a continuidade válida. O antecessor já cancelado segue terminal. |
| Q07 A | Configuração por unidade. A B5.1 fornece contrato e evento de domínio. O card interativo é da B5.3. |

**SUBSTITUÍDO.** Retorno obrigatório da versão anterior e calibração humana 3/8/15 s. Manter os valores como evidência histórica e opções técnicas isoladas quando necessários. A proposta revogada de interromper o trabalho apenas por desligar o interruptor fica fora da regra vigente.

## Contratos do núcleo

A `Unit` possui a preferência e o contexto de categoria e região vinculados ao mundo da sessão. A definição permanece um recurso de identidade e aptidão. Continuam separados o modo nominal de controle e a disponibilidade efetiva por tarefa. A disponibilidade também depende de idade, origem, ordem, guarda regional, bloqueio de transação, vaga, autoridade da tarefa e exclusões legítimas.

| Fronteira | Autoridade preservada |
| --- | --- |
| F01 | Leitura viva da política por tarefa. Lease real registra o início aceito e somente o commit do Board confirma continuidade comunitária. Mudança de preferência anterior à instalação pode bloquear o mesmo lease. Depois que a Unit assume a ordem e executa `start()`, variar a preferência não a cancela. |
| F02 | Recuperação continua vinculada ao registro de custódia e ao despachante regional legítimo. T1a ociosa respeita retenção. T1b exige o canteiro exato cancelado. T1c preserva a entrada explícita. Uma falha técnica de recuperação pode ser retomada pelo evento seguro do mesmo registro, enquanto a revisão original e a ausência de interrupção manual continuarem comprovadas. As guardas de transação, domínio, ordem e revisão continuam aplicáveis. |
| F03 | Preferência isolada não cria causa de interrupção nem muda revisão de ordem. O contexto só é escrito após revalidar a autoridade da transição efetiva. Preservar término em física/síncrono, recusa inicial/tardia, dois eventos e uma única causa comprometida. |
| Temporizador | Somente para espera efetiva após chegada com a preferência ligada. One-shot, lazy, pausável, token e revisão. Alterar preferência para desligada durante a espera cancela esse timer. Ligar após isso disponibiliza diretamente. |

No futuro T3.8, reavaliar persistência pela identidade estável da unidade, preferência, categoria/região válidas e tempo de espera simulado restante. Timers, callbacks, referências de mundo, leases e caches são reconstruídos conforme a autoridade do mundo carregado. O plano não introduz esquema de save.

Antes do encerramento autorizado da R-03B, reconciliar formalmente GDD v1.3, Roadmap e passagens da B0 sobre retorno obrigatório/calibração. O protocolo HB da B4-R2.5 continua evidência histórica. A validação futura usa o protocolo HB5 e o prazo aprovado de 10 s. P-REC-1–4, D2.2 e a exceção de desempenho exclusiva da R-03A mantêm suas fronteiras. B4-A01 permanece aberto, OPT-4B permanece adiada e R-03C permanece bloqueada.

---

## Adendo de Consolidação Documental Final (`01/12/2026`)

- **Reconciliação expressa de nomenclatura `Q04`:** enquanto materiais preliminares de deliberação registraram a escolha aprovada de entrega pessoal como `Q04 A`, este documento técnico e os relatórios subsequentes (`B5.1-R1` @ `b323368` e `B5.4`) a registraram como `Q04 B` (em oposição à proposta da §10 da `B5.0` de encerrar a atividade). Fica formalmente reconciliado que prevalece exclusivamente a semântica normativa homologada e implementada (`UnitOrder.InterruptionCause.PERSONAL_DELIVERY = 5`): **a entrega pessoal preserva um contexto produtivo válido quando já existente (sem gerar exclusão), mas não cria um contexto produtivo novo quando inexistente**.
- **Homologações e encerramentos posteriores nesta branch (`feat/r-03b-founding-house-control-mode`):** `B5.4-R1` (`72ced25`) definitivamente homologada e `HB5-A01` encerrado; aceite humano **`HB5`** (`8/8` cenários e `78/78` verificações) homologado; investigação complementar **`B4-A01.1`** aceita com ressalvas e **`B4-A01` formalmente encerrado** mediante exceções individualizadas e gates em [KNOWN_ISSUES.md](../KNOWN_ISSUES.md) §7; retirada dos instrumentos temporários homologada no commit `3af25ebee44860f277437b5c6915ca135a438dd9`; `OPT-1`–`OPT-4A` preservadas; `OPT-4B` adiada; `R-03B` aguardando validação integral final e homologação integral; `R-03C` ainda bloqueada. Ver [R_03B_DOCUMENTARY_CONSOLIDATION_REPORT.md](R_03B_DOCUMENTARY_CONSOLIDATION_REPORT.md).

# R27.4 — Decisão de arquitetura para golfadas aeradas (inclui a formulação da estratégia C e as transições)

## 1. Pergunta

A R27.3 concluiu "frente única INSUFFICIENT" e especificou a estratégia C (células de golfada aerada com Bendiksen
espelhado entre a frente e a junção) como extensão mínima para T3C05. O prompt desta rodada exige não tomar C como
obrigatória apenas porque H7R não existia.

## 2. Teste discriminante

| caso | arquitetura atual + H7R (sem C) | conclusão |
|---|---|---|
| T3C05 (janela) | **concluída** | a falha era a configuração da face, não a topologia |
| T3C11 (desde t = 0) | passa os 102,06 s; para em 102,165 s em **H4** com gás do oleoduto para o riser | a região envolvida é **estratificada** (sem golfada aerada no oleoduto): C não altera nada nesse mecanismo |
| demais janelas | ver `CRITICAL_WINDOWS_COMPARISON.csv` | — |

Contraexemplo procurado (configuração que a frente única não representa): nas corridas desta rodada a região aerada
da solução H7R existe só **dentro do leque da face**; o fluxo `F(U_A)` entra na última célula do oleoduto, que continua
estratificada e absorve o gás (α da célula 51 de T3C05 oscila entre 0,84 e 0,88; o líquido que cai do riser volta pelo
oleoduto como camada estratificada a −2…−4 m/s). Nenhuma parada foi atribuída à falta de células aeradas.

## 3. Comparação

| critério | A — frente única + configurações locais (H7R) | B — múltiplas frentes | C — células aeradas atrás da frente |
|---|---|---|---|
| capacidade física demonstrada | T3C05 resolvido; T3C11 passa a falha da junção reversa | não testada | não testada |
| conservação | fluxo único por face | exige remapeamento por frente | exige RH completa na frente e remapeamento com `U₂ ≠ 0` |
| positividade | `BOUND`/`ACTIVE_SET` já qualificados | idem + frentes | idem + fechamento espelhado nas células |
| custo de implementação | feito | alto | médio-alto (frente com três saltos, `front_split` com estado aerado) |
| risco de regressão | baixo (opt-in, contadores) | alto | médio |
| inconsistência conhecida | o estado `U_A` da face usa o fechamento espelhado, a célula vizinha o estratificado (salto de fechamento na face, como na junção oleoduto/riser) | — | elimina essa inconsistência quando a região aerada for extensa |

## 4. Decisão

**Arquitetura A (frente única + H7R).** `STRATEGY_C_NECESSITY = NOT_PROVEN`: nenhuma falha observada é removida por C;
a falha remanescente de T3C11 é do fechamento estratificado. `STRATEGY_C_IMPLEMENTATION = NOT_REQUIRED` nesta
rodada. C volta a ser candidata se uma corrida mostrar a região aerada se estendendo por várias células com o
fechamento estratificado fora do seu domínio (critério observável: célula do oleoduto com fluxo de gás negativo e
α < 0,5 por mais de um ciclo).

## 5. Formulação de C (registro para a próxima rodada; não implementada)

Para cada célula `front_cell < i ≤ N_pipe`: variáveis conservativas da célula (mesmas três equações com inércia),
fechamento `BENDIKSEN_MIRROR` quando `U₂(i) > 0` e `CLOSURE_LIQUID` quando `U₂(i) = 0` exato (transição pela massa de
gás, não por limiar de α); frente com os três saltos de Rankine–Hugoniot e `U₂*` livre; remapeamento conservativo das
três quantidades quando a frente muda de célula (o de hoje já é conservativo para `U₂ = 0`); Jacobiano com o mesmo
estêncil (a frente continua ocupando uma célula); restart: o rótulo de fechamento por célula é função do estado
(`U₂ > 0`), não precisa ser serializado.

Transição estratificado–intermitente: não implementada. Um classificador local exigiria um critério físico
(Taitel–Dukler / estabilidade de Kelvin–Helmholtz) com transição contínua do fluxo; a evidência de §3 de
`H7R_ROOT_CAUSE.md` (campo acústico do fechamento estratificado quase singular) sugere que a fronteira de validade do
fechamento estratificado é atingida em T3C11 — hipótese a qualificar.

## 6. Transições topológicas qualificadas nesta rodada

| transição | onde | evidência |
|---|---|---|
| estratificado → ponte (H7) → ponte aerada (H7R) → abertura (H4) | T3C05, T3C11 | contadores e eventos de frente; 9 selos/8 rupturas na janela T3C05 |
| ponte aerada → ponte líquida (H7R → H7) | T3C05 | continuidade do fluxo em `u_g(U_M) = 0` (derivação); H7R e H7 alternam na janela (283 soluções H7R; o registro amostrado `junction_transmission.csv` mostra só 4 e 7 nas saídas — a sequência exata 10 ↔ 7 não foi registrada) |
| esvaziamento/reenchimento de células do riser | todas as janelas | herdado da R27.3 |

`SINGLE_FRONT_ARCHITECTURE = NOT_PROVEN` (insuficiência não demonstrada depois de H7R); `AERATED_SLUG_ARCHITECTURE =
PARTIAL`; `TOPOLOGY_TRANSITIONS = PARTIAL`.

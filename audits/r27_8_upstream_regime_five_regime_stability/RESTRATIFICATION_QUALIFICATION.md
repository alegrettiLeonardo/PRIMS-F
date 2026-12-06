# R27.8 — Reestratificação sem histerese arbitrária

## 1. O que se exige

Uma célula (ou o traço) que deixa o estratificado deve poder voltar a ele quando o critério físico o indicar, sem
contagem de passos, tempo de permanência ou faixa de histerese. A R27.7 falhava nisso: a deriva era absorvente (prova
em [BURR_TD_FEEDBACK_ROOT_CAUSE](BURR_TD_FEEDBACK_ROOT_CAUSE.md)).

## 2. Mecanismo da R27.8

Com `burr_probe_basis='FLOW_RATES'`, a decisão de uma célula em deriva é uma função do estado aceito: o equilíbrio
estratificado das suas vazões é estável por Taitel–Dukler → estratificado. Não há memória além do fechamento em uso,
que só define de onde vêm as vazões (G_l, G_g da célula sob esse fechamento). A decisão é reavaliada a cada início de
passo e no estado convergido (`regime_max_updates`), como na R16. A troca é conservativa: U fica fixo, e os fluxos de
face são únicos.

## 3. Evidência (`regime_flow_rates.csv`, `r278_flow_audit.py`)

| corrida | células em deriva (máx.) | idas da última célula do oleoduto para deriva | voltas ao estratificado | traço: tempo em deriva | observação |
|---|---|---|---|---|---|
| D8_T3C02_J1_DIAG (base STATE, R27.7) | 51 | 1 | **0** | 335 s de 400 s | absorvente; todas as células em deriva eram estáveis pelas vazões em todos os 5 362 passos |
| J5_T3C11 (BURR_TD + FLOW_RATES) | 1 | 2 | **1** | 0,34 s | reversível: a última célula vai para deriva em 102,2315 s, volta ao estratificado em 102,2377 s (passo seguinte, vazões estáveis) e retorna à deriva em 102,2439 s, imediatamente antes da parada 9623 |
| J5_T3C02 / J4_T3C02 | 0 (na escrita do início do passo) | 0 | — | 0 s | as 75 novas tentativas com o traço em deriva voltaram ao estratificado pela sonda do estado convergido |
| J3_T3C02, J3_T3C11, K8_* | 0 | 0 | — | 0 | nenhuma célula fica instável pelas vazões. A regra não precisa reestratificar |

Formação do selo preservada: J3_T3C02 forma o selo em todos os 8 ciclos (L_s = 28,88 m ≥ s_t), com o mesmo ciclo SS1
do legado. A seleção pelas vazões não impede o bloqueio, porque o selo não é uma decisão de regime do oleoduto.

## 4. Complemento técnico, frente A (J3 e novas tentativas de J4/J5)

### 4.1 O que significa "T3C02 bit a bit" em J3

É ausência de ação, não transições conservativas. Em J3_T3C02 (`regime_flow_rates.csv`, `junction_trace_regime.csv`,
`run_status.txt`):

| grandeza | J3_T3C02 | K8_T3C11 (até 572,15 s) |
|---|---|---|
| células em deriva (máx. por passo) | 0 | 0 |
| `regime_cell_changes_total` (EST→NE + NE→EST) | 0 | 0 |
| trocas do traço da junção (EST→NE / NE→EST) | 0 / 0 | 0 / 0 |
| tempo em fechamento de deriva (células, traço) | 0 s / 0 s | 0 s / 0 s |
| maior margem Taitel–Dukler das vazões (> 0 = instável) | −18,45 m²/s² | −0,2995 m²/s² (494,40 s) |
| fluxo de gás durante transições | não há transições | não há transições |

A regra J3 nunca foi exercitada: o equilíbrio estratificado das vazões fica estável em todos os passos aceitos. A
identidade bit a bit com o legado em T3C02 é consequência disso, e não demonstra a regra.

### 4.2 Auditoria das novas tentativas de J4/J5 (`junction_trace_regime.csv`, código das linhas 5183–5199 e 5446–5456)

A nova tentativa com o outro fechamento do traço é disparada por uma falha de convergência: Newton rejeitado ou face
da junção sem solução em `prepare_dissipation`. Ela não é disparada por um critério físico. Depois disso, o passo só é
mantido sem inconsistência se a sonda das vazões no estado convergido (`jt_probe`) confirmar o fechamento. Se a sonda
pedir o outro fechamento e ainda houver atualizações, a troca conta como `switches`, que é a troca fisicamente admitida.
Se as atualizações acabaram, o passo é aceito como inconsistente (`inconsistent`), que é um recurso de convergência
contra o critério.

| corrida | novas tentativas | trocas pela sonda (admissíveis) | passos aceitos inconsistentes | EST→NE / NE→EST do traço | tempo do traço em deriva |
|---|---|---|---|---|---|
| J5_T3C02 | 75 | 0 | 1 (64,91 s) | 1 / 1 | 0,0625 s (1 passo) |
| J4_T3C02 | 75 | 0 | 1 (64,91 s) | 1 / 1 | 0,0625 s (1 passo) |
| J5_T3C11 | 19 até a parada (20 no `run_status`) | 3 (101,96 s; 101,975 s; 102,23 s) | 2 | 3 / 2 | 0,402 s |
| J4_T3C11 | 14 até a parada (15 no `run_status`) | 5 | 0 | 0 / 0 | 0 s |

Em T3C02, das 75 tentativas, 74 não convergiram também com o fechamento alternativo e voltaram ao fechamento do
estado aceito com passo menor. A restante foi aceita em deriva contra a sonda (inconsistente) e voltou ao estratificado
no passo seguinte. Em T3C11, as trocas admissíveis existem, mas concentram-se nos 0,5 s anteriores à parada 9623 de
102,24 s.

Conclusão: as tentativas de J4/J5 são um recurso de convergência. Não são mudanças constitutivas físicas. Os únicos
eventos fisicamente admitidos são as trocas pela sonda, e estes ocorrem só junto a uma falha da junção. J5 permanece
experimental.

## 5. Status

`RESTRATIFICATION = PARTIAL` (revisto pelo complemento técnico; antes PASS). O mecanismo é reversível e não tem
histerese, por construção e pelo código. Mas, na candidata (J3/K), nenhuma célula nem o traço saiu do estratificado, e
a reestratificação nunca foi exercitada. Nas variantes com nova tentativa, ela só ocorre junto à falha 9623, e é
precedida de tentativas de convergência. A recuperação de SS1 em J3 não qualifica a reestratificação. Para qualificar,
falta um caso em que a sonda das vazões leve uma célula a NE e depois de volta a EST num estado aceito, sem falha
adjacente.

### 5.1 Texto anterior (mantido para rastreabilidade)

`RESTRATIFICATION = PASS` (mecanismo reversível demonstrado em J5_T3C11; sem histerese; sem estado absorvente em
nenhuma corrida FLOW_RATES). Limitação: nas corridas da candidata (J3/K), nenhuma célula chegou a sair do
estratificado. A reversibilidade foi exercitada só nas variantes com nova tentativa (J5). Em J5_T3C11 houve alternância
deriva → estratificado → deriva em três passos consecutivos, junto à parada. Sem histerese, uma oscilação de regime
passo a passo é possível. Aqui ela acompanhou a falha da junção e não foi a sua causa: J3, sem nenhuma troca, para
na mesma janela (102,165 s). Não foi introduzida histerese, porque isso é proibido sem fundamento.

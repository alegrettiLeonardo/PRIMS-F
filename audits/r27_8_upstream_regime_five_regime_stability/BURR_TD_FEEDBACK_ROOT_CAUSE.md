# R27.8 — Causa da realimentação BURR_TD: deriva absorvente da sonda de Burr no estado

## 1. Hipótese de partida (enunciado da rodada)

Sequência observada na R27.7 em T3C02 e T3C11: reabertura da base → aceleração do gás no traço → critério de Burr
ultrapassado → fechamento não estratificado → penetração contínua → nenhum retorno ao estratificado → amortecimento.
Tratada aqui como hipótese e decomposta em duas perguntas independentes:

- Q1: o que **dispara** a primeira mudança para deriva?
- Q2: por que a deriva **não se desfaz**?

## 2. Q1 — o disparo é uma nova tentativa, não o critério

`junction_trace_regime.csv` de `V5_T3C02_SS1` (R27.7): a primeira mudança 0 → 2 do traço ocorre no passo 1059
(t = 64,911 s), no mesmo passo em que o contador de novas tentativas passa de 2 a 3. `junction_trace_regime_switches = 0`
em toda a corrida: a sonda dentro do passo **nunca** trocou o regime. A troca veio do caminho de nova tentativa (rejeição
do Newton ou falha de `prepare_dissipation` com o traço estratificado, R27.7 binário c). O mesmo padrão aparece em
T3C11 (passo 1414, t = 86,29 s, tentativa nº 10) e em T4C07 N101 (t = 53,53 s, tentativa nº 1).

**Conclusão Q1 (PROVEN pelos registros):** a passagem a deriva na reabertura é um *fallback* numérico (o traço
estratificado não tem solução aceita naquele passo), não uma decisão do critério de Taitel–Dukler.

## 3. Q2 — a deriva é um estado absorvente da sonda R16

A sonda de cada célula (`dynamic_regime_probe`, R16) reconstrói o candidato estratificado **a partir do estado
conservativo U** com o fechamento 1 e aplica Taitel–Dukler a esse candidato. Para uma célula que evoluiu sob o
fechamento de deriva (Bendiksen), U carrega o holdup de deriva. Reinterpretado como nível estratificado, esse holdup
dá um nível alto, área de gás pequena e u_g grande: instável por Kelvin–Helmholtz. O par (estado de deriva, fechamento
de deriva) é autoconsistente, assim como o par (estado estratificado, fechamento estratificado). Isso caracteriza
multiplicidade de soluções autoconsistentes de `k = C(W(U, k))`, com dependência do histórico.

### Teste discriminante

`D8_T3C02_J1_DIAG`: a variante R27.7 exata (mesmo deck, binário `prims_f_r278_a`), com `burr_probe_diagnostics=.true.`.
As decisões não mudam e a trajetória é idêntica à de `V5_T3C02_SS1`: todas as linhas do `monitor.csv` até 399,9 s,
menos o registro final, encurtado pelo horizonte de 400 s. Em cada passo, para cada célula do oleoduto, são avaliadas
as duas bases sobre o **mesmo** estado aceito:

- base de estado (R16): candidato estratificado de U;
- base de vazões: o estado estratificado de equilíbrio que transporta as mesmas vazões mássicas de fase (G_l, G_g) à
  mesma pressão, isto é, o ponto do mapa de Taitel–Dukler.

| t (s) | células em deriva | delas, estáveis pela base de vazões | célula da junção: α(U) / α_s | margem estado / vazões (m²/s²) |
|---:|---:|---:|---|---|
| 64,9 | 1 | 1 | 0,54 / 0,63 | +14,9 / −25,2 |
| 100 | 9 | 9 | 0,15 / 0,63 | +44,7 / −28,0 |
| 190 | 34 | 34 | 0,17 / 0,63 | +47,7 / −27,7 |
| 250–400 | 51 | 51 | 0,04–0,17 / 0,56–0,63 | +15…+48 / −19…−27 |

- Nos 5 362 passos com células em deriva, **todas** as células em deriva são estratificadas-estáveis pela base de
  vazões, com margem de −19 a −28 m²/s², longe do limiar. A base de estado as declara instáveis.
- Nas células no fechamento estratificado, as duas bases dão a mesma decisão em 100 % dos passos (0 divergências em
  6 423 passos). Isso verifica numericamente a identidade derivada em
  [UPSTREAM_REGIME_SELECTION_DERIVATION](UPSTREAM_REGIME_SELECTION_DERIVATION.md) §2.
- A deriva se propaga da junção para montante (1 célula em 65 s, 34 em 190 s, todas as 51 em 250 s). O oleoduto inteiro
  passa a carregar o holdup de Bendiksen (α de 0,04 a 0,25), quando a vazão de entrada de T3C02 corresponde a um
  estratificado estável com α ≈ 0,56.

**Conclusão Q2 (PROVEN):** a irreversibilidade é um artefato da base de estado da sonda de Burr. As vazões locais, que
são as coordenadas em que o critério de Taitel–Dukler foi formulado, dizem estratificado-estável em toda célula em
deriva de T3C02.

## 4. A mesma causa em outros casos

- T3C11 (V5, R27.7): traço em deriva desde 86,3 s (nova tentativa); 8 células junto à junção ficam em deriva até 600 s.
  A oscilação decai.
- T4C07 N101 (`C8_T4C07_N101`, R27.8): traço em deriva desde 53,5 s (nova tentativa) e nunca mais estratificado
  (13 546 passos); até 8 células em deriva; a oscilação decai (classificador: INDETERMINATE, p-p 0,046 bar). Em N51 o
  traço tinha alternado 40 vezes e a corrida dava SS1. A sensibilidade de malha de T4C07 é, portanto, sensibilidade de
  **qual** passo entra no estado absorvente, não discretização da física.
- T3C17 e T4C20: a variante não atua (nenhuma célula nem traço em deriva); o mecanismo não se aplica.

## 5. Ablação

A matriz J0–J5 está em [JUNCTION_SELECTION_ABLATION.csv](JUNCTION_SELECTION_ABLATION.csv). O resultado discriminante
é se a regra que remove a multiplicidade (base de vazões) recupera SS1 em T3C02 sem mudar mais nada.

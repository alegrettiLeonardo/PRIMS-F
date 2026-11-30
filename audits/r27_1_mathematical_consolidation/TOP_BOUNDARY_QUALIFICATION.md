# R27.1 — Contorno do topo do riser (saída): características, refluxo e estado de reservatório

Resultado curto: há **dois** problemas distintos no topo, e nenhum está resolvido.

1. **Retorno de líquido sem dado** (uma característica entrando, o contorno aceita): nas corridas longas da R27 o
   contorno devolve ao domínio 5 % (T3C03) e 17,5 % (T3C12) do líquido que saiu, sem inventário de separador.
2. **Entrada de gás** (duas características entrando, código 3132): em T4C06 a célula de saída chega exatamente a
   `λ₂ = 0`; o estado de reservatório `RESERVOIR` não resolve com nenhuma composição testada.

`TOP_BOUNDARY = FAIL` como qualificação para refluxo: a causa está demonstrada, a solução não existe, e as corridas
já concluídas com reversão na saída (T3C03, T3C12) não são válidas. O regime sem reversão (gás e líquido saindo) não
estava em questão e continua correto.

## 1. Contagem de características na saída subsônica

Autovalores `λ₁ < λ₂ < λ₃` (acústica para baixo, onda de vazio, acústica para cima); saída em `s = L`, característica
entra no domínio se `λ < 0`.

| regime na face | entram | dados necessários | código |
|---|---|---|---|
| `λ₂ > 0` (gás sai), qualquer sinal de `u_l` | 1 (`λ₁`) | pressão `P_s` | fluxo aceito, inclusive com `u_l < 0` |
| `λ₂ < 0` (onda de vazio entra) | 2 (`λ₁`, `λ₂`) | pressão **e** composição do fluido que entra | `outlet_backflow='REFUSE'`: 3132 (`BC_DATA_REQUIRED`); `'RESERVOIR'`: usa `outlet_reservoir_alpha` |
| `λ₂ = 0` | a contagem muda | — | ressonância (Evje & Flåtten 2007, Remark 7: um autovalor cruza zero numa descontinuidade estacionária) |

Para os ramos de Bendiksen `λ₂ = u_g` a menos de `O(κ_l)` (`HYPERBOLICITY_DERIVATION.md` § 4), logo `λ₂ = 0` ⇔
`j = j* = −Ud/C0`. No topo do riser (θ = 76,3°): `j* = −0,2807 m/s` (BBN).

O critério do código (`module_boundary_conditions.f90`, `outlet_incoming_count`) é a contagem acima; não há imposição
de `j_l ≥ 0`, projeção nem piso. Isso foi mantido.

## 2. Retorno de líquido com `λ₂ > 0` — o contorno fabrica um reservatório de líquido

Com uma só característica entrando o problema é matematicamente bem posto com a pressão; a composição na face é a do
interior. Se `u_l < 0` na face, o fluxo de massa de líquido é negativo: **líquido entra pelo topo com a fração de vazio
da última célula**, sem limite de inventário. A conservação global fecha (o livro-razão contabiliza a entrada), mas a
fonte é um reservatório que o modelo não representa.

Medido nas corridas longas da R27 (`evidence/scripts/outlet_ledger.py` sobre `global_balance.csv`;
`evidence/top/outlet_ledger.csv`; conjunto R27, `outlet_backflow='REFUSE'`):

| corrida | janela | líquido pela entrada | líquido que saiu pelo topo | **líquido que entrou pelo topo** | fração do que saiu | tempo com entrada | taxa máxima de entrada | gás que entrou pelo topo | passos com 2 características |
|---|---|---|---|---|---|---|---|---|---|
| R27_T3C03_R | 1601–4270 s (7,5 ciclos de 353,5 s) | 1500,0 kg | 1595,2 kg | **80,4 kg** (10,7 kg/ciclo) | 5,0 % | 203,9 s | 0,506 kg/s | 0 | 0 de 44 080 |
| R27_T3C12_R | 801–1500 s (6,3 ciclos de 111,0 s) | 423,4 kg | 499,6 kg | **87,6 kg** (13,9 kg/ciclo) | 17,5 % | 189,7 s | 0,556 kg/s | 0 | 0 de 11 446 |

- A taxa máxima de entrada pelo topo é da ordem da vazão de líquido da entrada do oleoduto (0,562 e 0,605 kg/s).
- O inventário total de líquido do sistema em T3C03 é ~68 kg: o topo devolve por ciclo ~16 % do inventário.
- Em T3C12 a amplitude e o período do ciclo (classificado SS1, fora do domínio na R27) são, portanto, função de um
  reservatório não modelado. **Esses dois resultados não podem ser usados como validação.**
- Nenhum passo teve duas características entrando: o código 3132 não ocorre nessas corridas; o defeito é silencioso
  (só o evento 2 do `domain_monitor`, `OUTLET_REVERSAL`, o registra).

### 2.1 O mesmo defeito domina as janelas da ablação

Os fixtures são, por construção, os estados em que as corridas da R26 pararam — a fase de queda do líquido depois da
descompressão. Livro-razão da saída em cada janela (`CLOSURE_ABLATION.csv`, colunas `liquid_in_inlet_kg`,
`liquid_entering_top_kg`, `time_liquid_entering_top_s`):

| configuração | janelas concluídas | líquido que entrou pelo topo / líquido da entrada do oleoduto (soma das janelas concluídas) |
|---|---|---|
| BBN LINEAR, R27 | 6 de 11 | 61,4 kg / 76,3 kg = 0,80 |
| BBN SMOOTH | 6 de 11 | 61,3 / 76,3 = 0,80 |
| BBN_SIN2 SMOOTH | 6 de 11 | 61,1 / 76,3 = 0,80 |
| B1984 SMOOTH | 7 de 11 | 73,9 / 85,4 = 0,87 |
| B1984 SMOOTH + descendente | 8 de 11 | 85,6 / 89,7 = 0,95 |
| B1984 VBHERM | 8 de 11 | 88,2 / 95,8 = 0,92 |
| B1984 VBHERM + descendente (V6) | **11 de 11** | **132,9 / 116,9 = 1,14** |

- **Em 64 de 64 janelas concluídas** (todas as configurações) entra líquido pelo topo; a razão para a alimentação do
  oleoduto vai de 0,53 a 2,43 por janela (T3C05 com V6: 15,8 kg pelo topo contra 6,5 kg pela entrada, durante 27,1 dos
  29,9 s; taxa máxima 0,71 kg/s). Gás entrando: zero em todas (uma característica entrando em todos os passos).
- 17 kg em 30 s equivalem a ~8 m de tubo do riser cheio de líquido vindo de fora do domínio.
- **Nenhuma janela concluída está dentro do domínio qualificado.** A ablação mede robustez numérica num regime em que
  o contorno do topo fornece um reservatório não modelado; não mede validade física. A configuração que conclui tudo
  (V6) é também a que mais líquido recebe do contorno: a regra descendente desloca `j*` e o contorno nunca recusa.
- Se a bancada tem ou não líquido disponível acima do topo do riser (separador com nível, trecho horizontal) é um
  **dado de geometria** que a rodada não tem. Sem ele não se pode dizer que o retorno é não físico — só que o modelo o
  fornece sem limite e sem dado.

### 2.2 Alcance na baseline R26 (só leitura; a baseline não foi alterada)

O mesmo livro-razão sobre as 49 corridas `M26*` da R26 (`evidence/scripts/r26_ledger.py`,
`evidence/top/r26_baseline_outlet_ledger.csv`):

| corridas concluídas (status 0) | sem líquido entrando pelo topo | com líquido entrando pelo topo |
|---|---|---|
| 19 | 14 (T3C02, T3C14, T3C16, T3C19_R, T3C20, T3C21, T4C10, T4C12, T4C13, T4C14, T4C15, T4C18, T4C19, T4C20) | **5**: T4C16 (148,3 kg; 15,9 % do que saiu; 36 % do tempo), T4C03 (96,7 kg; 10,3 %; 29 %), T4C07_R (53,4 kg; 7,4 %; 23 %), T3C15 (25,4 kg; 1,8 %; 23 %), T3C18 (5,9 kg; 0,4 %; 14 %) |

- 14 das 19 corridas concluídas da baseline **não** têm o defeito: nelas o contorno do topo opera no regime correto
  durante toda a corrida.
- Nas outras 5, período e amplitude foram obtidos com um reservatório de líquido implícito no topo. A concordância
  delas com a referência (BBN 2010) não é evidência de validade do contorno — a referência pode ter a mesma hipótese
  de saída; isso não foi verificado.
- Das 30 corridas que pararam, 23 já tinham líquido entrando pelo topo antes da parada (0,15 a 8 kg).
- Recomendação: marcar essas 5 na matriz da baseline como "concluída com reversão na saída" numa próxima rodada
  (decisão do responsável; a baseline R26 foi mantida intacta aqui).

O que a literatura diz:

- Fabre et al. (1990): a velocidade do líquido calculada no nível chega a −0,1/−0,2 m/s durante a descompressão —
  líquido caindo **dentro** do riser é físico; o separador do experimento é "projetado para que não ocorra sifonamento".
- Masella et al. (1998): tratam o retorno de líquido na saída do modelo de deriva com uma **célula fictícia na saída
  com escoamento monofásico de gás** (paráfrase; conferir a redação exata no artigo antes de citar).
- Mokhatab (2007), riser em catenária: sem um trecho horizontal de 3 m no topo a simulação dá "retorno excessivo de
  líquido, não físico"; a pressão de saída (±3 %) altera o ciclo.
- Bendiksen (1984) mede bolhas isoladas em tubo cheio de líquido: **não informa nada** sobre o topo do riser; o
  refluxo no topo não é excluído nem confirmado por ele.

## 3. Entrada de gás (`λ₂ < 0`): T4C06

Último estado aceito de T4C06 (t = 95,7263 s, passo 1585), replay independente
(`evidence/top/T4C06_last_accepted.json`, T_gás do deck 292,15 K):

| célula | θ | α | j (m/s) | u_l (m/s) | u_g (m/s) | j/j* |
|---|---|---|---|---|---|---|
| 102 | 75,8° | 0,614 | −0,3210 | −0,761 | −0,0451 | 1,133 |
| 103 | 76,1° | 0,609 | −0,3212 | −0,748 | −0,0468 | 1,139 |
| **104 (saída)** | 76,3° | 0,602 | **−0,2807** | −0,706 | **+5,5·10⁻⁷** | **0,999998** |

Toda a coluna desce (`u_l < 0` nas 51 células do riser); em 18 células o gás já desce (`u_g < 0`). A célula de saída
está **exatamente** no ponto de estagnação do gás. O passo seguinte exigiria `λ₂ < 0` na face: é o cruzamento
`λ₂ = 0`, não uma falha numérica do contorno. É o análogo, no topo, do limite `j* = −0,376 m/s` da junção
(`JUNCTION_REFLUX_QUALIFICATION.md`).

`RESERVOIR` nesse estado (`TB_T4C06_*`, +20 s pedidos; `CLOSURE_ABLATION.csv`):

| α_res | BBN LINEAR (R27) | o que acontece |
|---|---|---|
| 0,50 | 6000 em t₀; 98 propostas, todas 3132; 9 avaliações do reservatório | o estado de reservatório com `j` do candidato tem `λ₂ > 0`: "sairia de novo" — composição incompatível com a entrada |
| 0,80 | 6000 em t₀; 146 propostas aceitas pelo contorno (status 0); 160 avaliações | o contorno deixa de recusar, mas o Newton não converge (última proposta com norma 1,9·10⁻⁷, Δt mínimo 6,4·10⁻⁸ s). Hipótese não testada: o estado da face troca de forma descontínua em `λ₂ = 0` (composição interior ↔ α_res) e o jacobiano do contorno não contém a troca |
| 0,95 | 6000 em t₀; 104 propostas, todas 3133 (`BC_SPECTRUM_INVALID`); 0 avaliações | α_res > α_c: o estado de reservatório é não hiperbólico. **Gás puro (o que o separador contém) não é representável** — é o limite de gás ausente (`MONOPHASIC_LIMITS.md`) |

O mesmo fixture por variante, sem e com `RESERVOIR`:

| variante | `j*` no topo | sem `RESERVOIR` (`REFUSE`) | α_res = 0,50 | α_res = 0,80 | α_res = 0,95 |
|---|---|---|---|---|---|
| BBN LINEAR (R27) | −0,281 m/s | 6000 em t₀ (3132) | 6000 em t₀ (3132) | 6000 em t₀ (Newton) | 6000 em t₀ (3133) |
| BBN SMOOTH | −0,281 | 6000 em t₀ (3132) | não executado | não executado | não executado |
| BBN_SIN2 SMOOTH | −0,282 | 6000 em +0,01 s | não executado | não executado | não executado |
| B1984 SMOOTH, B1984 VBHERM (`ABS`) | −0,273 | 3132 em t₀ (na montagem: o estado aceito já tem `λ₂ < 0` com esta forma) | VBHERM: **completa +20 s**, 1 397 avaliações do reservatório | VBHERM: 6000 em +0,36 s, 3 230 avaliações | VBHERM: 3133 em t₀ |
| B1984 SMOOTH + regra descendente | −0,331 | **completa +20 s** (480 passos com reversão na saída; 10,5 kg de líquido entram pelo topo contra 4,3 kg da entrada) | completa, 0 avaliações | completa, 0 avaliações | completa, 0 avaliações |
| B1984 VBHERM + regra descendente (V6) | −0,331 | completa +20 s (mesmos números) | não executado | não executado | não executado |

- Com a regra descendente a coluna (`j` ≈ −0,28 a −0,32 m/s) não chega a `j*` = −0,331 m/s na janela: o reservatório
  nunca é acionado e a corrida passa. A diferença entre parar e passar é **15 % em `j*`**, da ordem da incerteza do
  próprio coeficiente (§ 4 de `JUNCTION_REFLUX_QUALIFICATION.md`: as formas erram a estagnação medida em −5° por 10–16 %).
  O que T4C06 faz depois da janela não foi verificado.
- `RESERVOIR` com α_res = 0,5 funciona com uma forma e é recusado com outra; com 0,8 falha nas duas; com 0,95 é
  inválido nas duas. O resultado depende de um parâmetro sem fonte física (a composição do separador é gás).

Nos outros fixtures da matriz (`TB_T3C11`, `TB_T3C12`, `TB_T3C03`, janelas de 20–30 s) `RESERVOIR` **não foi
acionado** (`outlet_reservoir_evaluations = 0`): essas corridas terminam iguais às sem `RESERVOIR` e não testam o
contorno. Ficam na tabela como controle negativo; a leitura inicial "RESERVOIR faz T3C11 passar" estava errada — T3C11
passa por causa de `BRACKET` (ablação), não do contorno.

## 4. Classificação

| item | classe | situação |
|---|---|---|
| contagem de características | correta | mantida |
| retorno de líquido com `λ₂ > 0` | **limitação de modelo** (reservatório de líquido implícito, sem inventário) | quantificada; não corrigida |
| 3132 em T4C06 | **limitação de modelo** (cruzamento `λ₂ = 0` na saída + falta de estado de gás) | causa demonstrada; `RESERVOIR` não resolve |
| `RESERVOIR` com α_res < α_c | estado de entrada arbitrário (não é o do separador) | não usar como solução |
| `RESERVOIR` com α_res → 1 | impossível com os ramos de Bendiksen | depende do limite de gás |

## 5. Alternativas conservativas (analisadas, não implementadas)

| alternativa | o que exige | avaliação |
|---|---|---|
| A. célula fictícia de gás na saída (Masella 1998) | fechamento com limite de gás (`α C0 → 1`, `Ud → 0`): variante 5 | a mais simples; resolve os dois problemas (o líquido que volta é só o que existe no domínio); bloqueada pelo limite de gás |
| B. estender o domínio: trecho horizontal no topo + separador com inventário (Mokhatab 2007; opções de separador concentrado da R24/R25, opt-in) | geometria do topo e do separador do experimento; controle de nível | fisicamente a mais fiel; o volume de líquido que pode voltar passa a ser um dado medido; precisa dos dados da bancada |
| C. limitar o fluxo de líquido que entra a um inventário rastreado do topo | um inventário `M_topo(t)` conservado | equivale a B com separador de volume nulo; com `M_topo = 0` vira a imposição artificial `j_l ≥ 0`, que **não** foi adotada |
| D. tratamento do cruzamento `λ₂ = 0` (troca contínua do estado da face, jacobiano da troca) | necessária em A e B para o Newton | independente das anteriores; provavelmente o que falta ao `RESERVOIR` com α_res = 0,8 (hipótese do § 3) |

Recomendação: A + D depois do limite de gás, com B como referência física quando a geometria do topo estiver
disponível. Nenhuma foi implementada: A depende de mudança de modelo (decisão do responsável), B de dados.

## 6. T3C03, T3C12 e as variantes

- T3C03 e T3C12 com o conjunto R27 completam (R27), mas com o retorno de líquido do § 2: **fora do domínio**.
- Janelas de 20–30 s a partir dos fixtures, por variante: `CLOSURE_ABLATION.csv` (colunas
  `steps_outlet_reversal_event2`, `outlet_reservoir_evaluations`). A coluna de reversão na saída mostra, para cada
  variante, quantos passos da janela tiveram `j_out < 0`.
- A forma `B1984` muda `j*` no topo (θ = 76,3°) de −0,281 m/s (BBN) para −0,273 m/s (`ABS`) ou −0,331 m/s (regra
  descendente, `C0 = 0,98`): desloca o cruzamento `λ₂ = 0`, não o elimina.

## 7. O que não foi feito

- Nenhuma alternativa do § 5 implementada.
- O livro-razão do § 2 não foi refeito com as variantes (precisaria de corridas longas; a campanha não foi iniciada).
- Sensibilidade à pressão de saída (Mokhatab: ±3 %) não testada.

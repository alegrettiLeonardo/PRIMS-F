# Qualificação do classificador de regimes (P0.4)

## Classificador

`validation/diagnostics/ss1_mesh_20261123/evidence/r26/tools/r26_classify.py`, critérios congelados em
2026-11-28 antes de qualquer resultado do mapa R26 (`CRITERIA_R26.json`, SHA-256 `abfcc863…`). A R27 **não altera**
regras nem limiares; só os qualifica e acrescenta categorias de término do R27 (monitor de domínio).

## Definições adotadas e fontes

| Categoria | Critério implementado | Base física |
|---|---|---|
| STABLE | corrida completa; P_b pico a pico no último quarto < 0,005 bar, não crescente, base nunca bloqueada | estabilidade assintótica da solução estacionária |
| SS1 | ciclo-limite estabelecido (5 ciclos consecutivos com ΔT ≤ 1 %, ΔA ≤ 2 %); base bloqueada em todos (vazão de gás na base ≤ 10⁻⁴ da vazão de entrada por ≥ max(1 % T, 1 s)); L_s ≥ s_t = 12,5463 m | BBN 2010 p. 643–644 (após Wordsworth et al. 1998) e p. 656: L_s = ∫ j_l no topo durante o bloqueio |
| SS2 | idem, L_s < s_t | idem |
| SS3 | ciclo estabelecido **sem** bloqueio | BBN 2010 p. 657 (o modelo 1-D não separa SS3 de OSC) |
| OSCILLATORY | instável sem ciclo estabelecido até t_cap = max(3600 s, 12 T) | — |
| INDETERMINATE | evidência insuficiente: corrida curta, ou bloqueio só em parte dos ciclos estabelecidos | exigido pelo P0.4 |
| NUMERICAL_FAILURE / CONSTITUTIVE_LIMIT | corrida não completada; constitutiva se o status traz CLOSURE, CHEXAL, 1071, CCFL, NO_ROOT ou DOMAIN | uma parada **nunca** é estável |

Indicadores físicos usados: bloqueio e penetração de gás na base (vazão de gás na base), comprimento da golfada (j_l no
topo integrado no bloqueio), período e amplitude entre mínimos de P_b, persistência (ciclos estabelecidos após 25 % da
corrida e ≥ 150 s), inventário de líquido do riser (fração perdida por ciclo, informativa), penetração da frente no
oleoduto (x_max, informativa). Blowout/blowdown e refluxo não entram na decisão; o refluxo no topo é registrado pelo
monitor de domínio R27 (`domain_events.csv`).

Distinção pedida: a **estabilidade linear** (autovalores do estacionário discreto, mapa linear da R26) e o
**comportamento assintótico não linear** (este classificador) são avaliados separadamente; a classificação física
experimental é a das Tabelas 3–4 de BBN 2010. Nenhuma é inferida da outra.

## Testes (`tests/test_regime_classifier.py`, 12 PASS)

Diretórios sintéticos com regime conhecido por construção (P_b, vazão de gás na base, j_l no topo, inventário):

| Teste | Esperado | Resultado |
|---|---|---|
| hash dos critérios = congelado | igual | PASS |
| transiente amortecido | STABLE | PASS |
| ciclo com bloqueio, L_s = 1,6 s_t | SS1, T = 80 ± 0,5 s | PASS |
| ciclo com bloqueio, L_s = 0,5 s_t | SS2 | PASS |
| ciclo sem bloqueio | SS3 | PASS |
| oscilação crescente até 3700 s | OSCILLATORY (não ciclo-limite) | PASS |
| corrida de 300 s | INDETERMINATE | PASS |
| bloqueio em ciclos alternados | INDETERMINATE | PASS |
| parada 9623 com P_b constante | NUMERICAL_FAILURE (nunca STABLE) | PASS |
| parada com Chexal 1071 | CONSTITUTIVE_LIMIT | PASS |
| parada do monitor de domínio (R27, 9951) | não STABLE | PASS |
| período em 35, 80 e 150 s | ± 0,5 s | PASS |

## Limitações

- O classificador não separa SS3 de OSC (limite do modelo 1-D, BBN 2010 p. 657); "SS3" aqui é um ciclo sem bloqueio.
- O limiar de bloqueio (10⁻⁴ da vazão de entrada) e o de estabilidade (0,005 bar) são convenções numéricas fixadas
  antes dos resultados; a sensibilidade a eles não foi reavaliada (mudá-los agora seria escolha retrospectiva).
- Uma parada do monitor de domínio (`OUTSIDE_QUALIFIED_DOMAIN`) aparece como CONSTITUTIVE_LIMIT pelo token DOMAIN; a
  matriz R27 a reporta com a categoria do monitor.

**Veredito P0.4: PASS** (critérios físicos consistentes com as definições adotadas, categoria INDETERMINATE presente,
paradas nunca classificadas como estabilidade).

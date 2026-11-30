# R27.1 — Variantes constitutivas da família Bendiksen (fechamento de deriva do riser)

Estado: **experimental, opt-in**. O padrão (`closure_riser=2`, sem chaves novas) é idêntico bit a bit ao binário final da
R27 (monitor, campos, conservação, junção, ledger e restart em 60 s do caso SS1; ver `REGRESSION_REPORT.md`).
Commit das variantes: `df07ecc`. Nenhuma variante foi promovida ao caminho padrão.

## 1. Forma comum

`u_g = C0(Fr,θ)·j + Ud(Fr,θ)`, `Fr = |j|/√(gD)`, com um ramo baixo `(C0L, UdL)` e um ramo alto `(C0H, UdH)`.
`j` é a velocidade superficial total (volumétrica) da mistura; `u_g` é a velocidade média do gás (velocidade da bolha
longa na leitura de escoamento pistonado); a velocidade do líquido à frente da bolha é `u_l = (j − α u_g)/(1−α)`.
As três não são intercambiáveis: Bendiksen (1984) correlaciona a velocidade da bolha com a velocidade média do
**líquido** `v_L` a montante (tubo cheio de líquido à frente da bolha, logo `v_L = j`).

| chave `bendiksen_form` | ramo baixo | ramo alto | origem |
|---|---|---|---|
| `BBN` (padrão) | `C0 = 1,05 + 0,15 sen θ`; `Ud = √(gD)(0,35 sen θ + 0,54 cos θ)` | `C0 = 1,20`; `Ud = 0,35 √(gD) sen θ` | Baliño, Burr & Nemoto (2010), eqs. 32–36, como implementado desde a R13 |
| `BBN_SIN2` | igual, com `sen²θ` em `C0` | igual | mesma tabela de coeficientes, só `sen → sen²`. Coincide com a forma do OLGA (Bendiksen et al., 1991) transcrita na tese de Malekzadeh (2012), eqs. 3.21–3.22 (fonte secundária). **Não é uma reprodução integral de Bendiksen (1984).** |
| `B1984` | `C0 = c0h + (c0v − c0h) sen²θ`; `Ud = √(gD)(v0v sen θ + v0h cos θ)` | `C0 = c0v`; `Ud = v0v √(gD) sen θ` | Bendiksen (1984): Eq. 10 (composição `v0 = v0ʰ cos θ + v0ᵛ sen θ`), Fig. 11 (`sen²θ`), Eq. 5 (ramo alto), recomendações da p. 476 |

Coeficientes da forma `B1984` (chaves `bendiksen_b1984_c0h/c0v/v0h/v0v`), valores padrão para D ≈ 5 cm:
`c0h = 1,00`, `c0v = 1,20`, `v0h = 0,471` (0,33 m/s medidos em D = 5 cm), `v0v = 0,35` (Eq. 11; correção de tensão
superficial da Eq. 12 < 1 % para Σ ≈ 0,01). O coeficiente horizontal **depende de D e da tensão superficial**: 0,371 em
D = 2,42 cm (Tabela 1), 0,471 em D = 5 cm, contra 0,54 de BBN (limite invíscido de tubo grande). A correlação de Weber
usada por Petalas & Aziz (tese de Malekzadeh, eq. 2.39), `0,54 − 1,76/Bo^0,56`, dá 0,476 para o riser do caso
(D = 5,254 cm, Bo = 370) e 0,387 para D = 2,42 cm — concorda com Bendiksen em 1 % e 4 %. O valor 0,54 de BBN superestima a
deriva horizontal em 13–15 % para D ≈ 5 cm.

## 2. Transição entre os ramos (`bendiksen_blend`)

| chave | definição | regularidade de `v_B(Fr)` |
|---|---|---|
| `LEGACY` + `bendiksen_transition='STEP'` | troca abrupta em `Fr = 3,5` (em `B1984` com θ ≤ 30°: `Fr = 2,3`) | descontínua (salto de `v_B`) |
| `LEGACY` + `bendiksen_transition='LINEAR'` (R26) | rampa linear em `Fr ∈ [3,495; 3,505]` | C⁰, inclinação ~100× o salto |
| `WLINEAR` | peso linear `w = ξ` em `[Fa, Fb]` | C⁰ |
| `SMOOTH` | peso `w = 3ξ² − 2ξ³` em `[Fa, Fb]` | C¹ nos coeficientes |
| `VBHERM` | Hermite cúbica de `v_B(Fr)` com as inclinações dos ramos nas extremidades | C¹ em `v_B` |

Misturar os coeficientes com um peso em `Fr` é algebricamente idêntico a interpolar `v_B` com o mesmo peso
(`v_B = (1−w) v_L + w v_H`); por isso "interpolação direta da velocidade da bolha" não é uma sexta opção distinta de
`WLINEAR`/`SMOOTH`. `VBHERM` é a única que fixa também a derivada.

Intervalo (`bendiksen_interval`): `B1984` → `Fb = 3,5`; `Fa = 2,3` para θ ≤ 30°, `3,3` para θ ≥ 45°, linear entre os
dois (sem descontinuidade nova em 30°). `FIXED` → `bendiksen_fr_lo/hi`. A base de cada número está em
`CONSTITUTIVE_TRANSITION_AUDIT.md`.

## 3. Escoamento descendente (`bendiksen_downflow`)

| chave | `j < 0` |
|---|---|
| `ABS` (padrão, comportamento da R13–R27) | os mesmos ramos avaliados em `|j|` |
| `B1984` | `C0 = 0,98` (`bendiksen_b1984_c0_down`), `Ud = UdL`, sem transição (Bendiksen 1984, p. 476: θ < 0, `v_L < v_L^c`) |

Limites da regra `B1984` descendente, como implementada:

- reproduz `C0 = 0,98`, mas usa a deriva **ascendente** `UdL` da Eq. 10; o `v0` medido em inclinação negativa pequena
  é maior (D = 5 cm, −5°: 0,41 ± 0,03 m/s contra 0,350 m/s da Eq. 10). A velocidade de estagnação do gás sai 15 %
  abaixo da razão dos coeficientes medidos (0,357 contra 0,418 m/s; BBN/`ABS`: 0,375) —
  `JUNCTION_REFLUX_QUALIFICATION.md` § 4;
- é aplicada a qualquer θ com `j < 0`, inclusive a 75° no topo do riser; os dados do original para escoamento
  descendente cobrem −30° < θ < 0. Fora disso é extrapolação;
- cria uma quebra de `dg/dj` em `j = 0` (contínua em `g`).

## 4. Comparação constitutiva com a Tabela 1 de Bendiksen (1984)

Dados independentes dos 41 casos: 41 ajustes lineares `v_B = C0 v_L + v0` da Tabela 1 (D = 2,42 cm), digitalizados em
`evidence/constitutive/bendiksen1984_table1.csv`. Erro RMS de `v_B` ponderado pelo número de pontos de cada ajuste:

| variante | RMS | observação |
|---|---|---|
| BBN / STEP | 7,01 % | máx. 19,5 %; ramo baixo 13,2 % |
| BBN / SMOOTH | 6,90 % | |
| BBN_SIN2 / STEP | 6,38 % | |
| BBN_SIN2 / SMOOTH | 6,32 % | |
| B1984 / STEP (coeficientes do tubo: c0h 1,009; c0v 1,196; v0h 0,371; v0v 0,316) | 1,40 % | |
| B1984 / WLINEAR | 1,41 % | |
| B1984 / SMOOTH | 1,43 % | |
| B1984 / VBHERM | 1,41 % | máx. 4,9 % |
| B1984 / SMOOTH com intervalo [3,2; 4,0] | 1,66 % | |
| B1984 / SMOOTH com intervalo [3,495; 3,505] | 1,70 % | |

- Forma angular de `C0` no ramo baixo: desvio RMS 0,0375 com `sen θ`, 0,0196 com `sen²θ` (`sen²` ainda +2,4σ em 60° e
  +4,0σ em 75°).
- A incerteza experimental declarada é 2–4 % (p. 471). As quatro transições com a forma `B1984` são **indistinguíveis**
  pelos dados (1,40–1,43 %); os dados não escolhem entre STEP e contínua.
- Em D = 5 cm, θ = 0: BBN/STEP tem RMS 8,9 % (máx. 11,6 %).
- Escoamento descendente (intervalos mais baixos da Tabela 1): `B1984/DOWN` RMS 0,0014–0,07 m/s; extensões em `|j|` até
  0,42 m/s em −15°/−30°.

Limite desta comparação: os coeficientes do tubo de 2,42 cm foram tirados da própria Tabela 1 (ajuste e teste no mesmo
conjunto); o que ela mostra é que a **forma** de Bendiksen (composição da Eq. 10, `sen²`, intervalo) representa os dados
dentro da incerteza, e que a forma BBN não representa. Para D = 5 cm só há os coeficientes `c0h`, `v0h` medidos em θ = 0
e a Eq. 11.

## 5. O que cada variante é e não é

| variante | reproduz | não reproduz |
|---|---|---|
| BBN | o artigo BBN 2010 (referência da R13–R27 e da baseline R26) | Bendiksen 1984 (`sen` em vez de `sen²`; 0,54 em vez de 0,471; `C0h = 1,05`) |
| BBN_SIN2 | dependência angular de `C0`; forma do OLGA 1991 | coeficientes horizontais de Bendiksen 1984; intervalo θ ≤ 30° |
| B1984 | forma, coeficientes (D = 5 cm) e intervalos do original | dependência de `Re` (o original é para Re ≳ 10⁴ no líquido), Eq. 8 horizontal (precisa de `α_B`), regiões sem dados (θ ≤ −30°: bolha se dissolve, p. 475/482) |
| contínuas | STEP nos dois extremos do intervalo | a forma de `v_B` **dentro** do intervalo não é dada pelo original (só os limites) |
| limite monofásico (variante 5) | **não implementada** — ver `MONOPHASIC_LIMITS.md` | |

`closure_riser=4` (Montgomery) foi auditado antes de criar as variantes: `C0` em `sen²θ`, mas `Fr = |(1−α)u_l|/√(gD)` e
`Ud = √(gD)(0,35 sen θ + 0,54 cos θ)` **nos dois ramos**; não equivale a `BBN_SIN2`. As variantes não são redundantes.

## 6. Verificação da implementação

- `tests/test_bendiksen_variants.f90` (registrado em `scripts/run_unit_tests.py`, 44 testes Fortran): 195 610 verificações
  — continuidade nos extremos, identidade com STEP fora do intervalo, `dg/dj` analítico contra diferença finita,
  ida e volta da recuperação (3 630 recuperações por forma × transição, α ≤ 0,8, 0 falhas).
- Espelho Python independente (`evidence/scripts/r271_closure.py`): máx. |Python − Fortran| ≤ 4,4·10⁻¹⁶ em 57 927 linhas
  da tabela do fechamento; feixe `(M, B)` contra diferença finita ≤ 1,1·10⁻⁸.
- `domain_monitor` usa a variante ativa (intervalo, `α_c = 1/((1−ρ_g/ρ_l) dg/dj)`, `j*` do ramo baixo/descendente).

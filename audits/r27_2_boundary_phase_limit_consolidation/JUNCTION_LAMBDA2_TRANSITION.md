# R27.2 — Junção oleoduto–riser e contornos: configurações para λ₂ > 0, = 0, < 0

## 1. Códigos (do código real)

| código | etapa | significado |
|---|---|---|
| 1621 | face da junção | configuração de selo com líquido à esquerda violada: `λ₂(U_M) ≤ 0` |
| 1623 / 1624 | face da junção | Newton interno sem passo amortecido / sem convergência (R27: corrigido por `ACOUSTIC`) |
| 3621, 3623 | 2000 + 16xx | o mesmo numa proposta do Newton global (etapa FACE) |
| 9621, 9623 | 8000 + 16xx | o mesmo ao preparar a dissipação no estado aceito |
| 3132 | 3000 + 132 | contorno de saída: dado de contorno necessário (2 características entrando, legado) |
| 3090 | — | Jacobiano por diferenças finitas do contorno sem passo admissível (`BOUNDARY_JAC`) |
| T1 | — | transmissão de junção da R13+ (`junction_transmission='T1'`): curvas de onda acústica + cinemática |

## 2. Estrutura de ondas (resumo da R27, verificado com os fechamentos novos)

Configuração 7/8 (selo, líquido à esquerda): incógnitas `(p_L*, p_M)`; 1-onda acústica do oleoduto para a esquerda;
3-onda acústica e 2-onda cinemática do riser para a direita, integrada até α = 0; continuidade de `F₁` e `F₃`; fluxo de gás
nulo. Admissível enquanto `λ₂(U_M) > 0` e `λ₃ > 0`. Interseção transversal única (R27). Em α → 0 a onda de vazio do riser
viaja com `u_g = C0 j + U_d` (para `SHI_PROFILE`, `C0s = C_d` e `F → 1` em α → 0: a junção vê **o mesmo** fechamento da
R27.1). `λ₂ = 0` ⇔ `j = j* = −U_d/C0`:

| fechamento | `j*` na base (2,334°) |
|---|---|
| BBN | −0,376 m/s |
| V6 (B1984 VBHERM + descendente), com ou sem SHI_PROFILE | −0,355 m/s |
| SHI2005 | ≈ −0,17 m/s (`m(θ)` de Shi quase anula a deriva perto da horizontal) |

## 3. λ₂ > 0 — refluxo de líquido pela junção (`ABLATION_MATRIX.csv`)

| fixture | regime | V6 legado | V6 + SHI_PROFILE + reservatório líquido | menor `G_l*` (kg m⁻² s⁻¹) |
|---|---|---|---|---|
| T3C04 | SS1 | 151 de 163 registros com `G_l* < 0` | 134 de 159 | −176,7 / −161,8 |
| T4C09 | SS1 | 119 de 161 | 107 de 166 | −202,4 / −197,3 |
| T3C03 | SS1 | 22 de 159 | 17 de 162 | −20,4 / −32,2 |
| T4C06 | SS2 | 118 de 161 | 98 de 165 | −263,5 / −332,3 (`j` ≈ −0,333 m/s, 94 % de `j*`) |
| T4C01 | SS3 | 108 de 240 | 41 de 241 | −162,0 / −96,2 |
| T3C05 | SS1 | 181 de 242 | 174 de 254 | −297,5 / −226,1 |

Refluxo de líquido pela junção resolvido de forma conservativa (balanço ≤ 10⁻¹¹ kg) com o fechamento de limite gasoso.
`JUNCTION_LAMBDA2_POSITIVE = QUALIFIED` (configuração da R27; fechamento novo verificado nos seis fixtures).

## 4. λ₂ = 0 e λ₂ < 0

**No topo**: tratados pelo acoplamento cinemático (`TOP_BOUNDARY_CONTRACT.md`): um extremo interior de `f` é o ponto
sônico `λ₂ = 0`; a configuração muda sem dado arbitrário. T4C06 atravessa (`ERROR_3132_REPLAY.md`).

**Na junção**: a construção análoga é o problema de Riemann com fluxo descontínuo (`f_P(α)` do oleoduto à esquerda,
`f_R(α)` do riser à direita, condição de interface entrópica). Para `λ₂ < 0` o gás da base do riser seria levado para
dentro do oleoduto. Exige:

1. a função de fluxo do lado do oleoduto para gás entrando numa região de líquido rastreada — o oleoduto quase horizontal
   usa o fechamento estratificado de Burr; bolhas dispersas em escoamento descendente não têm fechamento no código, e
   Bendiksen (1984) dá só bolhas longas isoladas em −30° < θ < 0;
2. uma segunda frente no oleoduto (a frente rastreada atual é única: gás à montante, líquido a jusante); o gás que entra
   pela junção criaria uma região gasosa a jusante do líquido.

Nenhuma das duas existe; implementar 1 sem dado seria calibração. **Não implementado** (H9 continua `MODEL_LIMITATION`).

| verificação | resultado |
|---|---|
| a regra descendente da R27.1 resolve λ₂ ≤ 0? | não: desloca `j*` (−0,376 → −0,355 m/s) e, no topo, de −0,281 para −0,331 m/s; contorna o cruzamento por 6–15 % de margem |
| o limite é atingido nas janelas? | com V6/SHI_PROFILE não (margem mínima 6 %, T4C06); com SHI2005 sim, em todos os fixtures (3621/9621) |

`JUNCTION_LAMBDA2_ZERO = PARTIAL` (topo: tratado; junção: detectado — evento 4 do monitor, status 1621 — sem configuração
de continuação). `JUNCTION_LAMBDA2_NEGATIVE = FAIL` (junção sem configuração; bloqueado por fechamento e por arquitetura
de frente única).

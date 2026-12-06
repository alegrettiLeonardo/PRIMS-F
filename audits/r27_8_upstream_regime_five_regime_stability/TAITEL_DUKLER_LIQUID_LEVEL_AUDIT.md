# R27.8 — Auditoria do critério de Taitel–Dukler e do nível líquido usado na seleção

## 1. Desigualdade implementada

`module_flow_regime.f90::stratified_stability_margin` (R16), forma 1 `TAITEL_DUKLER`, em SI:

  margem = u_g² − (1 − h_L/D)² (ρ_l − ρ_g) g cos θ · α A / (ρ_g S_i),   S_i = D sin(π γ),   h_L/D = sin²(π γ / 2),

com γ a fração molhada do perímetro (ângulo central 2πγ) obtida de α por `alpha2gamma` (tolerância 1e-14).
Conferência com Taitel & Dukler (1976), critério de Kelvin–Helmholtz com a correção C₂ = 1 − h_L/D:

| termo de TD 1976 | implementação | confere |
|---|---|---|
| A_g (área de gás) | α A | sim (α = fração de vazio) |
| dA_l/dh_L | corda da interface D sin(πγ) | sim |
| C₂ = 1 − h_L/D | sin²(π(1 − γ)/2) = cos²(πγ/2) = 1 − sin²(πγ/2) | sim (identidade) |
| cos θ | `cos(theta)`; status 4 se cos θ ≤ 0 | sim |
| comparação | u_g² contra o crítico (par em u_g) | extensão: TD trata u_g > 0 |

As formas 2 (`BURR53`, S_l no denominador) e 3 (`PRINTED`) continuam disponíveis e não são usadas na R27.8.
Nada é recortado: entradas inválidas devolvem status ≠ 0 e a célula fica no fechamento atual.

## 2. Qual nível entra no critério

Em TD 1976 o nível h_L/D é o **nível de equilíbrio** das vazões (u_ls, u_gs): a solução da quantidade de movimento
combinada das duas fases (cisalhamentos de parede e interfacial, componente da gravidade). O critério é, portanto, um
critério sobre o nível líquido **que as vazões impõem**.

| base | nível usado | quando coincide com TD |
|---|---|---|
| `STATE` (R16, padrão) | h_L/D do holdup do estado conservativo U, com u_g do fechamento estratificado e o fluxo de mistura U₃ | célula no fechamento estratificado: o holdup de U é o de equilíbrio das vazões que ela transporta (identidade, §2 da derivação) |
| `FLOW_RATES` (R27.8, opt-in) | h_L/D do equilíbrio estratificado (fechamento 1) que transporta G_l, G_g à pressão local | sempre, desde que a raiz exista |

O fechamento 1 do PRIMS-F é o fechamento estratificado de equilíbrio local já usado no oleoduto desde a R26 (o mesmo
de `pipe_regime_mode='FIXED_STRATIFIED'`). A base `FLOW_RATES` usa exatamente esse fechamento para achar α_s. Não há
correlação nova, e o nível do critério é o nível do modelo que seria usado se a célula voltasse ao estratificado.

## 3. Critério baseado no nível líquido (item autorizado)

O pedido de um critério "baseado no nível líquido" é atendido pela base `FLOW_RATES`. Uma célula em deriva volta ao
estratificado se e somente se o nível de equilíbrio das suas vazões é estável por TD. A alternativa ingênua, usar o
nível do holdup de U para uma célula em deriva, é o defeito provado em
[BURR_TD_FEEDBACK_ROOT_CAUSE](BURR_TD_FEEDBACK_ROOT_CAUSE.md). O holdup de Bendiksen (α 0,04–0,25) não é um nível
estratificado: lido como tal, dá frações de líquido de 0,75–0,96 e um nível espúrio alto (h_L/D ≈ 0,7–0,95).

Números de T3C02 (célula da junção, D8_T3C02_J1_DIAG): base de estado α = 0,15 → margem +44,7 m²/s² (instável); base
de vazões α_s = 0,63 → margem −28,0 m²/s² (estável). O mapa experimental de T3C02 (j_l0 = 0,528, j_g0 = 0,11 m/s,
θ = −2°) está na região estratificada de TD para tubo descendente. O resultado de vazões é o coerente com o mapa.

## 4. Unicidade da raiz e convenção

`stratified_rate_candidate` varre 24 pontos em α ∈ (1e-4, 1 − 1e-7) e registra `nroots`. Com mais de uma raiz, toma
a de maior α (camada líquida mais fina, a convenção de TD/Barnea–Taitel para o ramo físico).

**Multiplicidade observada.** Duas raízes ocorrem com frequência nas quatro células monitoradas (as 4 últimas do
oleoduto). A convenção foi verificada contra o estado do próprio modelo: em toda amostra de célula estratificada,
α(U) coincide com a raiz escolhida (|α(U) − α_s| < 1e-8):

| corrida | amostras estratificadas, 1 raiz | delas, α(U) = α_s | amostras estratificadas, 2 raízes | delas, α(U) = maior raiz |
|---|---:|---:|---:|---:|
| J3_T3C02 (900 s) | 41 738 | 41 738 | 16 678 | 16 678 |
| D8_T3C02_J1_DIAG (400 s) | 4 334 | 4 334 | 693 | 693 |

Logo, a escolha da maior raiz não é arbitrária: é a raiz em que o fechamento estratificado do solver efetivamente
opera. Nas células em deriva de D8, a raiz foi sempre única. Totais atualizados para as demais corridas em
[RESTRATIFICATION_QUALIFICATION](RESTRATIFICATION_QUALIFICATION.md).

## 5. Limitações

- Contracorrente (G_l e G_g de sinais opostos): o critério é par em u_g, mas a validade experimental de TD em
  contracorrente não está demonstrada (`COUNTERCURRENT_APPLICABILITY = PARTIAL`). Sem raiz, a célula fica em deriva.
- Tubo ascendente (θ > 0): fora do uso atual (oleoduto descendente de 2°). A sonda não é aplicada ao riser.
- O critério de Burr de 15 páginas (`burr15_stability`) exige θ ≤ 0 e escoamento co-corrente. A forma 1 não exige; a
  diferença está documentada desde a R16.

## 6. O critério nas corridas da configuração final K_R

Fonte: `regime.csv` de cada corrida, com n_drift, margem máxima sobre as células e cadeia de regimes por passo.
Gráfico: [plots/regime_criteria_KR.png](plots/regime_criteria_KR.png).

| corrida | regime experimental | passos | passos com célula em deriva | margem máxima (m²/s²), mín. … máx. no tempo |
|---|---|---|---|---|
| KR_T4C20_N51 | STABLE | 9 618 | 0 | −5,62 … −5,22 |
| KR_T3C17_N51 | OSC | 4 574 | 0 | −7,10 … −5,61 |
| KR_T3C02 | SS1 | 14 514 | 0 | −20,0 … −18,4 |
| KR_T4C07_N51 | SS2 | 17 991 | 0 | −35,3 … −30,6 |
| KR_T3C11 | SS3 | 1 586 | 0 | −47,4 … −38,1 |
| KR_T4C18_N51 | OSC | 9 618 | 0 | −11,2 … −10,1 |
| KR_T4C03_N51 | SS2 | 14 994 | 0 | −33,9 … −28,6 |
| KR_T3C12_N51 | SS3 | 12 965 | 0 | −53,1 … −40,5 |

Com a base de vazões (`burr_probe_basis = FLOW_RATES`), o critério de TD nunca seleciona deriva no oleoduto, em
nenhum dos oito casos, em nenhum passo. A menor folga é de ~5 m²/s² (T4C20). Portanto:

- os erros e as falhas de K_R **não** vêm da seleção de regime no oleoduto: ela é estratificada e estável, com folga,
  nos cinco regimes experimentais;
- a distinção entre os regimes, quando existe, vem da dinâmica da junção e do riser, e não de uma mudança de padrão
  no oleoduto. Em particular, a OSC de BBN não aparece como estratificado instável no oleoduto;
- isso é coerente com o diagnóstico da R27.7: a realimentação BURR_TD vinha da base **de estado** (α da célula com
  líquido acumulado), não da física das vazões ([BURR_TD_FEEDBACK_ROOT_CAUSE](BURR_TD_FEEDBACK_ROOT_CAUSE.md)).

# Curvas de onda da junção — configuração de selo com líquido à esquerda (P1.3)

Escopo: a face da junção (face 53 em N51) quando a frente de líquido do oleoduto é rastreada (`junction_front='SUBCELL'`) e o
traço do oleoduto é líquido monofásico. É a configuração usada em **todas** as falhas da família B (configuração 8 de
`t1s_solve2`, rotina `t1s_liquid_left`, `scr/module_simulate_pipe_riser.f90`). As configurações H4 (gás passa) e H7 (ponte
líquida com frente de acumulação) não são reanalisadas aqui: nenhuma falha da R26/R27 ocorreu nelas.

## 1. Sistema efetivamente implementado

Variáveis conservativas por unidade de volume (adimensionais, escalas ω_ρ = 997,05 kg/m³, ω_u = 0,13 m/s,
ω_P = 101 325 Pa nos decks do mapa): U₁ = (1 − α)ρ_l, U₂ = αρ_g, U₃ = (1 − α)ρ_l u_l + αρ_g u_g. Fluxos
F = (U₃·… , αρ_g u_g, Σρ_k α_k u_k² + π_P p), π_P = ω_P/(ω_ρ ω_u²) = 6013. EOS: ρ_l = 1 + (p − 1)/c̃_l², c̃_l = 148,6
(1498 m/s); gás isotérmico c̃_g = 28,84 (290,7 m/s). Fechamento do riser: Bendiksen na forma impressa de BBN 2010,
Eqs. (32)–(36). A velocidade acústica do líquido nessas unidades é a = √π_P · c̃_l = 11 523.

## 2. Estrutura de ondas e incógnitas

| Lado | Onda | Forma implementada | Hipótese |
|---|---|---|---|
| oleoduto (líquido) | 1-onda acústica, para a esquerda | linearizada ao longo de r₁: ρ* = ρ_l(p_L*), m* = U₃ + (u − a)(ρ* − ρ) (`liq_wave1`) | onda fraca: Δp/p ≤ ~10⁻³ |
| riser | 3-onda acústica, para a direita | linearizada ao longo de r₃(U_R) de U_R até p_M (`t1s_curvep`) | idem |
| riser | 2-onda cinemática (vazio), para a direita | curva integral em z = √α de U_M até α = 0, RK4 com 16 passos fixos em (p, U₃) (`t1s_curvez`) | λ₂ > 0 |
| face | — | estado U* = extremo α = 0 da curva cinemática; F* = (U₃*, 0, U₃*²/U₁* + π_P p*) | gás nulo na face |

Incógnitas: q = (p_L*, p_M). Condições: continuidade de F₁ e F₃ entre o traço do oleoduto e U*:
r₁ = F₁ᴸ(p_L*) − F₁ᴿ(p_M) = 0, r₂ = F₃ᴸ(p_L*) − F₃ᴿ(p_M) = 0. Duas equações, duas incógnitas; o fluxo de gás é zero
nos dois traços (sem condição adicional). Admissibilidade (contagem de características): λ₂(U_M) > 0 e λ₃(U_M) > 0;
no oleoduto λ₁ = u − a < 0 sempre (|u| ≪ a).

## 3. Existência e unicidade (curvas no plano (p, F₁))

- Curva do oleoduto: dF₁ᴸ/dp = (u − a)/c̃_l² ≈ −a/c̃_l² = −√π_P/c̃_l = −0,522 < 0 (estritamente decrescente; o
  jacobiano medido nas fixtures dá −0,5219).
- Curva do riser: a 3-onda para a direita dá dF₁ᴿ/dp_M > 0 (+0,62 nas fixtures); a 2-onda até α = 0 só desloca a curva
  por um termo O(α) (α_R ≈ 10⁻⁷–10⁻⁵ nas fixtures).
- Em F₃ as inclinações são ≈ ±π_P (o termo de pressão domina).

O jacobiano interno, medido nas cinco fixtures (`r27/p1/t1fail_*_1.txt`), tem det = (−0,522)(−6013) − (−0,624)(6013) ≈ 6,9·10³,
valores singulares escalados (1,08–1,42; 27–591), número de condição 19–450: **interseção transversal única**,
independentemente do sinal de F₁. A inversão do líquido na junção (F₁ < 0, líquido do riser voltando ao oleoduto) não
altera nenhuma inclinação: **a configuração admite o refluxo de líquido** enquanto as condições de característica valem.

Verificação numérica (teste `tests/test_junction_seal_flux_scale.f90`, estados da fixture T3C04, varredura de 81 pontos
com o momento de líquido das duas células de +16× a −16× o valor da fixture, F₁ da face de +4,3 a −4,6 kg m⁻² s⁻¹):
uma única troca de sinal de F₁, F₁ monótono, e o fluxo aceito coincide com a curva do oleoduto recalculada de forma
independente a partir de p_L* (desvio máximo 0,14 da tolerância).

## 4. Região sem solução admissível (limite do conjunto de configurações)

λ₂ é a velocidade da onda de vazio; para α → 0 na forma de deriva, λ₂ → C₀ j + V_gj. Com o líquido do riser descendo
(j < 0), a configuração deixa de ser admissível quando **λ₂(U_M) = 0**, isto é j_traço = −V_gj/C₀. Na base do riser
(θ = 2,334°, D = 52,54 mm): C₀ = 1,05 + 0,15 sen θ = 1,0561, V_gj = √(gD)(0,35 sen θ + 0,54 cos θ) = 0,3976 m/s,
**j* = −0,37647 m/s**.

Verificação: bisseção no momento de líquido da célula do riser até a primeira recusa. A recusa é o status 1621 (configuração
de ondas violada) e, no último ponto admissível, a velocidade do traço vale **−0,37647 m/s = j*** (5 algarismos). Na célula
o limite aparece em −0,731 m/s: com o líquido do oleoduto quase parado e impedâncias acústicas iguais, o estado da face
fica na média das duas velocidades (golpe de aríete).

Interpretação física: além desse limite as bolhas da base do riser são arrastadas para baixo, para dentro da junção
(arraste de gás para o oleoduto). Nenhuma configuração atual descreve gás entrando no oleoduto a partir do riser com
frente rastreada. É uma **MODEL_LIMITATION** do conjunto de configurações da junção, não de estado físico inadmissível.
Nas campanhas da R26/R27 a família B fica longe desse limite (|j| na junção ≤ 0,26 m/s; T4C06: −0,256 m/s).

Corroboração experimental (adendo pós-rodada, Bendiksen 1984, Tabela 1, p. 472): com líquido descendo em D = 5,00 cm e
θ = −5°, C₀ = 0,98 ± 0,02 e v₀ = −0,41 ± 0,03 m/s; a bolha longa fica parada em v_L0 = −v₀/C₀ = 0,418 m/s (1σ:
0,380–0,458). A forma de BBN estendida com |j| no mesmo D e ângulo dá j* = 0,3745 m/s (−10,5 %; v₀ equivalente
−0,398 m/s, dentro de 0,4σ; C₀ 8 % acima). O limite λ₂ = 0 corresponde, portanto, a um fenômeno medido — a bolha deixa de
subir — e a magnitude concorda em ~10 %. Acima da velocidade crítica de virada (Fig. 13, ~1–3 m/s) a bolha vira e desce
com o líquido; essa região é a da configuração H9 (§ 5). Os dados do original são de bolhas longas isoladas
(−30° < θ < 0); não fornecem o fechamento de bolhas dispersas que a H9 exigiria no traço do oleoduto.

## 5. Configuração candidata além do limite (P1.4) — analisada, não implementada

Quando λ₂(U_M) < 0 o gás da base do riser é arrastado para a junção. Uma configuração conservativa "arraste para baixo"
(H9) teria: traço do oleoduto bifásico (bolhas entrando na região líquida rastreada), onda de vazio saindo para o oleoduto,
e a frente rastreada deixando de ser uma interface líquido/estratificado pura.

| Item | H9 (candidata) |
|---|---|
| incógnitas | p_L*, p_M, α_L* (vazio do traço do oleoduto) |
| condições | continuidade de F₁, F₂ (gás) e F₃ na face: 3 equações |
| ondas | oleoduto: 1-onda acústica e 2-onda de vazio para a esquerda; riser: 3-onda acústica para a direita |
| fechamento no traço do oleoduto | **inexistente**: a célula rastreada é líquido monofásico (CLOSURE_LIQUID) ou estratificada; bolhas dispersas em escoamento descendente no oleoduto quase horizontal exigiriam um fechamento de bolhas (deriva com j < 0, θ ≈ −2°) que o modelo de Burr não tem |
| conservação | exigiria transferir gás através da frente rastreada (hoje a frente não deixa gás passar por construção, RH com U₂* = 0) |
| existência/unicidade | não analisável sem o fechamento acima |

Decisão: **não implementar** nesta rodada. (i) Não há fechamento fundamentado para o traço bifásico descendente no
oleoduto (introduzir um seria calibração); (ii) o limite não é atingido em nenhuma corrida observada — o menor j de traço
registrado pelo monitor de domínio (evento 4, margem ½ j*) é ≈ −0,20 m/s (T3C05), contra j* = −0,376 m/s; (iii) a
configuração líquido-à-esquerda existente já cobre a formação do selo, o crescimento, o refluxo de líquido e a recessão
enquanto λ₂ > 0. A região λ₂ ≤ 0 fica como **MODEL_LIMITATION** declarada, vigiada pelo evento 4 do monitor.

Testes de partição e equilíbrio (pedidos no P1.4) aplicam-se à configuração existente: equilíbrio hidrostático e
invariância de partições artificiais são cobertos por `test_hydrostatic_outlet`, `test_partition_invariance` e
`test_steady` (suíte Fortran, PASS na regressão final).

## 6. O que este documento não cobre

- A forma não linear das ondas acústicas (só a linearizada, com erro de 2ª ordem em Δp/p ~10⁻³) — já estudada nas
  R11/R12 (substeps e RK4 de referência).
- Ondas de choque/rarefação de grande amplitude, entropia: as ondas acústicas da junção são fracas; a única
  descontinuidade forte é a frente de acumulação (H7), tratada por Rankine–Hugoniot completo (R18) e fora do escopo.
- Hiperbolicidade do sistema contínuo do riser: ver `HYPERBOLICITY_ANALYSIS.md`.

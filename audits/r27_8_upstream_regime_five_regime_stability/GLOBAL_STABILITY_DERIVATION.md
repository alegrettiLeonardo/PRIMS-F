# R27.8 — Estabilidade global: operador linearizado efetivamente usado

## 1. Sistema semidiscreto

O solver integra, por volumes finitos com médias de célula, U = (U₁, U₂, U₃) = ((1 − α)ρ_l, αρ_g, G_l + G_g) em cada
célula física:

  dU/dt = L(U),

em que L inclui os fluxos de face (Roe/dissipação `LAGGED`), as fontes (gravidade e atrito do fechamento da seção), o
contorno de entrada (vazões mássicas impostas), o contorno de saída (`outlet_backflow='GAS_RESERVOIR'`, separador a
P_s) e a face da junção, resolvida implicitamente (H4/H7). A matriz de massa é a identidade: não há restrição
algébrica no estado estacionário dos casos analisados. O estado estacionário não tem frente SUBCELL nem cabeça
rastreada no riser, logo não há variáveis de frente a linearizar. Nesses estados, o problema A v = λ M v reduz-se a
J v = λ v.

O Jacobiano do Newton de um passo BE é I − Δt ∂L/∂U, não J. O amortecimento do BE (|1/(1 − λΔt)| < 1 mesmo para
Re λ > 0 pequeno quando Δt > 2 Re λ/|λ|²) explica por que o estado estacionário instável **não** é obtido por marcha
no tempo. Ele é obtido por Newton em L(U) = 0 (`PRIMS_STEADY_NEWTON_OUT`, Δt = ∞), com resíduo escalado
max|L|/escala de 3e-11 a 2e-10 (coluna `steadiness_max_scaled_residual` de
[GLOBAL_EIGENVALUE_ANALYSIS.csv](GLOBAL_EIGENVALUE_ANALYSIS.csv)).

## 2. Dois operadores

`main.f90::write_semidiscrete_linearization` (R26, reutilizado sem mudança) monta, por diferenças centrais do próprio
`assemble` do solver (passo h = 1e-5 · max(|U_k|, piso_k), pisos 1e-3/1e-7/1):

- **J_LAG**: coeficientes de dissipação congelados no estado base, isto é, o que uma iteração de Newton com dissipação
  defasada diferencia;
- **J_FULL**: dissipação recalculada em cada estado perturbado, isto é, a derivada do operador realmente integrado
  quando Δt → 0. **É o operador da estabilidade física do estado estacionário semidiscreto.**

||J_LAG − J_FULL|| / ||J_FULL|| = 2e-5 a 2e-4. O autovalor dominante difere em 1–3 % entre os dois.

Distinções mantidas:

| grandeza | unidade | onde |
|---|---|---|
| autovalores característicos locais (hiperbolicidade) | m/s | R27.3 `hyp_map`, não usados aqui |
| autovalores de J (estabilidade do estacionário) | 1/s | este documento |
| estabilidade do integrador BE/BDF2 | adimensional (λΔt) | §1 |

## 3. Diferenças centrais e fechamentos descontínuos

No estado estacionário de T3C17/T4C20/T3C02/T3C11 o oleoduto é estratificado fixo (controle C5, opções Z) e o riser
está no fechamento de Bendiksen. Todas as avaliações ±h terminaram com `status = 0`: o código para com erro em
qualquer avaliação falha. Esse teste não detecta, sozinho, um cruzamento de comutador sem falha. A regularidade é
sustentada pelo resíduo dos pares próprios e pela concordância entre J_LAG e J_FULL e entre malhas (§4). Não se
reivindica derivada clássica onde um comutador estiver a menos de h do estado. Para a regra J3 a linearização é a mesma: nenhuma célula do
estacionário é instável pelas vazões (a regra não atua), então o operador é idêntico ao do controle.

## 4. Validação

- Resíduo dos pares próprios e número de condição (autovetores esquerdo e direito): `r278_modal_sens.py`
  (`linmap/L8S_*.sens.json`).
- Convergência com a malha: N51, N101, N201 para T3C17 e T4C20 (CSV).
- Transiente de pequena perturbação a partir do estacionário de Newton, ε = 1e-3 e 1e-4 (`P8_*`): σ e ω ajustados,
  comparados com J_FULL ([OSC_T3C17_ROOT_CAUSE](OSC_T3C17_ROOT_CAUSE.md) §2).
- Não normalidade: medida de Henrici relativa e κ do autovalor dominante. Crescimento transiente: avaliado pelos
  transientes P8. Não se declara bifurcação de Hopf: há um par complexo com Re > 0 em T3C17 e Re < 0 em T4C20, mas
  nenhum parâmetro de continuação foi varrido.

## 5. Convergência do par dominante com a malha (J_FULL, controle C5, mesmos estacionários de Newton)

Malhas com razão 2 (N = células do oleoduto = células do riser). A ordem observada é
p = log2[(σ_51 − σ_101)/(σ_101 − σ_201)]. O valor extrapolado é σ_∞ = σ_201 + (σ_201 − σ_101)/(2^p − 1).
GCI_fino = 1,25·|σ_201 − σ_101|/(2^p − 1). Essas regras de Richardson/GCI foram registradas antes, em
[CLASSIFIER_SENSITIVITY](CLASSIFIER_SENSITIVITY.md).

| caso (regime experimental) | σ N51 (1/s) | σ N101 | σ N201 | p observado | σ_∞ (p obs.) | σ_∞ (p = 1) | GCI_fino | T N51 → N201 (s) |
|---|---|---|---|---|---|---|---|---|
| T3C17 (OSC) | +1,1704e-2 | +1,3462e-2 | +1,4355e-2 | 0,98 | **+1,528e-2** | +1,525e-2 | 1,15e-3 | 23,87 → 23,97 |
| T4C20 (STABLE) | −4,0946e-3 | −2,0755e-3 | −1,0524e-3 | 0,98 | **−1,5e-6** | −2,9e-5 | 1,31e-3 | 24,55 → 24,60 |

Leitura:

1. As duas sequências estão na faixa assintótica de 1ª ordem: a razão das diferenças é 1,97. Isso é coerente com a
   reconstrução de 1ª ordem do controle C5. Em ambos os casos o refinamento **aumenta** σ em ~+2,0e-3 1/s por
   halving. A dissipação da discretização estabiliza.
2. **T3C17:** o par é instável em todas as malhas, com σ_∞ = 0,0153 ± 0,0012 1/s. A previsão de instabilidade linear
   (OSC/SS) é robusta à malha. O período quase não muda (+0,4 %).
3. **T4C20:** σ_∞ é **zero dentro da incerteza** (|σ_∞| ≤ 3e-5 ≪ GCI 1,3e-3). O sinal estável em N51/N101/N201
   vem da dissipação de 1ª ordem: o modelo semidiscreto convergido coloca T4C20 sobre a fronteira neutra. A
   classificação STABLE de T4C20 **não está qualificada quanto à malha**. Ela é verdadeira para a malha de produção
   N51 (σ = −4,1e-3, tempo de decaimento 244 s) e não pode ser atribuída ao modelo contínuo. Nenhum parâmetro foi
   alterado e nenhum resultado foi omitido.
4. Separação T3C17 − T4C20 no limite: Δσ_∞ ≈ 0,0153 1/s, igual à separação em N51 (0,0158). O modelo distingue os
   dois casos pela mesma diferença de σ. Ele não separa com margem o caso STABLE da fronteira neutra.
5. Consequência para a matriz de cinco regimes: a previsão de T4C20 (STABLE) entra como "reproduzido em N51,
   **margem dentro da incerteza de discretização**". O transiente KE_T4C20_N51 da q17 testa apenas N51. Um
   transiente em N201 não discriminaria: com |σ| ≤ 1e-3, em 600 s a amplitude muda de e^{±0,6}, e o sinal no limite
   (≤ 3e-5) não é observável em nenhum horizonte prático. A resposta é a análise linear acima.

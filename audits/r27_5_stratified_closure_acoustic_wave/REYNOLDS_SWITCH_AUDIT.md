# R27.5 — Auditoria do comutador de Reynolds do fechamento estratificado

## 1. Fator de atrito implementado (`scr/mod_void_helpers.f90`, `ffan`, `Dffan`)

Convenção **Fanning** (`f_Darcy = 4 f_Fanning`):

| faixa | fórmula | derivada em Re |
|---|---|---|
| Re < 2000 | `f = 16/Re` (laminar) | `−16/Re²` |
| 2000 ≤ Re ≤ 2300 | interpolação **linear** entre `16/2000` e `f_t(2300)` | constante `(f_t(2300) − 0,008)/300` |
| Re > 2300 | Chen (1979), explícita: `f = [−4 log₁₀(ε/3,7065 − 5,0452/Re · log₁₀(ε^1,1098/2,8257 + 5,8506/Re^0,8981))]⁻²` | analítica (`Dffan`) |

Propriedades: **C⁰** em Re = 2000 e 2300 (os valores coincidem por construção); derivada **descontínua** nos dois pontos
(`−4e-6` à esquerda de 2000 contra a inclinação da corda à direita; idem em 2300). Rugosidade relativa `ε/D_h` com o
diâmetro hidráulico de cada fase.

Indicadores usados na curva acústica (`t1s_regime`): `[Re_g − 2000, Re_g − 2300, Re_l − 2000, Re_l − 2200,
Re_l − 2300]`, com `D_g = α D/(1 − γ + sin(πγ)/π)` e `D_l = (1 − α) D/γ` (γ: ângulo molhado normalizado), e
`Re = ρ |u| D_h/μ` — portanto **simétrico no sentido do escoamento** (|u|) e com um "V" quando a velocidade da fase
passa por zero. O fator interfacial tem a sua própria transição em Re_l = 2000/2200 (`module_closure_law.f90`
l. 869–879), também C⁰.

## 2. Tensão de cisalhamento

`τ = ½ f ρ |u| u`. No ramo laminar `τ = 8 μ u / D_h` (linear em u, sem singularidade em Re → 0 — a singularidade de
`f = 16/Re` é cancelada). A tensão é C⁰ em u e C¹ em todo lugar exceto nos comutadores; em Re → 0 (u → 0) é suave.
Fases evanescentes: `D_h → 0` com α → 0 (gás) ou α → 1 (líquido); não exercitado nesta rodada.

## 3. Qual comutador está envolvido em T3C11 (t ≈ 102,165 s)

Estado da célula 51 (oleoduto) no último passo aceito: α = 0,6994, `u_l` = 1,99, `u_g` = −7,65 (adim.); indicadores
`Re_g − 2000 = 1,98e4`, `Re_l − 2000 = 4,07e4` (turbulento nas duas fases).

Ao longo do **caminho linearizado** de `PIECEWISE` (reta na direção `r₁(U_L)`) até `p_L*` = 2,19651: `u_g` passa por
zero, `Re_g` cai a ~0 e volta ("V"), `Re_g − 2000` muda de sinal **duas vezes**. Ao longo da **curva integral** do mesmo
campo (RK4 com 4000 passos) `u_g` vai de −7,65 a −1,50 sem passar por zero e **nenhum** comutador é atravessado
(`curve_int_events = 0` na janela de pressão da falha; `T3C11_102165_ROOT_CAUSE.md`).

## 4. Conclusão

A não diferenciabilidade (C⁰) do fator de atrito **não** é a causa da falha: o campo acústico permanece regular
(|k| ≈ 0,9–1,1, `∇p·r₁` ≈ −0,94 … −1,13 dos dois lados do comutador no caminho linearizado). O comutador só aparece
porque o caminho linearizado é muito diferente da curva verdadeira. Variante C¹ ou Churchill não seriam necessárias para
esse mecanismo.

`REYNOLDS_SWITCH_AUDIT = PASS` (comutador identificado, C⁰/derivadas/limites documentados; não causal).

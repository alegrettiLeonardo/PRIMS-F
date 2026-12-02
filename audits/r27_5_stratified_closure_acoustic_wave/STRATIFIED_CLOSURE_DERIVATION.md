# R27.5 — Fechamento estratificado: formulação implementada e o que importa para a junção

(Consolida `STRATIFIED_CLOSURE_DERIVATION` e `STRATIFIED_ROOT_MULTIPLICITY`.)

## 1. Formulação (código: `module_find.f90` recuperação `cid == 1`; `module_closure_law.f90` `lei_fechamento_or_ndim_simp`, tensões; `mod_void_helpers.f90` geometria e atrito)

Variáveis conservadas `U = (ρ_l(1−α), ρ_g α, ρ_l(1−α)u_l + ρ_g α u_g)`; EOS `ρ_g = p/C_g²`, `ρ_l = ρ_l0 + (p − p_l0)/C_l²`;
pressão pela restrição de volume. O fechamento é a **relação algébrica de equilíbrio de quantidade de movimento entre
as fases** (sem a derivada temporal da velocidade relativa) do modelo de dois fluidos estratificado de Taitel–Dukler:

    R(u_l, u_g; α, ρ_l, ρ_g, θ) = −τ_wl S_l/A_l + τ_wg S_g/A_g ± τ_i S_i (1/A_l + 1/A_g) + (ρ_l − ρ_g) g sin θ = 0

com geometria do ângulo molhado γ(α) (`alpha2gamma`), perímetros `S_l = πγD`, `S_g = π(1−γ)D`, `S_i = D sin(πγ)`,
diâmetros hidráulicos `D_l = 4A_l/S_l`, `D_g = 4A_g/(S_g + S_i)` (as formas usadas em `t1s_regime`), tensões
`τ = ½ f ρ |u| u` com Fanning (`ffan`) e fator interfacial próprio (transição em Re_l = 2000/2200). A segunda equação
é a mistura: `U₃ = U₁ u_l + U₂ u_g`. Recuperação: uma equação escalar em `u_g` (ou `u_l`, a de menor massa) com
expansão de intervalo e bissecção/secante (`compute_primitive_variables`, l. 240–345).

Jacobiano da recuperação (implícito): com `G(x; U) = R(u_l(x), x)`, `u_l = (U₃ − U₂x)/U₁`,
`dx/dU = −(∂G/∂x)⁻¹ ∂G/∂U`; existe enquanto `∂G/∂x ≠ 0`. Para p (via ρ): idem com `∂G/∂p`.

## 2. Multiplicidade de raízes (evidência desta rodada e da R27.4)

| estado | varredura de `u_g` em [−3, 3] (adim.), 4001 pontos | raízes |
|---|---|---|
| traços `U_L*` de T3C11 em z = 0,4643 e 0,4651 (R27.4 `dbg7`) | mudanças de sinal do resíduo | **1** em cada |
| célula 51 de T3C11 em 102,165 s (curva integral até p₁) | estado recuperado sem ambiguidade; a curva integral é suave | 1 (implícito) |

Barnea & Taitel (1992) descrevem holdup não único em escoamento estratificado **inclinado ascendente** com baixa vazão
de gás; o oleoduto da bancada desce 2° em direção à junção. Referência **não consultada** nesta rodada (sem acesso ao
texto; `REFERENCES.md`). Pontos de dobra/raízes tangenciais: não observados nas varreduras (nenhuma mudança de sinal
dupla próxima); não há prova de unicidade global.

## 3. O que de fato limita a junção (varredura `dbg17`, T3C11 em 102,404 s)

Ao longo da **curva integral** da onda 1 de compressão no oleoduto (estado de partida α = 0,675, `u_l` = 2,10,
`u_g` = −6,49, p = 2,217):

| p | λ₁, λ₂, λ₃ | `u_l` | `u_g` |
|---|---|---|---|
| 2,217 | −274; +2,77; +272 | 2,10 | −6,49 |
| 2,327 | −180; +1,35; +172 | 1,47 | −16,2 |
| 2,400 | −141; −0,17; +132 | 0,88 | −20,4 |
| 2,473 | −89; −3,9; +81 | 0,03 | −22,8 |
| ≈ 2,48 | **espectro complexo** (código −7) | — | — |

Segundo caso, mesma assinatura (T3C05 com `INTEGRAL`, parada em 41,084 s; `dbg20`): célula 51 com α = 0,855,
`u_l` = 4,65, `u_g` = −45,6; ao longo da onda de compressão λ₁ −1082 → −626, `u_g` −45,6 → −76,6 e espectro complexo
em p ≈ 1,99 (+4 % sobre p = 1,911).

A compressão acelera o gás para montante e reduz as velocidades acústicas até a **perda de hiperbolicidade** do
fechamento estratificado (instabilidade do tipo Kelvin–Helmholtz do modelo de equilíbrio estratificado). A junção pedia
`p_L*` ≈ 2,89: a onda necessária **não existe** no domínio hiperbólico do fechamento estratificado — limite físico do
regime estratificado (transição para intermitente), não defeito de quadratura.

`STRATIFIED_RECOVERY = QUALIFIED` (raiz única nas varreduras; sem defeito de recuperação implicado);
`ROOT_MULTIPLICITY_AUDIT = PARTIAL` (varreduras locais; literatura não consultada; sem mapas globais).

# R27.2 — Derivação: limite gasoso, limites monofásicos e admissibilidade

As equações de conservação (massa de cada fase, quantidade de movimento da mistura com os termos de inércia) não foram
alteradas. A rodada muda só a relação de deriva `u_g = g(j, α, ρ_l, ρ_g)`. Notação: `W = (p, α, j)`, `r = ρ_g/ρ_l`,
`(1−α) u_l = j − α g`, `U₃ = ρ_l j − α(ρ_l − ρ_g) g`, `κ_k = dρ_k/dp`.

## 1. Transformação e autovalores com `g` dependente de α e de p

`M = ∂U/∂W`, `B = ∂F/∂W`, `A = B M⁻¹`. Como `U₁ = (1−α)ρ_l(p)` e `U₂ = αρ_g(p)` não dependem de `j`, `M` é triangular por
blocos e

`det M = E · ε`, `E = α κ_g ρ_l + (1−α) κ_l ρ_g > 0`, `ε = ∂U₃/∂j = ρ_l − α(ρ_l − ρ_g) ∂g/∂j`.

A expressão pedida, `∂U₃/∂j = ρ_l + (ρ_g − ρ_l) α [C0 + j ∂C0/∂j + ∂U_d/∂j]`, vale com `C0`, `U_d` funções de `(j, α, p)`
desde que a derivada seja parcial a α e p fixos — `g_α` e `g_p` entram em outros termos de `M` e `B`, não em `ε`. Com
`SHI_PROFILE`, `∂g/∂j = C0s + j (∂C0s/∂C_d)(dC_d/dj) + F dU_d/dj`. O feixe `(M, B)` completo com `g_α`, `g_p` está em
`evidence/scripts/r271_closure.py::pencil` (transcrito da derivação simbólica da R27.1, verificado contra diferenças
centrais) e é o usado nos mapas.

Distinções (iguais às da R27.1, agora com dependência em α):

| condição | definição | com limite gasoso |
|---|---|---|
| singularidade da transformação | `ε = 0` | ausente: `ε > 0` (§ 3) |
| `ε < 0` | | ausente no domínio analisado |
| perda de hiperbolicidade | par complexo de `det(B − λM) = 0` | **não** decorre só do sinal de `ε`: verificada numericamente (mapas) |
| perda de diagonalizabilidade | autovalores coincidentes com autovetores dependentes | separação mínima ≥ 10,6 m/s nos mapas: autovalores distintos ⇒ diagonalizável |
| mau condicionamento | `cond(M)` grande, `ε → 0⁺` | `ε/ρ_l ≥ r` (0,0012–0,0036): `M` bem posta; o par acústico fica finito |

## 2. Limite gasoso (α → 1)

`SHI_PROFILE` (A = `C_d(j)` do ramo ativo; `Ct` = perfil de `C0L(θ)`), δ = 1 − α:

- `γ = 1 − δ/(1−B)` ⇒ `C0s = 1 + c δ + O(δ²)`, `c = 2(A − 1)/(A(1 − B))`; idem `Ct` com `ĉ` de `C0L`;
- `1 − α C0s = δ (1 − c) + O(δ²)`; `F = (1 − α Ct)/(α Ct √r + 1 − α Ct) = δ (1 − ĉ)/√r + O(δ²)`;
- `u_g − j = δ [c j + U_d (1 − ĉ)/√r] + O(δ²)` → 0 linearmente;
- `(1 − α) u_l = j − α u_g = δ [(1 − c) j − U_d (1 − ĉ)/√r] + O(δ²)` → 0 linearmente;
- `u_l → (1 − c) j − U_d (1 − ĉ)/√r`: **finita** se `c < 1` ⇔ `B < (2 − A)/A` (eq. 7 de Shi); com `A ≤ 1,2` e `B = 0,3`,
  `c ≤ 0,476`;
- quantidade de movimento: `(1−α) ρ_l u_l² = O(δ)` → 0; `U₃ → ρ_g j`; `F₂ → ρ_g j`; `F₃ → ρ_g j² + p`: as equações do gás
  puro, sem fase evanescente divergente;
- `ε/ρ_l → 1 − (1 − r)·1 = r > 0`.

`SHI2005`: com `β ≥ α`, `γ → 1`, `C0 → 1`, e `V_d ∝ (1 − α C0)` → 0 — o mesmo comportamento por construção da eq. (15).

Onda de vazio no limite: para líquido incompressível `λ₂ = ∂(α g)/∂α|_j`. Em α = 1:
`∂(α C0s)/∂α = 1 − c`, `∂(α U_d F)/∂α = −U_d(1 − ĉ)/√r` ⇒ `λ₂(α=1) = (1 − c) j − U_d(1 − ĉ)/√r = lim u_l`. A interface
mistura | gás puro move-se com a velocidade do líquido, que é exatamente a condição de Rankine–Hugoniot da massa de
líquido com `α = 1` de um lado (`s = u_l`). O estado de gás puro é um estado legítimo do sistema — condição necessária
para o contorno com reservatório gasoso (`TOP_BOUNDARY_CONTRACT.md`).

Sistema bifásico no limite × forma monofásica reduzida: em `U₁ = 0` exato a recuperação de `module_find` já devolve
α = 1, `u_l = 0`, `u_g = U₃/U₂` (forma reduzida); a forma bifásica com α → 1 converge para ela (`u_g → j`, fluxos de
líquido → 0). A convenção `u_l = 0` em α = 1 exato difere do limite `u_l → (1−c)j − …`, mas multiplica `(1−α) = 0`: não
afeta fluxo, massa nem quantidade de movimento.

## 3. `ε > 0` — o que está demonstrado

**Demonstrado (analítico)** para os ramos (C_d, U_d constantes em j): `∂g/∂j = C0s(α)`, e a eq. 7 de Shi garante
`α C0s` crescente até 1 em α = 1; logo `α (1 − r) C0s < α C0s ≤ 1` e `ε > 0` para todo α ∈ [0, 1), qualquer p.

**Numérico (malha)** dentro dos intervalos de transição (`VBHERM`, `SMOOTH`), onde `∂g/∂j` tem termos de `dC_d/dj`,
`dU_d/dj`, e para SHI2005 (β com termo de inundação): `test_gas_limit_closure` (289 600 estados por configuração,
α até 0,99995, j ∈ [−3, 6] m/s, 4 ângulos) e mapas Python (139 680 estados × 3 pressões × 5 configurações): nenhum
`ε ≤ 0`; `min ε/ρ_l = r`. É evidência de malha finita, não prova global.

## 4. Limite líquido (α → 0)

`j_g = α u_g → 0`; `j → u_l`; `U₃ → ρ_l j`; `F₁ → ρ_l u_l`, `F₃ → ρ_l u_l² + p`: equações do líquido. Com `SHI_PROFILE`,
`C0s = C_d` (γ = 0 para α ≤ B) e `F → 1` (α → 0): a relação de Bendiksen do ramo ativo; `u_g` permanece definido (bolha
de massa nula). Com SHI2005, `u_g → A j + 1,53 V_c m(θ)` (Harmathy, eq. 22). Verificado no teste Fortran a 10⁻⁸
(α = 10⁻⁹).

## 5. Desaparecimento e reaparecimento de fases

Sem pisos nem cortes: a massa de líquido de uma célula que esvazia decai pelo fluxo `F₁ = (1 − α)ρ_l u_l` com `u_l`
finito (o fluxo de saída tende a zero com a própria massa); o reaparecimento é o fluxo de entrada vindo da célula vizinha.
Nenhuma massa é criada: o balanço global das corridas está no arredondamento (`ABLATION_MATRIX.csv`).

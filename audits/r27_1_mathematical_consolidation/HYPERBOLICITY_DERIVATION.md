# R27.1 — Derivação simbólica da hiperbolicidade do modelo de deriva com inércia

Fonte executável: `evidence/scripts/hyp_sym.py` (sympy 1.12), saída em `evidence/hyp_sym.txt`.
As equações de conservação e os termos de inércia do código **não** foram alterados; este documento analisa o sistema
tal como implementado.

## 1. Sistema

Variáveis primitivas `W = (p, α, j)`; fechamento geral `u_g = g(p, α, j)`; `(1−α) u_l = j − α g`.

```
U₁ = (1−α) ρ_l(p)                 F₁ = ρ_l (j − α g)
U₂ = α ρ_g(p)                     F₂ = α ρ_g g
U₃ = ρ_l j − α (ρ_l − ρ_g) g      F₃ = ρ_l (j − α g)²/(1−α) + α ρ_g g² + p
```

`M = ∂U/∂W`, `B = ∂F/∂W`, `A = B M⁻¹`; autovalores: raízes de `P(λ) = det(B − λM) = c₃λ³ + c₂λ² + c₁λ + c₀`.
`κ_k = dρ_k/dp`; `g_j, g_α, g_p` são as derivadas parciais do fechamento.

## 2. Singularidade da transformação

`M` é triangular por blocos (`U₁`, `U₂` não dependem de `j`):

`det M = E · ε`, `E = α κ_g ρ_l + (1−α) κ_l ρ_g > 0`, **`ε = ∂U₃/∂j = ρ_l − α (ρ_l − ρ_g) g_j`**.

O resultado vale para **qualquer** dependência do fechamento em `p` e `α`. Para `g = C0 j + Ud` com coeficientes
dependentes de `j`:

`∂U₃/∂j = ρ_l + (ρ_g − ρ_l) α [C0 + j ∂C0/∂j + ∂Ud/∂j]`

— a expressão a auditar está **correta**; hipóteses: (i) `p` e `α` fixos (derivada parcial no espaço `W`), (ii) `C0`,
`Ud` funções de `j` (e de θ, D), não de `u_l` ou `u_g` separadamente; para `closure_riser=4` (Froude em `(1−α)u_l`) a
cadeia de derivadas é outra e a expressão não se aplica como está; (iii) fora dos pontos de quebra (em uma troca
abrupta `g_j` não existe; os limites laterais diferem).

`ε = 0` ⇔ `α (1 − ρ_g/ρ_l) g_j = 1`. O critério usual **`α C0 > 1` é a aproximação** `ρ_g ≪ ρ_l`, `g_j = C0` de `ε < 0`.
Para BBN a 2 bar: `α_c = 1/((1−r)·1,2) = 0,835` (ramo alto) contra `1/1,2 = 0,833`.

O caminho rápido de recuperação de `module_find` (Bendiksen) tem determinante `u₁(1 − c₀α) + u₂ c₀ (1−α) = (1−α) ε`:
`PRIMITIVE_SINGULAR` e `ε = 0` são a mesma condição.

## 3. Polinômio característico perto de `ε = 0`

`c₃ = −det M = −E ε`. Em `ε = 0`, `c₂ ≠ 0`: para coeficientes constantes
`c₂(0) ∝ ρ_g ρ_l (g − j) [2 α κ_g ρ_l + (1−α) κ_l (ρ_l + ρ_g)] / ((α−1)(ρ_g − ρ_l))` (pequeno, O(ρ_g)).
As duas raízes grandes satisfazem `−E ε λ² + c₂ λ + c₁ ≈ 0`:

- `ε → 0⁺`: par acústico `λ ≈ ±√(c₁/(E ε))` → ∞ (hiperbólico, mal condicionado);
- `ε = 0`: um autovalor infinito — **transformação singular**, não perda de hiperbolicidade em si;
- par complexo quando `c₂² + 4 ε E c₁ < 0`, isto é a partir de `ε*` ligeiramente negativo (faixa `δα ~ 10⁻⁶`);
- `ε < ε*`: **não hiperbólico** (par complexo conjugado).

Nos mapas numéricos (`HYPERBOLICITY_MAPS.md`) o conjunto não hiperbólico coincide com `{ε < 0}` na resolução da malha
(`nonhyp_with_eps_pos = 0` e `hyp_with_eps_neg = 0` para STEP).

## 4. Relação entre `λ₂` e a velocidade da bolha

Com `g_α = g_p = 0`:

`P(u_g) = α ρ_g ρ_l κ_l g_j (g − j)³ / (1−α)²`

logo `λ₂ = u_g + O(κ_l (u_g − j)³)`: a onda de vazio viaja com a velocidade do gás **a menos da compressibilidade do
líquido** — igualdade exata só para líquido incompressível. Não é uma identidade, e deixa de valer quando o fechamento
depende de α: o termo `−α ρ_g ρ_l g_α` aparece em `P(u_g)` e a onda de vazio passa a viajar com `∂(α g)/∂α|_j`
(nos mapas com o limite de gás de Shi, `|λ₂ − u_g|` chega a 4–9 m/s). Para STEP, fora das trocas,
`max |λ₂ − u_g| = 4·10⁻⁵ m/s` (BBN) e `2,6·10⁻⁴ m/s` (B1984).

## 5. Confirmação independente na literatura

- **Evje & Flåtten (2007)**, modelo de deriva com escorregamento geral: polinômio característico (60); para
  Zuber–Findlay com `K`, `S` constantes, onda material `λ_m = v_g − K α_g α_l (∂ρ_l/∂p)(v_g − v_l)³ + O(ε⁵)` (108) —
  a mesma estrutura cúbica em `(u_g − j)` com fator `κ_l` do § 4, e "exato para líquido incompressível"; ondas sônicas
  `λ_s = v_l ± √(p/(ρ_l α_g (1 − K α_g)))` (67, 113) — a mesma divergência em `1 − Kα → 0` do § 3. A "pseudomassa"
  `ρ̂ = m_g + ζ m_l`, `ζ = (1 − Kα_g)/(K α_l)` é `ρ̂ = ε/K`; a singularidade (161) `ζ α_l = 0` é `ε = 0` com `ρ_g → 0`. Os
  autores descartam `α_l < α_l^crit` como não físico (regime anular, fora do domínio do modelo de deriva).
- **Fabre et al. (1990)**: no riser (sem inércia), `k = ρ_g α/(C0 α − 1)` é conservado ao longo de `dx/dt = v_g/α`; "a
  definição de `k` não tem sentido para `α = 1/C0`; com `C0 = 1,2` o limite superior é α = 0,83 … corresponde
  aproximadamente ao limite de existência desses padrões" (bolhas/golfadas).
- **Romate (1998)**: a matriz de Roe por integral de caminho `∫₀¹ A(θ) dθ` "não tem garantia de ser diagonalizável com
  autovalores reais" — o mecanismo do código 8011 (`calculate_roe_matrix` é essa quadratura).
- **Masella et al. (1998)**: no modelo sem onda de pressão o único autovalor finito é `∂Ψ/∂R_G` (velocidade cinemática),
  coerente com o § 4 para fechamento dependente de α.

## 6. Quatro condições distintas (não confundir)

| condição | definição | onde ocorre | efeito no código |
|---|---|---|---|
| singularidade da recuperação | `ε = 0` (det da recuperação = `(1−α) ε`) | superfície `α = α_c(j, θ, p)` | `PRIMITIVE_SINGULAR`; raiz não única/ inexistente nas trocas |
| perda de hiperbolicidade | par complexo, `ε < ε* ≲ 0` | `α > α_c` | 8011 em `roe_eigenstructure` |
| mal condicionamento | `ε → 0⁺`, velocidade acústica → ∞ | faixa abaixo de `α_c` | passos pequenos, falha de Newton (6000) antes do 8011 |
| descontinuidade constitutiva | `g_j` inexistente; salto de `g` | trocas STEP, quebras de `WLINEAR`, `j = 0` com `B1984/DOWN` | `CLOSURE_DERIVATIVE`; lacuna/sobreposição de `U₃(j)` |

Convergência do Newton em um estado com `ε < 0` não o torna admissível; integração concluída não valida a solução.

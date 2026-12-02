# R27.2 — Auditoria da construção do tipo Shi e implementação fiel de Shi et al. (2005)

Referência: Shi, H.; Holmes, J. A.; Durlofsky, L. J.; Aziz, K.; Diaz, L. R.; Alkaya, B.; Oddie, G. *Drift-flux modeling
of two-phase flow in wellbores*. SPE Journal 10(1), 24–33, março de 2005 (DOI 10.2118/84228-PA). PDF local
`multiPhaseFlow/shi2005.pdf` (SHA-256 em `REFERENCES.md`). Páginas abaixo = paginação da revista (PDF p. 2 = revista p. 25).

## 1. O que o artigo contém (conferido no PDF)

| item | equação / página | conteúdo |
|---|---|---|
| relação de deriva | (1), p. 25 | `V_g = C0 V_m + V_d` |
| perfil | (4)–(5), p. 25 | `C0 = A / (1 + (A−1) γ²)`, `γ = (β − B)/(1 − B)`, `0 ≤ γ ≤ 1` |
| β | (6), p. 25 | `β = max(α_g, F_v α_g |V_m| / V_sgf)` |
| condição de estabilidade | (7), p. 25 | `∂(α_g C0)/∂α_g > 0`, `∂(V_m C0)/∂V_m > 0`; ambas satisfeitas se `B < (2 − A)/A` |
| velocidade característica | (9), p. 25 | `V_c = (σ g (ρ_l − ρ_g)/ρ_l²)^(1/4)` |
| inundação | (10)–(11), p. 26 | `V_sgf = K_u (ρ_l/ρ_g)^(1/2) V_c`, `K_u(D̂)` da Fig. 3, `D̂ = (g(ρ_l − ρ_g)/σ)^(1/2) D` |
| deriva | (15), p. 26 | `V_d = (1 − α_g C0) C0 K(α_g) V_c / (α_g C0 √(ρ_g/ρ_l) + 1 − α_g C0)`; `K = 1,53/C0` (α ≤ a1), `K = K_u` (α ≥ a2), interpolação linear entre |
| inclinação | (20)–(23), pp. 27, 29 | `V_dθ = V_d(θ=0) m(θ)`, `m = m0 (cos θ)^n1 (1 + sin θ)^n2`, θ = desvio da vertical |
| parâmetros originais (ECLIPSE) | p. 25, p. 30 | `A = 1,2`, `B = 0,3`, `F_v = 1,0`, `a1 = 0,2`, `a2 = 0,4`, eq. (22): `m = (cos θ)^0,5 (1 + sin θ)²`; "estimados, em muitos casos, a partir de tubos de pequeno diâmetro (p. ex. 2 pol)" (p. 30) |
| parâmetros otimizados, 15,2 cm | (27)–(28), p. 30 | `A = 1,0`, `a1 = 0,06`, `a2 = 0,21`, `m = 1,85 (cos θ)^0,21 (1 + sin θ)^0,95`; ou `A = 1,2`, `B = 0,6`, `a1 = 0,06`, `a2 = 0,12`, `m = 1,27 (cos θ)^0,24 (1 + sin θ)^1,08` |
| domínio dos dados | pp. 27–30 | tubo de 15,2 cm, 10,9 m, desvios 0–88° da vertical (90° e 92° excluídos da otimização), água/gás e óleo/água, escoamento ascendente; eq. (27) "válida até 88°" |

Não estão no artigo: a tabela numérica de `K_u(D̂)` (só a curva da Fig. 3) e o valor de `C0` usado em `K = 1,53/C0` dentro
da interpolação.

## 2. Classificação da construção Python da R27.1

`evidence/scripts/mono_lim.py` da R27.1:
`C0s = A/(1 + (A−1)γ²)`, `γ = clip((α − B)/(1 − B))` com **β = α**; `A` = coeficiente `C0` do ramo de Bendiksen;
`U_ds = U_d (1 − α C0s)/(α C0s √(ρ_g/ρ_l) + 1 − α C0s)` com `U_d` de Bendiksen.

| pergunta | resposta |
|---|---|
| reprodução integral de Shi (2005)? | **não**: sem termo de inundação em β (eq. 6), sem `K(α)`, `V_c`, `K_u`, `m(θ)`; a deriva base é a de Bendiksen |
| adaptação da correlação? | **sim**: usa o perfil (4)–(5) com β = α e o fator de redução de (15) sobre a deriva de Bendiksen |
| extensão constitutiva inspirada em Shi | sim, é o que ela é: `SHI_PROFILE` |
| regularização própria | não: as duas peças são do artigo; a única escolha própria da R27.2 é usar no fator de redução o perfil de `C0L(θ)` (ramo baixo), independente do sinal de `j` — necessária para `g` contínuo em `j = 0` com a regra descendente (`C0 = 0,98`) |

**Correção de uma afirmação da R27.1**: `MONOPHASIC_LIMITS.md` da R27.1 diz que "para α ≤ B o fechamento é o de
Bendiksen sem alteração". Está errado: o fator de redução de (15) atua em todo α (a 0,3 reduz a deriva em ~3 %, a 0,6 em
~10 %). Para α ≤ B só `C0` é o de Bendiksen. Conferido no código da R27.1 (`gext`) e na implementação da R27.2.

Nome adotado: **`drift_gas_limit='SHI_PROFILE'`** (adaptação), não `SHI2005`.

## 3. Implementação fiel: `drift_relation='SHI2005'`

Implementado com as eqs. (1), (4)–(6), (9)–(11), (15) e (23), parâmetros originais do ECLIPSE como padrão (os mais
próximos do diâmetro do caso, 5,25 cm ≈ 2 pol) e todos os parâmetros como entrada do namelist (incluindo os conjuntos
otimizados (27)–(28)). Duas lacunas do texto, tratadas e declaradas:

| lacuna | tratamento |
|---|---|
| `K_u(D̂)` só como curva (Fig. 3) | interpolação linear dos nós 0 (D̂ ≤ 2), 1,0 (4), 2,1 (10), 2,5 (14), 2,8 (20), 3,0 (28), 3,2 (≥ 50) — os nós da descrição do ECLIPSE da mesma curva de Wallis & Makkenchery, conferidos com a Fig. 3 **só visualmente**; `K_u` também pode ser dado (`shi2005_ku`). No riser: D̂ = 19,24 → `K_u` = 2,762 |
| `C0` em `K = 1,53/C0` dentro da rampa | interpolado o produto `C0 K` entre 1,53 (a1) e `C0 K_u` (a2), com o `C0` corrente — garante `V_d → 1,53 V_c m` (Harmathy) quando α → 0, como o artigo pretende |

Derivadas: passo complexo (exatas até o arredondamento em cada trecho analítico); bicos em α = a1, a2 (rampa de `K`),
em `β` (troca α ↔ termo de inundação) e em `γ = 1` são sinalizados (`CLOSURE_DERIVATIVE`), como nos outros fechamentos.

Domínio de validade para o caso (declarado, não resolvido):
- diâmetro: os parâmetros otimizados são para 15,2 cm; os originais, para tubos ~2 pol sem documentação no artigo;
- inclinação: o riser vai de 2,33° a 76,3° da horizontal = 87,7° a 13,7° da vertical — dentro de 0–88°, a base no limite;
- escoamento descendente e contracorrente forte: a forma aceita `V_m < 0`, mas não há dados no artigo; extrapolação;
- `m(θ) → 0` na horizontal (o artigo adverte que isso não deve ser lido como deriva nula em tubo horizontal).

## 4. Verificação

| verificação | resultado |
|---|---|
| teste Fortran `test_gas_limit_closure` (53 069 verificações): limites, derivadas contra diferenças centrais, resíduo adimensional, eq. 7, `∂U₃/∂j > 0`, recuperação até α = 0,9999 | PASS |
| espelho Python independente (`evidence/scripts/r272_closure.py`, escrito a partir das equações; derivadas por diferenciação numérica em 40 dígitos, mpmath) contra 37 000 linhas da tabela Fortran | `g` ≤ 7,8·10⁻¹⁶; `∂g/∂j` ≤ 1,1·10⁻¹³; `∂g/∂α` ≤ 6,5·10⁻¹³; `∂g/∂ρ_l` ≤ 8,4·10⁻¹⁶; `∂g/∂ρ_g` ≤ 1,2·10⁻¹³ |
| recuperação única (outra raiz ≠ estado de partida) em 2 928 estados por configuração, α até 0,9999 | 0 para `B1984/VBHERM/DOWN + SHI_PROFILE`, `B1984/SMOOTH/DOWN + SHI_PROFILE` e `SHI2005`; **378** para BBN (STEP ou LINEAR) com a extensão `ABS` — ver § 5 |

## 5. Resultado negativo: BBN + `ABS` + limite gasoso

Com BBN e a extensão `ABS` para `j < 0`, a troca em `|Fr| = 3,5` (degrau ou rampa LINEAR) dobra `U₃(j)` no escoamento
descendente; em α alto `∂U₃/∂j` é pequeno (→ ρ_g) e a dobra alcança uma faixa larga de `j`: 378 de 2 928 estados têm
mais de uma raiz de recuperação. O limite gasoso **não deve ser combinado** com a forma BBN + `ABS`; as configurações
qualificáveis são as da regra descendente de Bendiksen (`B1984` + `VBHERM`/`SMOOTH` + `DOWN`) e `SHI2005`.

`SHI_CLOSURE_AUDIT = PASS` (classificação feita, construção e forma fiel implementadas e verificadas; domínio de
validade declarado).

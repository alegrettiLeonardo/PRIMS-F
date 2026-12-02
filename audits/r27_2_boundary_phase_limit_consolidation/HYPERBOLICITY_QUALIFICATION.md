# R27.2 — Qualificação da hiperbolicidade com limite gasoso

## Método

`evidence/scripts/r272_closure.py maps`: para cada configuração, feixe completo `(M, B)` com `g_j`, `g_α` e
`g_p = g_ρl κ_l + g_ρg κ_g` (derivadas do espelho Python independente, verificado contra o Fortran a ≤ 6,5·10⁻¹³);
autovalores de `A = B M⁻¹`. Malha: 3 pressões (1, 2, 3 bar) × 9 inclinações (2,334° a 90°, incluindo 76,3° do topo) ×
160 valores de α (0,002 a 0,9999, refinados geometricamente junto a 1) × 97 valores de `j` (−3 a 6 m/s, mais ±10⁻⁴,
±10⁻³, ±0,02 m/s) = 139 680 estados por pressão. Classes: estritamente hiperbólico, não hiperbólico (par complexo),
não estrito (autovalores coincidentes), mal condicionado (`cond M > 10¹⁴`).

## Resultado (`evidence/maps/map_summary_r272.csv`)

| configuração | estados (3 pressões) | estritamente hiperbólicos | `min ε/ρ_l` (1 / 2 / 3 bar) | menor separação de autovalores (m/s) | onde |
|---|---|---|---|---|---|
| BBN LINEAR + SHI_PROFILE | 419 040 | 419 040 | 0,0012 / 0,0024 / 0,0036 | 19,7 | 2,3°, α 0,49, j 2,5 |
| BBN STEP + SHI_PROFILE | 419 040 | 419 040 | idem | 19,7 | idem |
| B1984 VBHERM DOWN + SHI_PROFILE | 419 040 | 419 040 | idem | 10,7 | 45°, α 0,90, j 2,4 |
| B1984 SMOOTH DOWN + SHI_PROFILE | 419 040 | 419 040 | idem | 10,6 | 45°, α 0,90, j 2,4 |
| SHI2005 | 419 040 | 419 040 | idem | 16,0 | 37,5°, α 0,39, j 6 |

Comparação: sem limite gasoso, 12–14 % da malha (todos os estados com α ≳ 0,84 em escoamento ascendente) eram não
hiperbólicos (R27.1, `HYPERBOLICITY_MAPS.md`).

- `min ε/ρ_l` é exatamente `ρ_g/ρ_l` em cada pressão: o valor do limite gasoso (α → 1).
- Autovalores distintos com separação ≥ 10 m/s ⇒ diagonalizável; nenhum estado mal condicionado.
- `max |λ₂ − u_g|` chega a 6–20 m/s em α alto: com `g` dependente de α a onda de vazio viaja com `∂(α g)/∂α|_j`, não
  com `u_g` (`PHASE_LIMIT_DERIVATION.md` § 2). Toda lógica que usa `λ₂ = u_g` (j* da junção, contagem de características
  no topo) foi substituída no contorno novo pela seleção cinemática, que usa a própria função `f(α) = α g`.

## Limites desta evidência

- Malha finita: não é prova global. A parte analítica (`ε > 0` para os ramos, por `α C0s < 1`) está em
  `PHASE_LIMIT_DERIVATION.md` § 3; a hiperbolicidade completa (autovalores reais) é só numérica.
- A malha em `j` (passo 0,1 m/s) não amostra o interior da rampa LINEAR (3,495–3,505 em Fr, 0,007 m/s de largura); o
  resultado de BBN LINEAR vale fora da rampa. De qualquer modo, BBN + `ABS` com limite gasoso tem raízes de recuperação
  múltiplas (`SHI_CLOSURE_AUDIT.md` § 5) e não é recomendado.
- Estados com `j` exatamente nas quebras (`j = 0` da regra descendente; bicos a1, a2 de SHI2005) foram evitados por
  construção da malha; ali existem só derivadas laterais.

`HYPERBOLICITY = QUALIFIED` no domínio declarado (α ∈ [0, 0,9999], j ∈ [−3, 6] m/s, 1–3 bar, inclinações do riser),
para as configurações B1984 + regra descendente + SHI_PROFILE e SHI2005; evidência de malha, não prova global.

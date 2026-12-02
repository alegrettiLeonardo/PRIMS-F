# R27.4 — FACTORED contra referência em precisão quádrupla (P3.1)

## Convenção verificada

`U₁ = ρ_l e`, `U₂ = ρ_g α`, `e = 1 − α` (holdup líquido); a forma fatorada calcula `e = U₁/ρ_l(p)` diretamente
(`module_find.f90`, `factored_recovery`), nunca `1 − α`. Isso é o que a R27.3 descreveu e o que o código faz.

## Método

`validation/diagnostics/ss1_mesh_20261123/r274_factored_quad.f90`:
1. build em dupla gera os estados conservativos a partir de `(fechamento, p, θ, j, e)` e grava cada componente como
   **mantissa inteira e expoente binário** (`x = m·2^k`) — transferência exata para o build quádruplo;
2. o mesmo programa compilado em dupla e em `real128` (mesmas fontes, `wp = real128`, LAPACK quádruplo da R21)
   recupera cada estado com FACTORED e com DIRECT (caminho R27.2);
3. comparação em 50 dígitos (`fqcmp.py`).

Grade: `B1984+VBHERM+SHI_PROFILE` e `SHI2005`; p = 2 e 5 bar a; θ = 2,334°, 45°, 76,3°; j = −2, −0,3, 0,4, 2, 4,5 m/s;
`e` = 1e-2, 1e-4, 1e-6, 1e-8, 1e-10, 1e-12, 1e-14 e **0** (pontos de teste, não pisos). 480 estados. Escalas físicas do
solver.

## Resultado (`evidence/factored_quad/`)

Erro máximo do resultado em dupla em relação à referência quádrupla; velocidades relativas à escala
`V = max(|u_l|, |u_g|)`, fluxos relativos ao próprio valor.

| e | FACTORED `u_l`/V | FACTORED `F₁` rel. | FACTORED `F₃` rel. | DIRECT `u_l`/V | DIRECT `F₁` rel. |
|---|---|---|---|---|---|
| 1e-2 | ≤ 5,2e-15 | ≤ 2,0e-14 | ≤ 5,6e-16 | ≤ 1,5e-14 | ≤ 1,9e-13 |
| 1e-4 | ≤ 3,7e-15 | ≤ 1,6e-14 | ≤ 4,3e-16 | ≤ 5,2e-12 | ≤ 4,1e-11 |
| 1e-6 | ≤ 4,4e-15 | ≤ 5,9e-15 | ≤ 3,8e-16 | ≤ 1,0e-9 | ≤ 2,9e-9 |
| 1e-8 | ≤ 3,7e-15 | ≤ 4,8e-15 | ≤ 3,5e-16 | ≤ 3,2e-8 | ≤ 3,3e-7 |
| 1e-10 | ≤ 2,6e-15 | ≤ 6,8e-15 | ≤ 4,5e-16 | ≤ 1,5e-6 | ≤ 1,5e-5 |
| 1e-12 | ≤ 3,8e-15 | ≤ 4,9e-15 | ≤ 3,6e-16 | ≤ 2,5e-4 | ≤ 1,0e-3 |
| 1e-14 | ≤ 4,1e-15 | ≤ 1,7e-14 | ≤ 5,1e-16 | ≤ 2,8e-2 | ≤ 2,9e-1 |
| 0 | ≤ 3,7e-15 | 0 (exato) | ≤ 3,2e-16 | 1,0 (u_l = 0 imposto) | 0 |

`u_g` tem erro ≤ 1,2e-15 (FACTORED) e ≤ 2,2e-13 (DIRECT) em toda a grade. Todos os 480 estados recuperados nos dois
caminhos e nas duas precisões. Em quádrupla, FACTORED e DIRECT coincidem (≤ 2e-20 em `u_l`, exceto 1,3e-15 em
`e = 1e-2` por causa da tolerância fixa da busca de raiz do caminho DIRECT, e em `e = 0`, onde DIRECT impõe `u_l = 0`).

## Leitura

* A forma fatorada tem erro **uniforme em e** (arredondamento de dupla, ≤ 5e-15 relativo à escala de velocidade),
  inclusive em `e = 0` — elimina o cancelamento evitável.
* O caminho DIRECT perde ~1/e dígitos (2,8e-2 em `e = 1e-14`); a cota "3e-14/e" da R27.3 descrevia exatamente essa
  perda do DIRECT, não um erro do FACTORED.
* As duas formas são a **mesma relação física**: a referência quádrupla não distingue uma da outra.

`FACTORED_QUAD = PASS`.

# R27.2 — Auditoria de RESERVOIR (R22) e do 3621

`RESERVOIR_3621 = PARTIAL`.

## RESERVOIR (R22)

`outlet_backflow='RESERVOIR'` impõe, quando duas características entram, um estado de entrada com composição
`outlet_reservoir_alpha ∈ (0, 1)` dada no namelist. Na R27.1: com 0,5 recusa ou funciona conforme o fechamento, com 0,8
o Newton falha, com 0,95 o estado é não hiperbólico. Problemas de fundo:

1. a composição do que entra é um dado sem fonte física (o separador contém gás, ou líquido, não uma mistura de α dado);
2. α_R = 1 (gás) era impossível sem limite gasoso;
3. só atua com λ₂ < 0; com λ₂ > 0 e `u_l < 0` o líquido entra como no legado.

Substituído, como opção nova (o código da R22 fica intacto e é coberto pela regressão), pelo acoplamento cinemático com o
estado externo físico (`GAS_RESERVOIR`: α_R = 1; `LIQUID_RESERVOIR`: α_R = 0), que atua em todos os regimes e não precisa
de composição arbitrária. Para a parte do topo: **resolvido**.

## 3621 (configuração de ondas da junção violada)

O 3621 é da **junção**, não do topo: `λ₂(U_M) ≤ 0` na base do riser (o gás da base seria arrastado para o oleoduto). Na
R27.1 apareceu quando o topo passou a admitir a entrada e a coluna continuou descendo (TB_T4C06_V5_R080, +0,36 s). Na
R27.2:

| configuração | 3621 / 9621 |
|---|---|
| V6 + SHI_PROFILE (qualquer contorno) | não aparece nas janelas (a deriva em α → 0 é a de Bendiksen: `j*` inalterado na base) |
| SHI2005 | **em todos os fixtures** (9621 em t₀ em T4C06; 3621 em 0,4–2,7 s nos demais): com `m(θ)` de Shi a deriva a 2,3° da horizontal é ~0,2 m/s, `j* ≈ −0,17 m/s`, abaixo do refluxo observado (−0,2 a −0,26 m/s) |

O 3621 continua sem configuração (H9, `JUNCTION_LAMBDA2_TRANSITION.md`): **não resolvido**.

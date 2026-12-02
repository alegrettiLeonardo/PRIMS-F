# R27.2 — Falha 3132 de T4C06

`ERROR_3132 = PARTIAL`.

## 1. Estado (R27.1, replay independente)

Último estado aceito (t = 95,7263 s, passo 1585): toda a coluna do riser desce (`u_l < 0` nas 51 células); célula de saída
104 com α = 0,602, `j = −0,2807 m/s`, `u_g = +5,5·10⁻⁷ m/s`, `j/j* = 0,999998`. O passo seguinte exige `λ₂ < 0` na face:
duas características entram; o contorno legado não tem dado de composição e recusa (3132). Causa demonstrada na R27.1;
`evidence/top/T4C06_last_accepted.json` da R27.1.

## 2. Através do cruzamento (R27.2, `ABLATION_MATRIX.csv`)

| configuração | resultado em T4C06 (+20 s) | o que acontece no topo |
|---|---|---|
| R27 (BBN LINEAR, legado) | 6000 em t₀ (3132) | reproduz a falha |
| V6, legado | conclui | a regra descendente desloca `j*` 15 % (−0,331 m/s): o cruzamento não ocorre na janela; o topo devolve líquido |
| V6 + SHI_PROFILE, legado | 3132 em t₀ (montagem) | com o limite gasoso `j*` no topo muda e o cruzamento ocorre logo |
| V6 + SHI_PROFILE + GAS_RESERVOIR | **atravessa** o cruzamento (3 417 estados de gás puro na face: gás entra, líquido não); para 0,59 s depois com o esvaziamento da célula do topo (3090; com as opções de líquido evanescente, 6000 em +0,63 s) | |
| V6 + SHI_PROFILE + LIQUID_RESERVOIR | conclui | gás não entra; líquido entra (16 021 estados de mistura e 260 de líquido puro selecionados) |
| SHI2005 (qualquer contorno) | 9621 em t₀ | a junção, não o topo: `λ₂ ≤ 0` na base (`JUNCTION_LAMBDA2_TRANSITION.md`) |

## 3. Conclusão

- O 3132 em si está **resolvido** pelo acoplamento cinemático: a mudança do número de características incidentes é tratada
  (extremo de `f` com `λ₂ = 0`), sem dado arbitrário e sem impedir o refluxo.
- A corrida de T4C06 só passa da janela com a conexão submersa (líquido disponível). Com a conexão exposta, a parada
  passa a ser o esvaziamento da célula do topo (`GAS_RESERVOIR_QUALIFICATION.md` § 3).
- Não basta a mensagem de erro sumir: com o contorno legado e V6 a corrida "passa" porque o topo injeta líquido; isso não
  conta como resolução.

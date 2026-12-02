# R27.1 — Qualificação constitutiva de Bendiksen: sumário executivo

Data: 2026-11-30. Branch `feature/r27-1-mathematical-consolidation` (isolada). Código das variantes: `df07ecc`
(opt-in; padrão idêntico bit a bit). **Sem push, sem merge.** Commit `c0344b1`, anteriores, backup e baseline R26 dos
41 casos preservados. A campanha dos 41 casos **não** foi iniciada.

## Conclusão em cinco frases

1. A forma original de Bendiksen (1984) representa os dados constitutivos muito melhor que a forma BBN (1,4 % contra
   7,0 % de RMS na Tabela 1), e uma transição contínua nos limites do original é compatível com os dados e elimina as
   falhas de recuperação — mas nenhuma variante implementada é hiperbólica para `α > α_c ≈ 0,84` em escoamento
   ascendente, e o limite de gás (`α → 1`) não existe em nenhuma.
2. O critério `α C0 > 1` é a forma aproximada de `ε = ∂U₃/∂j < 0`; a expressão a auditar está correta, a derivação
   foi confirmada por três fontes independentes, e os dois estados 8011 foram reproduzidos por um leitor independente
   com uma célula aceita 10⁻⁵ e 10⁻⁴ acima de `α_c`.
3. `u_g = 0` (`λ₂ = 0`) é **um** limite estrutural que aparece nas duas extremidades do riser: na junção (R27) e no
   topo — em T4C06 a célula de saída está em `j/j* = 0,999998` no último estado aceito. O estado `RESERVOIR` não o
   resolve, e gás puro não é representável.
4. O contorno do topo **fornece líquido ao domínio sem dado de separador**: 5 % e 17,5 % do líquido que saiu nas duas
   corridas longas da R27, e em **64 de 64** janelas concluídas da ablação desta rodada (0,5 a 2,4 vezes a alimentação
   do oleoduto). Nenhuma janela concluída está dentro do domínio qualificado. Na baseline R26 (não alterada), 5 das 19
   corridas concluídas têm o mesmo defeito (T4C16, T4C03, T4C07_R, T3C15, T3C18: 0,4 % a 15,9 % do líquido que saiu);
   as outras 14 não.
5. Por isso a configuração que conclui os 11 fixtures (`B1984` + `VBHERM` + regra descendente) **não** está
   qualificada: é a mais robusta numericamente e a que mais depende do reservatório implícito do topo.

## Matriz da rodada

| frente | feito | resultado | documento |
|---|---|---|---|
| P0 | BBN mantido; `closure_riser=4` auditado; padrão bit a bit; backup íntegro | PASS | `BENDIKSEN_VARIANTS.md` § 5, `REGRESSION_REPORT.md` |
| P1 | 3 formas × 5 transições × 2 regras descendentes, opt-in; 195 610 verificações; espelho Python a 4·10⁻¹⁶ | implementado; variante 5 (limite de gás) só analisada | `BENDIKSEN_VARIANTS.md`, `MONOPHASIC_LIMITS.md` |
| P2 | intervalos só de evidência constitutiva; `[3,2; 4,0]` e `[3,495; 3,505]` sem base; critério de largura | PARTIAL | `CONSTITUTIVE_TRANSITION_AUDIT.md` |
| P3 | `det M = E·ε`; mapas de 16 variantes (194 733 estados cada); replay dos 8011 | PARTIAL; quádrupla não refeita | `HYPERBOLICITY_DERIVATION.md`, `HYPERBOLICITY_MAPS.md` |
| P4 | ablação `ACOUSTIC` × `BRACKET`; junção por variante; `j*` por variante | PARTIAL | `JUNCTION_REFLUX_QUALIFICATION.md` |
| P5 | contagem de características; livro-razão da saída; T4C06 em `λ₂ = 0`; `RESERVOIR` × 3 composições × 3 formas | FAIL (causa demonstrada) | `TOP_BOUNDARY_QUALIFICATION.md` |
| P6 | 11 fixtures × 11 configurações + 27 corridas de topo; regressão completa; restart, depuração, init A/B com variantes | ver abaixo | `CLOSURE_ABLATION.csv`, `REGRESSION_REPORT.md` |

### Ablação (janelas de +20/+30 s a partir do último estado aceito da R26)

| configuração | concluem | paradas |
|---|---|---|
| R26: LINEAR + `RESIDUAL` + `FLUX` | 0 de 11 | 9214 ×5, 9623/9624 ×5, topo ×1 |
| só `ACOUSTIC` | 4 | 9214 ×5, 8011 ×1, topo ×1 |
| só `BRACKET` | 2 | 9623/9624 ×6, topo ×3 |
| R27: `BRACKET` + `ACOUSTIC` | 6 | 8011 ×2 (T4C01, T4C05), topo ×3 (T3C05, T3C08, T4C06) |
| BBN SMOOTH (com `BRACKET` ou `RESIDUAL`: idênticas) | 6 | 8011 ×2, topo ×3 |
| BBN_SIN2 SMOOTH | 6 | 8011 ×1, Newton junto a α_c ×1, topo ×3 |
| B1984 SMOOTH | 7 | junção 3623 ×3, topo ×1 |
| B1984 SMOOTH + descendente | 8 | junção 3623 ×3 |
| B1984 VBHERM | 8 | topo ×3 |
| B1984 VBHERM + descendente | 11 | — |

Conservação de massa em todas as 148 corridas: ≤ 6,9·10⁻¹² kg (líquido), ≤ 6,2·10⁻¹³ kg (gás).
**Concluir a janela não é validar**: todas as 64 janelas concluídas têm reversão na saída e líquido entrando pelo topo.

## As nove perguntas

1. **Qual variante representa melhor os dados constitutivos?** A forma `B1984` (composição da Eq. 10, `sen²θ`,
   coeficientes dependentes de D, intervalos do original): RMS 1,40–1,43 % contra 6,3–7,0 % das formas BBN e
   `BBN_SIN2` na Tabela 1 (D = 2,42 cm; incerteza experimental 2–4 %). Ressalvas: os coeficientes do tubo de 2,42 cm
   vêm da própria tabela; para D = 5 cm só há o ponto horizontal e a Eq. 11; as quatro transições são indistinguíveis
   pelos dados; em escoamento descendente a regra implementada reproduz `C0 = 0,98` mas erra a estagnação medida em
   −5° por −15 % (BBN: −10 %). `BBN_SIN2` é a forma do OLGA, não uma reprodução de Bendiksen.
2. **Qual tem melhor admissibilidade matemática?** No papel, `B1984` com `VBHERM` (menor redução de `α_c` no
   intervalo: 0,81–0,84) e a regra descendente (nenhum estado não hiperbólico em `j < 0`; 91,9 % da malha hiperbólica
   contra 86,4 % de BBN/STEP). A pior é a rampa LINEAR da R26; STEP é inadmissível para a recuperação. A extensão `ABS`
   combinada com transição contínua **cria** estados não hiperbólicos em `j < 0` a partir de α ≈ 0,2. Nenhuma é
   admissível em `α > α_c` com `j > 0`.
3. **A transição contínua elimina as falhas de recuperação?** Sim para a recuperação: nos 5 de 5 fixtures com 9214,
   BBN/SMOOTH passa mesmo com o teste `RESIDUAL`, e `BRACKET` torna-se desnecessário. Não elimina o que vem depois
   (8011, topo), e com `B1984/SMOOTH` aparece uma falha nova da face da junção (3623) quando a base do riser está no
   intervalo `[2,3; 3,5]`; `VBHERM` não a tem.
4. **A perda de hiperbolicidade permanece?** Sim, em todas as variantes implementadas, para `α > α_c` com `j > 0`
   (12–14 % da malha em escoamento ascendente). As que concluem T4C01/T4C05 o fazem por margem de 0,005 em α
   (`C0L(75°)` = 1,187 contra 1,195) ou, em `j < 0`, pela regra `C0 = 0,98` usada a 75° sem dados. Só um limite de gás
   (`α C0 → 1`) remove a superfície; a construção de Shi et al. (2005) o faz na malha em Python, mas não está no
   Fortran, é um modelo híbrido sem dado para D = 5 cm, e é descontínua em `j = 0` quando combinada com a regra
   descendente.
5. **Os limites monofásicos são consistentes?** `α → 0`: sim. `α → 1`: não, em nenhuma variante (`u_l → −∞`,
   `ε < 0`). Reversão: regular nos ramos; com transição contínua exige a regra descendente.
6. **As equações de conservação com inércia estão integralmente preservadas?** Sim: nenhuma equação, termo de
   inércia, fluxo ou fonte foi alterado; as variantes mudam só `u_g(j)`; sem pisos, cortes ou suavizações novas;
   balanço de massa no arredondamento em todas as corridas. Duas ressalvas que não são das variantes: o contorno do
   topo injeta líquido (o balanço fecha, o inventário físico não); os acumuladores de resíduo do `global_balance.csv`
   recomeçam do zero no restart.
7. **A junção está qualificada para refluxo e recessão?** Para refluxo de **líquido** com `λ₂ > 0`: sim com BBN,
   `BBN_SIN2` e `B1984/VBHERM`; não com `B1984/SMOOTH`. Ruptura e recessão só foram exercitadas com BBN (R27). Para
   `λ₂ ≤ 0` (gás arrastado para o oleoduto) não há configuração, e a literatura (Banda et al. 2015) só garante boa
   colocação com sinal fixo de `λ₂`. O valor 0,4184 m/s é uma razão de coeficientes ajustados, não uma medida direta.
8. **RESERVOIR/3621 está resolvido?** Não. A causa do 3132 está demonstrada (cruzamento `λ₂ = 0` na saída).
   `RESERVOIR` com α_res = 0,5 é recusado (BBN) ou funciona (B1984/VBHERM); com 0,8 o Newton falha (BBN) ou a junção
   recusa com 3621 em 0,36 s (B1984/VBHERM); com 0,95 o estado é não hiperbólico (3133). A composição do separador é
   gás, que o fechamento não representa. Não se concluiu que o refluxo no topo é impossível, e não se impôs `j_l ≥ 0`.
9. **Bloqueios restantes para SS1, SS2 e SS3**, por ordem de dependência:
   1. **Contorno do topo** — inventário/estado do separador e geometria do topo da bancada (dado); tratamento do
      cruzamento `λ₂ = 0` na saída. Atinge todo caso com queda de líquido após a descompressão: as duas corridas
      longas concluídas na R27 e os casos que param em 3132.
   2. **Limite de gás do fechamento** (`α → 1`) — remove `α_c`/8011 e permite o estado de gás na saída; é mudança de
      modelo (decisão do responsável; `B` de Shi sem dado para este tubo).
   3. **Junção com `λ₂ ≤ 0`** (configuração H9) — precisa de fechamento de bolhas no traço descendente do oleoduto.
   4. **Qualificação das variantes em corrida própria** (desde `t = 0`, não por reinício de estados BBN), falha 3623
      de `B1984/SMOOTH`, sensibilidade depuração/release, assinatura do restart.
   5. Convergência de malha/tempo e validação experimental — só depois dos anteriores.
   SS2 e SS3 dependem dos mesmos itens. Pela classificação experimental da matriz da R27: SS1 — T3C03 (conclui com
   líquido entrando pelo topo) e T3C05 (para no topo); SS2 — T4C06 (para no topo, em `λ₂ = 0`); SS3 — T3C08 (para no
   topo), T3C06, T3C11, T3C12 (concluem a janela com líquido entrando pelo topo).

## Vereditos

```
BENDIKSEN_ORIGINAL_AUDIT = PASS
CLOSURE_VARIANTS = PARTIAL
CONTINUOUS_TRANSITION = PARTIAL
HYPERBOLICITY = PARTIAL
MONOPHASIC_LIMITS = PARTIAL
JUNCTION = PARTIAL
TOP_BOUNDARY = FAIL
SS1_READINESS = NOT_READY
SS2_READINESS = NOT_READY
SS3_READINESS = NOT_READY
REGRESSION_GATE = PASS
CATENARY_V1_RC = NO_GO
PUSH = NOT_PERFORMED
MERGE = NOT_PERFORMED
```

Notas aos vereditos:

- `CLOSURE_VARIANTS = PARTIAL`: implementadas e verificadas (teste unitário, restart bit a bit, init A/B); não
  qualificadas em corrida própria; variante 5 não implementada; regra descendente parcial; nenhuma promovida ao padrão.
- `MONOPHASIC_LIMITS = PARTIAL`: limite de líquido consistente; limite de gás inexistente.
- `TOP_BOUNDARY = FAIL`: como qualificação para refluxo. O regime sem reversão não estava em questão.
- `REGRESSION_GATE = PASS`: caminho padrão e opções R13–R27 (58 linhas, 44 de 44 testes, pytest). Com as variantes:
  restart e init A/B PASS; depuração × release diverge até 10⁻² em 30 s (causa provável, não demonstrada:
  amplificação de arredondamento).

## Não feito (declarado)

- Limite de gás no Fortran (variante 5); qualquer alternativa conservativa para o topo; configuração H9.
- Jacobiano em precisão quádrupla com as variantes; coluna `U₃` da célula 64 (continua `NOT_RUN`).
- Corridas desde `t = 0` com as variantes; campanha dos 41 casos; mapas em outras pressões; figuras.
- Diagnóstico do 3623 de `B1984/SMOOTH`; explicação da sensibilidade depuração/release.
- Conferência dos dados bibliográficos (volume/número) contra as páginas de rosto.

## Próximo passo recomendado

Obter a geometria e o inventário do topo da bancada (separador, trecho horizontal, nível) e decidir o limite de gás do
fechamento. Sem esses dois itens, mais ablação de correlações só mede robustez numérica dentro de um regime em que o
contorno decide o resultado.

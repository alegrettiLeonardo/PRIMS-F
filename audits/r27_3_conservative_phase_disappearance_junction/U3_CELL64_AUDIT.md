# R27.3 — Coluna U₃ da célula 64 (fixture histórico)

## Evidência anterior

Rodadas 21–27.2: a auditoria do Jacobiano em precisão dupla acusava, na coluna `U₃` da célula 64 (célula que contém a
frente de penetração do riser, `cell_kind = 4`) no passo 831 → 832 de `r20/GBC_N51`, diferenças entre o Jacobiano
montado e as diferenças finitas que **cresciam** ao reduzir o passo: 6,96e-8 (h = 1e-5), 5,83e-6 (1e-8), 7,75e-6
(1e-10). A referência quádrupla nunca pôde ser feita porque o restart nativo (real64, com frentes rastreadas) não é
legível pelo build real128.

## Reprodução (fontes atuais, binário `79a4ca6`)

`evidence/quad_jacobian/jacd_h*.csv` — exatamente os números históricos:

| h relativo | dif. relativa máx. | dif. absoluta máx. | estimativa de erro da referência (absoluta) |
|---|---|---|---|
| 1e-5 | 6,96e-8 | 2,8e-5 | 7,1e-6 |
| 1e-8 | 5,83e-6 | 2,4e-3 | 1,6e-5 |
| 1e-10 | 7,75e-6 | 3,2e-3 | 3,4e-4 |

A diferença cresce quando h diminui (assinatura de ruído ∝ 1/h), mas excede a estimativa de erro da própria referência
em 4× a 150×: a auditoria em dupla não permitia decidir entre ruído subestimado e termo faltante.

## Hipótese e teste discriminante

Hipótese: a diferença é ruído das diferenças finitas em precisão dupla (a reconstrução da célula da frente resolve
equações internas até a tolerância da máquina; o ruído ~1e-13 dividido por h cresce quando h diminui), e não um termo
faltante no Jacobiano montado. Teste: mesma célula, mesmo estado, mesmo passo, em binary128 com h = 1e-12.

Ferramenta nova: `validation/diagnostics/ss1_mesh_20261123/r273_text_restart.py` — transforma, numa **cópia** das
fontes, a escrita/leitura do restart em texto dirigido por lista (um valor por registro), relaxa a identidade bit a bit
de escalas/geometria para 1e-12 e soma exatamente a palavra baixa de `U₁` (armazenamento DELTA) em real128. Conversor
em dupla (lê nativo, escreve texto) + build quádruplo (`r21_quad_build.sh`). O estado lido em real128 é o estado
real64 exato.

## Resultado (`evidence/quad_jacobian/jacq_h1e-12.csv`)

| coluna, célula 64 | máx. do Jacobiano montado | dif. absoluta máx. | dif. relativa máx. | erro estimado da referência |
|---|---|---|---|---|
| U₁ | 9,33e3 | 9,3e-9 | 9,9e-13 | 3,5e-17 |
| U₂ | 3,77e6 | 6,5e-9 | 1,7e-15 | 9,3e-13 |
| **U₃** | 4,08e2 | 4,6e-16 | **1,1e-18** | 6,1e-17 |

O Jacobiano montado da coluna `U₃` da célula 64 coincide com a referência quádrupla em 18 dígitos. **Hipótese
confirmada; nenhum termo faltante.** A hipótese registrada na R27.2 ("iteração interna truncada entra nas diferenças e
não no Jacobiano montado") descreve corretamente a origem do ruído, mas não é um defeito do Jacobiano.

Observação: os valores montados em dupla e em quádrupla diferem na 8ª casa (p. ex. coluna U₂: 3,77437146e6 ×
3,77437119e6, 7e-8 relativo). É o efeito, sobre o Jacobiano em dupla, da tolerância das equações internas da célula da
frente amplificado por `1/U₂` (`U₂` = 3,7e-5): erro de avaliação em dupla, compatível com convergência quadrática do
Newton até o nível 1e-7 relativo.

## Status

`U3_CELL64 = PASS` (PROVEN para este estado; fixture reproduzível: `r273/quad/runs/TXW/restart_step831.dat`,
`r273/quad/quadrun.sh`).

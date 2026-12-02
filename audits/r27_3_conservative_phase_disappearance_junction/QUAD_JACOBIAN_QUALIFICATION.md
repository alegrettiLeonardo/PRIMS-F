# R27.3 — Qualificação do Jacobiano em precisão quádrupla e mapas de hiperbolicidade

## 1. Jacobiano global de um estado com frentes rastreadas (passo 831 → 832 de `r20/GBC_N51`, 102 células)

Cinco caminhos pedidos e o que foi feito:

| caminho | feito? | onde |
|---|---|---|
| analítico (derivação) | sim, para a forma fatorada | `PRIMITIVE_RECOVERY_DERIVATION.md` §4 |
| implementado (montado) | sim | coluna `max_abs_assembled` dos CSV |
| diferenças finitas em dupla | sim, h = 1e-5, 1e-8, 1e-10 | `evidence/quad_jacobian/jacd_h*.csv` |
| diferenças finitas em quádrupla | sim, h = 1e-12 (binary128, mesmo estado) | `evidence/quad_jacobian/jacq_h1e-12.csv` |
| espelho Python | **não** (`NOT_RUN`); substituído pelo passo complexo/diferenças do teste unitário |

Classificação das 306 linhas (célula × componente): **A** = diferença relativa < 1e-9; **B** = diferença ≤ 10× a
estimativa de erro da referência (inconclusivo); **C** = diferença > 10× essa estimativa.

| tipo de célula (`cell_kind`) | linhas | dupla h = 1e-5 | quádrupla h = 1e-12 | conclusão |
|---|---|---|---|---|
| 1 — oleoduto estratificado | 147 | 147 A (máx. 6,1e-10) | 49 A, 5 B, 93 C (coluna U₃ ≤ 3,4e-16; U₂ ≤ 2,4e-6; U₁ ≤ 3,5e-3) | **verificado em dupla**. Em quádrupla o passo absoluto (4,4e-13) é menor do que a tolerância interna do fechamento estratificado (`tol = 1e-12`): a *referência* fica contaminada, não o Jacobiano |
| 2 — riser bifásico | 33 | 33 A | 33 A (1e-22 … 1e-18) | verificado nas duas |
| 4 — célula da frente do riser (64) | 3 | 2 B, 1 C | 3 A (≤ 9,9e-13) | verificado em quádrupla (`U3_CELL64_AUDIT.md`) |
| 8 — riser líquido com gás evanescente (`U₂` ~ 1e-21) | 114 | 76 A, 36 B, 2 C (pior: 0,999 relativo, passo não resolve `U₂`) | **114 A** (≤ 7,8e-19) | verificado em quádrupla; as "discrepâncias" em dupla eram resolução do passo |
| 5 — células da junção (51, 52) | 6 | 2 B, 4 C | 1 B, 5 C (5,6e-5 … 9,2e-4) | **aproximado por construção**: o Jacobiano da face usa o teorema da função implícita com os mapas elementares derivados numericamente (`junction_seal_ijac_eps`); erro relativo ~1e-4, igual nas duas precisões |
| 6 — célula de entrada | 3 | 3 A | 1 A, 2 C (≤ 3,0e-4) | verificado em dupla; em quádrupla, mesma contaminação da tolerância interna |

Leitura: nenhuma linha indica termo faltante. O único Jacobiano que não é exato é o da face da junção (erro ~1e-4
relativo, conhecido desde a R12/R13); ele não impede a convergência (resíduos 1e-11 … 1e-12 nas janelas), mas limita a
taxa a superlinear nas células 51–52. Derivar analiticamente os dois mapas elementares é a melhoria possível
(`NOT_RUN`).

## 2. Derivadas novas da R27.3

`drift_q_si` e o Jacobiano fatorado: verificados contra diferenças e passo complexo no teste unitário (dupla).
Verificação em quádrupla das derivadas novas: **`NOT_RUN`** — o estado `GBC_N51` usa o fechamento BBN legado (caminho
`DIRECT`); um estado com `FACTORED` exigiria converter um restart das janelas da R27.3 (formato 4) com o mesmo
conversor. Ferramenta pronta, corrida não feita.

## 3. Mapa de hiperbolicidade amostrado (não é prova global)

`validation/diagnostics/ss1_mesh_20261123/r273_hyp_map.f90`, escalas físicas do solver (ω_P = 101 325 Pa, ω_ρ = 997,05
kg/m³, C_g = 289,9 m/s, C_l = 1498 m/s). Malha: pressão **absoluta** 1,0 … 5,5 bar a (passo 0,5; cobre os 2–4 bar a
do separador e a base do riser); 9 inclinações (2,334° … 76,3°); `j` de −3 a 6 m/s (passo 0,05, escoamento reverso
incluído); `α` = 1/60 … 59/60 e `e` = 1e-3, 1e-4, 1e-6, 1e-8, 1e-10, 1e-12, 1e-14, **0**.
Resultado em `evidence/hyperbolicity/hyp_map_r273.csv`:

| configuração | estados por pressão | estritamente hiperbólicos | separação mínima (1 / 2 / 5,5 bar a) | λ₂ ≤ 0 | λ₂ (m/s) |
|---|---|---|---|---|---|
| B1984 + VBHERM + `SHI_PROFILE` | 109 143 | 109 143 (todas as 10 pressões) | 9,5 / 15,1 / 29,6 m/s | ~40 % dos estados | −14,1 … +7,4 |
| B1984 + SMOOTH + `SHI_PROFILE` | 109 143 | 109 143 | 9,6 / 15,2 / 29,7 m/s | ~39 % | −14,1 … +7,4 |
| `SHI2005` | 105 885 | 105 885 até 4,5 bar a; 2 estados sem recuperação em 5,0 bar a e alguns em 5,5 (status ≠ 0, ver CSV) | 16,2 / 25,5 / 35,7 m/s | ~43 % | −18,7 … +9,6 |

Total: 3,24 milhões de estados, nenhum com espectro complexo. Pior separação sempre longe do limite gasoso
(θ = 50°, `e` ≈ 0,10–0,13, `j` = 2,45 m/s); com `e ≤ 1e-3` a separação mínima é 45,8 m/s (1 bar a).

**Absoluta × manométrica**: o mapa da R27.2 ("1–3 bar") cobria 1–3 bar a, isto é, só a metade inferior da faixa
experimental (as tabelas de BBN dão `Ps` absoluto de 2 a 4 bar a; com a coluna do riser a base chega a ~5 bar a). O mapa atual
cobre a faixa inteira. A separação cresce com a pressão: a faixa que faltava é a mais favorável.

**Dependência da acústica**: o mesmo mapa com a adimensionalização do teste unitário (som ~12× mais lento) dá espectro
complexo em 7–21 % dos estados de `SHI2005` e nenhum nos de `SHI_PROFILE`. A hiperbolicidade de `SHI2005` depende da
razão deslizamento/velocidade do som; com as propriedades físicas da bancada ela vale em toda a malha.

Estados reais: nas janelas concluídas nenhuma avaliação foi recusada por espectro complexo (`rejected_proposals.csv`:
status de montagem 0, 3624, 1621, 3621, 1624, 3623 — todos de junção).

## 4. Status

`QUAD_JACOBIAN = PARTIAL` (estado legado com frentes: verificado; derivadas novas em quádrupla e espelho Python:
`NOT_RUN`). `HYPERBOLICITY_SAMPLED_DOMAIN = PASS`. `HYPERBOLICITY_GLOBAL_PROOF = NOT_VERIFIED`.

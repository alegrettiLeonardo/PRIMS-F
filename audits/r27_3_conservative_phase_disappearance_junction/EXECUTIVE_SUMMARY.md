# R27.3 — Desaparecimento conservativo de fase e consolidação da junção: sumário executivo

Data: 2026-12-01. Branch `feature/r27-3-conservative-phase-disappearance-junction` (de `b6b8896`). Commits de código
`e7d7873`, `79a4ca6`, `5cd1396`; ferramentas `2abadc7`, `cd88a6e`. **Sem push, sem merge.** Baseline R26 congelada;
nenhuma opção nova promovida ao padrão; campanha dos 41 casos não iniciada.

## Em cinco frases

1. A parada no esvaziamento do topo do riser tinha causa algébrica (PROVEN): o fechamento com limite gasoso escrito em
   `(α, u_l, u_g)` cancela `1 − C₀α` e o Jacobiano da célula que esvazia carrega ruído ∝ 1/U₁ (1e27, depois ∞).
2. A mesma relação reescrita com o holdup `e = U₁/ρ_l` e a velocidade relativa fatorada (`gas_limit_recovery='FACTORED'`)
   torna `e = 0` um ponto ordinário; com o limite de célula doadora de Jacobiano exato (`BOUND`) e Newton restrito a
   `U₁ ≥ 0` (`ACTIVE_SET`), células do riser chegam a `U₁ = 0` exato e voltam a encher, sem piso, com 0 kg de líquido
   pelo topo e balanço ≤ 1e-10 kg.
3. Na junção, a face selada passou a ser admitida por `u_g(U_M) ≥ 0` (choque do fluxo côncavo) e foi criada a
   transmissão reversa H4R com Bendiksen espelhado: janelas críticas com topo gasoso 0/10 (R27.2) → 6/10 (só P1) →
   **9/10** (P1 + P3); a que resta (T3C05; e T3C11 desde t = 0 aos 102 s) exige uma região bifásica atrás da frente.
4. O SS1 de referência (T3C02) é preservado (T 79,48 s × golden 79,47 s; ΔP 0,208 bar; 12 selos); a coluna U₃ da célula
   64 confere com a referência quádrupla em 1e-18; hiperbolicidade amostrada em 3,24 milhões de estados até 5,5 bar a.
5. SS2 e SS3 não foram reproduzidos (T4C06 e T3C03 INDETERMINATE em 600 s; T3C11 para na junção); duas paradas
   preventivas de disco por expansão do *pagefile* do Windows interromperam a fila: campanha BLOCKED.

## Respostas

1. **Primeira causa da falha de desaparecimento do líquido?** Linha de quantidade de movimento do Jacobiano da célula
   que esvazia contaminada por ruído ∝ 1/U₁ (gradiente da fonte `(A₁ − u_l e₁)/U₁` e fechamento derivado em
   `(α, u_l, u_g)` com `1 − C₀α` cancelando); o Newton deixa de corrigir U₃ (6000) e a atualização exponencial leva U₁ a
   subnormal (4900). Secundária: face de saída com `1 − α` (resíduo 1e-16). PROVEN.
2. **As soluções da R18 eram aplicáveis?** Só em parte: funcionam para o gás porque o fechamento é regular em `α → 0`;
   em `α → 1` o fechamento com limite gasoso é singular na parametrização usada — o defeito era de variáveis, não de
   globalização.
3. **Quais das quatro correções experimentais foram mantidas?** Os conceitos de (1) atualização exponencial e
   (2) limite de fluxo líquido, nas formas `ACTIVE_SET` e `BOUND` (com Jacobiano exato). (3) derivada unilateral do
   contorno e (4) recuperação de gás puro ficam só no caminho DIRECT (R27.2 inalterada). Ablação: G0 0/11, GF 0/11,
   GFA 0/11, GFB 6/11, GFR 10/11.
4. **Recuperação regularizada por equivalência algébrica?** Sim: mesma relação, fator `e` dividido analiticamente;
   FACTORED = DIRECT dentro de 3e-14/e onde o direto resolve.
5. **α = 1 tratado exatamente?** Sim: `U₁ = 0` exato é estado admissível, ocorre e persiste nas corridas.
6. **Reaparecimento conservativo?** Sim, por fluxo de face; 1–14 células do riser por janela esvaziam abaixo de 1e-10
   e voltam a encher acima de 1e-3; fluxo único por face.
7. **MUSCL preserva positividade?** Depois da correção de `5cd1396` (limite pela média da célula), sim em 4/4 janelas
   executadas; PARTIAL (7 janelas não executadas; limitador do gás com MUSCL não revisado).
8. **BE/BDF2 atravessam os eventos sem travamento?** BE sim (demonstração + 10/11 janelas). BDF2 sim em 4/4 com redução
   de ordem nos eventos (475–728 reinícios por positividade por janela).
9. **Janelas críticas concluídas?** 9/10 (10/11 com T3C06).
10. **Jacobiano quádruplo aprovado?** PARTIAL: estado legado com frentes verificado (riser e célula 64 em 1e-18…1e-22;
    junção aproximada ~1e-4 por construção); derivadas novas em quádrupla e espelho Python NOT_RUN.
11. **Coluna U₃ da célula 64 resolvida?** Sim: era ruído das diferenças em dupla; 1,1e-18 contra a quádrupla.
12. **Divergência debug/release explicada?** Sim no terceiro caso: bifurcação num passo com resíduo a menos de 2× da
    tolerância; diferenças ≤ 0,3 % da excursão; e um *overflow* real (só visível no build de depuração) foi corrigido.
13. **Configurações admissíveis para λ₂ ≤ 0?** Sim: selada enquanto `u_g(U_M) ≥ 0`; H4R quando `u_g(U_M) < 0`. Falta
    H7R (frente + reversa contra oleoduto estratificado).
14. **Frente única suficiente?** Não (INSUFFICIENT): T3C05 e T3C11 exigem região de golfada aerada atrás da frente.
15. **Foi necessário generalizar?** Sim, minimamente (estratégia A); a estratégia C foi especificada, não implementada.
16. **Recessão sem alimentação líquida externa?** Sim nas quatro janelas prioritárias (T3C04, T4C09, T4C06, T3C03), com
    0 kg pelo topo e `j*` não deslocado.
17. **T3C02 preservado?** Sim (6/6 critérios de não-regressão).
18. **SS2 reproduzido?** Não: T4C06 desde t = 0 INDETERMINATE (um ciclo bloqueado de 308 s e ciclos curtos irregulares).
19. **SS3 reproduzido?** Não: T3C11 para em 102 s (junção); T3C12/T4C01 NOT_RUN.
20. **Convergência demonstrada?** Temporal PARTIAL (2 níveis, ΔT 0,44 %); espacial NOT_RUN.
21. **Gargalos N401?** Profiling NOT_RUN. Medido: a face da junção é 64–85 % da CPU; com topo gasoso o T4C06 custa
    22 s de CPU por s simulado (eventos de esvaziamento e 14 selos limitam Δt).
22. **Bloqueios que permanecem?** H7R/estratégia C; SS2/SS3; convergência espacial; custo da face reversa
    (Jacobiano por diferenças); limitador MUSCL do gás; disco (C: no piso por expansão do *pagefile*).
23. **Aptos à campanha de 41 casos?** Não (BLOCKED).

## Matriz

| ID | HIPÓTESE | CAUSA RAIZ | SOLUÇÃO | TESTE | EVIDÊNCIA | STATUS | COMMIT |
|---|---|---|---|---|---|---|---|
| H1 | Paradas no esvaziamento vêm do Jacobiano singular em U₁ → 0 | `1 − C₀α` cancelando; gradientes ∝ 1/U₁ | forma fatorada em `e` | mesma janela, DIRECT × FACTORED | `D2.ntrace.csv`, `D1b.nfail.csv`; T4C06 +0,6 s → concluída | PASS / PROVEN | `e7d7873` |
| H2 | `U₁ = 0` com direção negativa trava o Newton | limitador sem derivada; exp não trata 0 | `BOUND` + `ACTIVE_SET` | ablação GF/GFA × GFB | 0/11 × 6/11 | PASS / PROVEN | `e7d7873` |
| H3 | Peças da R27.2 bastam | — | — | ablação G0…GEL | 0/11 | REFUTED | — |
| H4 | λ₂(U_M) > 0 é condição necessária da face selada | teste legado mais forte que a física | `u_g(U_M) ≥ 0` (choque) | derivação + janelas | `JUNCTION_LAMBDA2_NONPOSITIVE.md` | PASS / PROVEN (derivação); *gap seals* 0 nas corridas | `79a4ca6` |
| H5 | Com `u_g(U_M) < 0` o gás precisa entrar no oleoduto | bloqueio mal posto | H4R + Bendiksen espelhado | GFB × GFR | 4 janelas 6000/9621 → concluídas | PASS / SUPPORTED | `79a4ca6` |
| H6 | T3C05 cabe em H4R | não: oleoduto estratificado sem raiz | H7R (não implementada) | varredura em z | `JUNCTION…` §5 | FAIL / PROVEN (necessidade) | — |
| H7 | MUSCL falha por limite com valor de face | positividade exige a média da célula | limite pela média + linha ±β | GFRM antes/depois | 0/2 → 4/4 | PASS / PROVEN | `5cd1396` |
| H8 | Divergência U₃ célula 64 é ruído | tolerância interna ÷ h | — | quádrupla h = 1e-12 | 1,1e-18 | PASS / PROVEN | `2abadc7` (ferramenta) |
| H9 | Debug × release só arredondamento | passo no limite da tolerância; + *overflow* real | guarda do quociente | `check_all` na janela T4C06 | `dbgrel2.log` | PASS / PROVEN | `5cd1396` |
| H10 | SS1 preservado com a configuração nova | — | — | T3C02 desde t = 0, 6 critérios | `R272_SS1_GOLDEN_BENCHMARK.md` | PASS / PROVEN | `79a4ca6` |
| H11 | SS2/SS3 emergem com topo gasoso | — | — | T4C06, T3C03, T3C11 desde t = 0 | INDETERMINATE / parada | FAIL / NOT_VERIFIED | — |
| H12 | Hiperbolicidade em 2–5,5 bar a | — | — | mapa amostrado, escalas físicas | 3,24 M estados reais e distintos | PASS / SUPPORTED (não prova global) | `cd88a6e` |

## Veredito

```
OPERATIONAL_SAFETY           = PASS
R26_BASELINE                 = FROZEN
R272_SS1_BENCHMARK           = PASS
R18_PHASE_AUDIT              = PASS
LIQUID_DISAPPEARANCE_CAUSE   = PROVEN
PRIMITIVE_RECOVERY           = QUALIFIED
MONOPHASIC_LIQUID_LIMIT      = PASS            (inalterado; regressão idêntica)
MONOPHASIC_GAS_EXACT         = PASS
LIQUID_DISAPPEARANCE         = QUALIFIED
LIQUID_REAPPEARANCE          = QUALIFIED       (nas janelas; verificação independente NOT_RUN)
MUSCL_POSITIVITY             = PARTIAL
BE_POSITIVITY                = PASS
BDF2_POSITIVITY              = PARTIAL
CRITICAL_WINDOWS_GAS_TOP     = 9/10
GAS_RESERVOIR                = QUALIFIED
HYPERBOLICITY_SAMPLED_DOMAIN = PASS
HYPERBOLICITY_GLOBAL_PROOF   = NOT_DEMONSTRATED
MUSCL_JACOBIAN_QUAD          = PARTIAL
U3_CELL64                    = RESOLVED
DEBUG_RELEASE_EQUIVALENCE    = PASS
JUNCTION_LAMBDA2_POSITIVE    = QUALIFIED
JUNCTION_LAMBDA2_ZERO        = PARTIAL
JUNCTION_LAMBDA2_NEGATIVE    = PARTIAL
SINGLE_FRONT_ARCHITECTURE    = INSUFFICIENT
ARCHITECTURE_EXTENSION       = PARTIAL
SEAL_FORMATION               = QUALIFIED
SEAL_RUPTURE                 = QUALIFIED
SEAL_RECESSION               = QUALIFIED
ERROR_3132                   = RESOLVED
ERROR_3621                   = PARTIAL
RESTART_PHASE_TRANSITIONS    = PARTIAL
MASS_CONSERVATION            = PASS
MOMENTUM_BALANCE             = PASS
POSITIVITY                   = PASS
SS1_T3C02                    = PRESERVED
SS1_READINESS                = NOT_READY
SS2_READINESS                = NOT_READY
SS3_READINESS                = NOT_READY
SPATIAL_CONVERGENCE          = NOT_RUN
TEMPORAL_CONVERGENCE         = PARTIAL
N401_PERFORMANCE             = NOT_RUN
LEGACY_REGRESSION_GATE       = PASS
NEW_VARIANT_QUALIFICATION    = INCOMPLETE
CAMPAIGN_41_CASES            = BLOCKED
CATENARY_V1_RC               = NO_GO
PUSH                         = NOT_PERFORMED
MERGE                        = NOT_PERFORMED
```

## Rastreabilidade

Documentos deste diretório; figuras em `plots/`; evidências em `evidence/` (golden, hiperbolicidade, Jacobiano
quádruplo, selo, casos, regressão); dados brutos em `…/PRIMS-F-ss1-mesh-results-20261123/r273/`; integridade em
`MANIFEST_SHA256.txt`.

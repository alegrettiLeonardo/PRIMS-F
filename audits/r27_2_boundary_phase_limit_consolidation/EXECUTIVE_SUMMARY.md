# R27.2 — Consolidação do limite de fase e do contorno: sumário executivo

Data: 2026-11-30. Branch `feature/r27-2-boundary-phase-limit-consolidation` (de `9bbcc56`). Commits de código `357d8c5`,
`abdea30`, `3b9d23d`; teste `78617a2`. **Sem push, sem merge.** Baseline R26 congelada; nenhuma opção nova promovida ao
padrão; campanha dos 41 casos não iniciada.

## Em cinco frases

1. O fechamento ganhou um limite gasoso (`SHI_PROFILE`, adaptação de Shi 2005 sobre Bendiksen; e `SHI2005` fiel): `u_g → j`,
   `j_l → 0` com `u_l` finito quando α → 1; `∂U₃/∂j > 0` e hiperbolicidade estrita em 419 040 estados por configuração;
   os dois estados 8011 da R27 ficam hiperbólicos com `ε/ρ_l ≥ 0,10`.
2. O contorno do topo passou a ter estado externo físico (`GAS_RESERVOIR`, `LIQUID_RESERVOIR`) por acoplamento cinemático
   de Godunov: a não-entrada de líquido (ou de gás) é consequência do estado externo, e a troca do número de
   características (λ₂ = 0, a falha 3132 de T4C06) é atravessada.
3. **A convergência das variantes da R27.1 dependia do líquido injetado pelo topo**: com o mesmo fechamento, contorno legado
   e conexão submersa concluem 10/10 janelas críticas; com a conexão exposta ao gás, 0/10 — todas param quando a célula
   do topo esvazia de líquido, um problema de desaparecimento de fase do solver implícito, não do contorno.
4. A referência SS1 (caso 2 da Tabela 3) roda desde t = 0, com estado estacionário próprio, fechamento novo e conexão
   exposta ao gás: SS1, T = 79,5 s, A = 0,208 bar, 7 ciclos estabelecidos, 12 selos, nenhum líquido entrando pelo topo.
5. Os outros casos só correm com a conexão submersa (44–91 kg de líquido externo) e não reproduzem a classe experimental
   (SS3 → SS2/SS1; SS2 e T3C03 sem ciclo estabelecido): prontidão NOT_READY para os três regimes.

## Respostas

1. **Fechamento com limite gasoso consistente**: `SHI_PROFILE` sobre B1984/VBHERM/regra descendente (recuperação única até
   α = 0,9999, hiperbólico na malha) e `SHI2005`. BBN + extensão `ABS` com limite gasoso tem raízes múltiplas (378/2 928):
   não recomendado.
2. **ε = 0 eliminada?** Sim no domínio investigado: `min ε/ρ_l = ρ_g/ρ_l` (o valor do gás puro); demonstração analítica
   para os ramos, malha para os intervalos de transição.
3. **Hiperbolicidade demonstrada?** Numérica, na malha declarada (1–3 bar, 9 inclinações, α até 0,9999, j de −3 a 6 m/s):
   todos os estados estritamente hiperbólicos, separação ≥ 10,6 m/s. Não é prova global.
4. **8011?** Resolvido no nível do estado (replay independente) e sem reaparecimento nas corridas; as janelas com conexão
   exposta param por outro motivo.
5. **Reservatório gasoso?** Implementado e qualificado como operador; nas corridas, PARTIAL (esvaziamento do topo).
6. **Reservatório líquido?** Implementado e qualificado como cenário de sensibilidade; não é reprodução da bancada.
7. **Separador finito necessário?** Não para a conexão exposta (reduz-se ao reservatório gasoso); para a conexão submersa
   sim, mas sem a geometria da bancada não decidiria nada. Não implementado (NOT_RUN).
8. **O refluxo pelo topo depende da condição externa?** Sim, inteiramente: 0 kg com conexão exposta, 44–123 kg com conexão
   submersa ou contorno legado nas mesmas janelas.
9. **RESERVOIR/3621?** O dado arbitrário do RESERVOIR foi substituído por estados externos físicos (topo: resolvido); o
   3621 da junção (λ₂ ≤ 0 na base) continua sem configuração (SHI2005 o atinge em todos os fixtures).
10. **3132 de T4C06?** O cruzamento λ₂ = 0 é atravessado; a corrida segue só com conexão submersa (com a exposta para
    0,6 s depois, no esvaziamento).
11. **Configurações para λ₂ ≤ 0?** No topo, sim (acoplamento cinemático). Na junção, não: falta fechamento para gás
    entrando na região líquida do oleoduto e a arquitetura tem uma só frente.
12. **Selo?** Formação e ruptura qualificadas (12/11, 8/7, 8/7, 5/5, 3/2 desde t = 0); recessão PARTIAL (só com líquido
    disponível no topo).
13. **Jacobiano quádruplo?** Não refeito (PARTIAL); derivadas novas verificadas em 40 dígitos por outro caminho.
14. **Depuração × release?** Explicada: arredondamento desde o 1º passo → teste de parada do Newton → um passo aceito num
    build e rejeitado no outro → malhas temporais diferentes; diferença da ordem do erro de Δt/2 em 2 de 3 casos.
15. **Variantes desde t = 0?** Sim: seis corridas (T3C02 × 2 contornos, T3C03, T4C06, T3C11, T3C12).
16. **SS1 consistente?** Sim para T3C02 (referência); não demonstrado para os outros SS1.
17. **SS2?** Não: T4C06 sem ciclo estabelecido em 600 s, dependente de líquido externo.
18. **SS3?** Não: T3C11 → SS2, T3C12 → SS1.
19. **Limitações que exigem mudança**: (i) desaparecimento da fase líquida numa célula (Jacobiano e matriz de Roe com célula
    de gás puro, Jacobiano do limitador de líquido); (ii) configuração H9 da junção (fechamento de bolhas no oleoduto +
    múltiplas frentes); (iii) geometria do separador da bancada; (iv) Jacobiano quádruplo com as relações novas.
20. **Apto à campanha global?** Não (`BLOCKED`).

## Rastreabilidade

| ID | hipótese | causa | implementação | teste | evidência | status | commit |
|---|---|---|---|---|---|---|---|
| P1 | α_c/8011 vêm da ausência de limite gasoso | `α C0 > 1` ⇒ `ε < 0` | `SHI_PROFILE`, `SHI2005` | `test_gas_limit_closure`, mpmath, mapas | `PHASE_LIMIT_DERIVATION`, `HYPERBOLICITY_QUALIFICATION`, `ERROR_8011_REPLAY` | PASS | `357d8c5` |
| P1b | a construção da R27.1 é Shi 2005 | — | classificada: adaptação; afirmação "α ≤ B inalterado" refutada | código + PDF | `SHI_CLOSURE_AUDIT` | REFUTED (como reprodução) | — |
| P2a | o retorno de líquido é do contorno legado | estado externo implícito = interior | `GAS_RESERVOIR`, `LIQUID_RESERVOIR` | `test_kinematic_reservoir` | `TOP_BOUNDARY_CONTRACT` | PROVEN | `357d8c5` |
| P2b | a convergência da R27.1 dependia desse retorno | topo esvazia sem ele | — | 88 corridas | `ABLATION_MATRIX.csv` | PROVEN | — |
| P2c | o esvaziamento é tratável com as regras do gás | 3090, fração-até-a-fronteira, positividade, α ≥ 1 | 4 peças opt-in | DBG1–9, C110S_LQ | `GAS_RESERVOIR_QUALIFICATION` § 3 | PARTIAL (necessárias, não suficientes) | `3b9d23d` |
| P3a | 3132 é o cruzamento λ₂ = 0 | contagem de características | acoplamento cinemático | T4C06 | `ERROR_3132_REPLAY` | PROVEN / PARTIAL | `357d8c5` |
| P3b | a regra descendente só contorna λ₂ ≤ 0 | desloca `j*` 6–15 % | — | ablação | `JUNCTION_LAMBDA2_TRANSITION` | SUPPORTED | — |
| P3c | SHI2005 é inadequado perto da horizontal | `m(θ)` → 0: `j*` ≈ −0,17 m/s | — | 20 corridas, 3621 | `RESERVOIR_3621_AUDIT` | SUPPORTED | — |
| P4.2 | a divergência depuração × release é defeito das variantes | arredondamento + decisão de passo | — | pares R27.1, Δt/2 | `DEBUG_RELEASE_EQUIVALENCE` | REFUTED (mecanismo numérico geral) | — |
| P4.3 | o restart transporta caches da outra lei | sem registro do fechamento | formato 4 + `REPLAY` | 8 testes | `RESTART_VARIANT_QUALIFICATION` | PASS | `abdea30` |
| P5 | o fechamento novo dá SS1 desde t = 0 | — | — | T3C02 × 2 | `SS1_SS2_SS3_READINESS` | SUPPORTED (1 caso) | — |

## Vereditos

```text
OPERATIONAL_SAFETY          = PASS
R26_BASELINE                = FROZEN
SHI_CLOSURE_AUDIT           = PASS
PHASE_LIMIT_IMPLEMENTATION  = PASS
MONOPHASIC_LIQUID_LIMIT     = PASS
MONOPHASIC_GAS_LIMIT        = PARTIAL
HYPERBOLICITY               = QUALIFIED
ERROR_8011                  = RESOLVED
GAS_RESERVOIR               = PARTIAL
LIQUID_RESERVOIR            = QUALIFIED
FINITE_INVENTORY_SEPARATOR  = NOT_RUN
RESERVOIR_3621              = PARTIAL
JUNCTION_LAMBDA2_POSITIVE   = QUALIFIED
JUNCTION_LAMBDA2_ZERO       = PARTIAL
JUNCTION_LAMBDA2_NEGATIVE   = FAIL
ERROR_3132                  = PARTIAL
SEAL_FORMATION              = QUALIFIED
SEAL_RUPTURE                = QUALIFIED
SEAL_RECESSION              = PARTIAL
MUSCL_JACOBIAN_QUAD         = PARTIAL
DEBUG_RELEASE_EQUIVALENCE   = PARTIAL
RESTART_VARIANTS            = PASS
VARIANT_FULL_TRANSIENT      = PARTIAL
LEGACY_REGRESSION_GATE      = PASS
NEW_VARIANT_QUALIFICATION   = INCOMPLETE
SS1_READINESS               = NOT_READY
SS2_READINESS               = NOT_READY
SS3_READINESS               = NOT_READY
CAMPAIGN_41_CASES           = BLOCKED
CATENARY_V1_RC              = NO_GO
PUSH                        = NOT_PERFORMED
MERGE                       = NOT_PERFORMED
```

Notas: `MONOPHASIC_GAS_LIMIT = PARTIAL` — o limite do fechamento está demonstrado; o desaparecimento da fase líquida numa
célula ainda não é atravessado pelo solver. `ERROR_8011 = RESOLVED` no nível do estado. `OPERATIONAL_SAFETY = PASS`: a
guarda manteve o piso de C: (mínimo 8,7 GB livres, por crescimento do pagefile do Windows fora da rodada), nenhuma parada
de emergência, nenhuma exclusão de resultados.

## Próximo passo

Tratamento numérico do desaparecimento da fase líquida (célula de gás puro no Jacobiano e na matriz de Roe de caminho,
Jacobiano consistente do limitador de líquido), sobre as quatro peças já commitadas — e, em paralelo, a geometria do
separador da bancada para decidir entre conexão exposta e submersa.

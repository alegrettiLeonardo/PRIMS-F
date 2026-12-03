# R27.7 — Burr Dynamic Closure and Conservative Junction Integration: sumário executivo

Branch `feature/r27-7-burr-dynamic-closure-conservative-junction` (de `c60ed5d`), Draft PR #9. Binário final
`prims_f_r277_c` (sha256 `1b2d23d8…`), fontes do commit `6b17a6c`.

## 1. Resultado em cinco linhas

1. **Implementação:** DYNAMIC_BURR + SUBCELL e o fechamento do traço da junção `BURR_TD` foram implementados. São
   conservativos (|Δm_l| ≤ 3,5e-7 kg em 900 s; ≤ 1,5e-10 kg nas janelas) e opt-in. O legado é idêntico bit a bit
   (8/8, T3C02 incluído).
2. **Falhas críticas:** a variante atravessa as três janelas críticas: 9624 e 9621 resolvidos, e em T3C11 a pressão
   fica admissível (≥ 2,243 bar contra 0,095 bar). 9623 é PARCIAL: a travessia se deve a outra sequência de passos.
   T3C11 completa desde t = 0 pela primeira vez.
3. **Física — variante:** o critério de Burr aplicado ao **próprio estado do traço** coloca o traço em deriva logo
   após o primeiro *blowout* e não o devolve ao estratificado. O gás passa a penetrar continuamente, e os ciclos
   severos são amortecidos. Resultados: T3C02 (SS1) → STABLE; T3C11 (SS3) → oscilação decaindo; T4C07 (SS2) → SS1 no
   limite; T4C20 (STABLE) → STABLE. **A variante não está qualificada fisicamente** e permanece opt-in.
4. **Física — legado e OSC:** T3C17 (OSC), com a variante inativa, cresce até um ciclo-limite SS2 (T 25,0 s contra 21,8 s). A variante não atua no caso OSC, que é transformado em SS2 também pelo legado. Já o controle T3C11 com o fechamento fixo para em 9624 (102,16 s) na primeira reabertura, ponto que a variante atravessa.
   **Legado:** o legado (traço estratificado) reproduz STABLE e SS1 nos casos completos, mas nunca OSC
   (0/8) e nunca completa SS3. O fechamento do traço da junção é o controle decisivo da fronteira entre regimes.
   Nenhuma das duas regras atuais (traço sempre estratificado, ou Burr no estado do traço) reproduz os cinco regimes.
5. **Próxima rodada:** formular o regime do traço a partir do escoamento do **oleoduto a montante** (célula
   adjacente ou nível de líquido de Taitel–Dukler na tubulação inclinada), não a partir do estado de aceleração do
   gás na junção. Testar nos mesmos cinco casos, com o classificador congelado.

## 2. Bloco de veredito

```text
GOVERNING_MODEL                    = BURR_DRIFT_FLUX
MIXTURE_INERTIA                    = PRESERVED
TWO_FLUID_MIGRATION                = NOT_PERFORMED

PR8_REVIEW                         = PASS
CI_MAIN                            = PASS
GIT_PULL_MAIN                      = PASS
R276_BASELINE                      = FROZEN
STORAGE_CAPACITY                   = PASS
BACKUP_RESTORE                     = PASS (bundle verificado; sha256 do bundle no MANIFEST)

BURR_EQUATION_TRACEABILITY         = PASS
BURR_DIMENSIONAL_CONSISTENCY       = PASS
TAITEL_DUKLER_AUDIT                = PASS
BURR53_AUDIT                       = PASS
PRINTED_CRITERION_AUDIT            = PASS
COUNTERCURRENT_APPLICABILITY       = PARTIAL
BHAGWAT_ORIGINAL_FIDELITY          = NOT_VERIFIED
SELECTED_PIPE_DRIFT_CLOSURE        = BENDIKSEN (closure_pipe_drift=2, B1984 com ramo descendente)

MONOTONE_DEFAULT                   = NOT_PROMOTED
DYNAMIC_BURR_SUBCELL_ROOT_CAUSE    = PROVEN
DYNAMIC_BURR_SUBCELL               = IMPLEMENTED
JUNCTION_NON_STRATIFIED_CLOSURE    = PARTIAL
H4_DYNAMIC_CLOSURE                 = PARTIAL
H4R_DYNAMIC_CLOSURE                = PARTIAL
H7R_DYNAMIC_CLOSURE                = PARTIAL

CONSERVATIVE_STATE_REMAP           = PASS
DYNAMIC_REGIME_TRANSITIONS         = PARTIAL
INTER_REGIME_FLUX                  = QUALIFIED
REGIME_TRANSITION_ADMISSIBILITY    = PARTIAL
STRATEGY_C_NECESSITY               = NOT_PROVEN
STRATEGY_C_IMPLEMENTATION          = NOT_REQUIRED

ERROR_9623_ROOT_CAUSE              = SUPPORTED
ERROR_9623                         = PARTIAL
ERROR_9624_ROOT_CAUSE              = SUPPORTED
ERROR_9624                         = RESOLVED
T3C11_PRESSURE_ANOMALY_CAUSE       = SUPPORTED
ERROR_9621                         = RESOLVED
PRESSURE_ADMISSIBILITY             = PASS
SEALED_FACE_CRITERION              = PARTIAL

GLOBAL_JACOBIAN_QUAD               = NOT_RUN
INTEGRAL_QUALIFICATION             = PARTIAL
MIXTURE_QUALIFICATION              = PARTIAL
MUSCL_GAS_POSITIVITY               = PARTIAL
MUSCL_LIQUID_POSITIVITY            = PARTIAL
BE_QUALIFICATION                   = PASS
BDF2_QUALIFICATION                 = PARTIAL
CRITICAL_WINDOWS_BE                = 2/2
CRITICAL_WINDOWS_BDF2              = 1/1
MASS_CONSERVATION                  = PASS
MOMENTUM_BALANCE                   = PASS
RESTART_QUALIFICATION              = PARTIAL

SS1_T3C02_BENCHMARK                = PRESERVED (legado, bit a bit) / REGRESSION com a variante (T3C02 → STABLE)
T3C11_FULL_TRANSIENT               = PASS (desde t = 0 até 600 s, variante)
T3C11_SIMULATED_REGIME             = INDETERMINATE (oscilação decaindo)
T3C11_EXPERIMENTAL_AGREEMENT       = FAIL
T3C12_FULL_TRANSIENT               = NOT_RUN
SS1_PHYSICAL_DEMONSTRATION         = PARTIAL (legado PASS; variante FAIL)
SS2_PHYSICAL_DEMONSTRATION         = FAIL (T4C07 → SS1 no limite, L_s/s_t = 1,04)
SS3_PHYSICAL_DEMONSTRATION         = FAIL

H4_OPTIMIZATION                    = NOT_RUN
MEASURED_SPEEDUP                   = NOT_MEASURED
N401_PERFORMANCE                   = NOT_RUN
SPATIAL_CONVERGENCE                = NOT_RUN
TEMPORAL_CONVERGENCE               = NOT_RUN

LEGACY_REGRESSION_GATE             = PASS (8/8 bit a bit)
NEW_VARIANT_QUALIFICATION          = FAIL
QUALIFIED_DOMAIN                   = PARTIAL
SS1_READINESS                      = NOT_READY

STABLE_REGIME                      = PASS (T4C20 → STABLE com a variante; legado 5/5)
OSC_REGIME                         = FAIL (T3C17 → SS2 em ciclo-limite, T 25,0 s vs 21,8 s; variante inativa; legado 0/8)
FIVE_REGIME_CLASSIFIER             = FROZEN (49f92667…)
FIVE_REGIME_VALIDATION             = FAIL (variante 1/5 completos corretos: só STABLE; legado R26 9/17)
GLOBAL_STABILITY_MAP               = PARTIAL (linear R26: 40/41 N51, 41/41 N101; não refeito para a variante)
FULL_CAMPAIGN                      = NOT_STARTED
CATENARY_V1_RC                     = NO_GO
```

Notas: `CRITICAL_WINDOWS_BE` conta as janelas BE T3C05 (41,084 s) e T3C11 (258,570 s), ambas completas, sendo T3C05
com o estado de 41,0844 s contornado. `INTEGRAL`/`MIXTURE`/`MUSCL` não foram requalificados com a variante: valem
as conclusões da R27.6 para os ramos inalterados. `RESTART_QUALIFICATION`: a regra do traço é função do estado
aceito (sem memória), mas a reprodução bit a bit por reinício não foi executada para a variante.

## 3. Respostas às 37 perguntas

1. **CI da main regularizado?** Sim: run 46935697315 em `c60ed5d` passou. As execuções do Draft #9 em `a618e56`
   também passaram.
2. **SHA da baseline R27.6?** `c60ed5dbe48d36f39acecae732856fd1945b1dab`, tag `R276_BURR_STRATIFIED_STABILITY_BASELINE`.
3. **Capacidade operacional adequada?** Sim: 46 GB livres em C:, uma execução pesada por vez sob guarda, nenhuma
   limpeza necessária.
4. **O que já existia em DYNAMIC_BURR?** Sonda de Burr por célula no estado aceito, regime congelado no passo,
   confirmação no convergido, três formas do critério e fechamentos de deriva 2–7 (R16).
5. **Causa da incompatibilidade com SUBCELL?** O fechamento estratificado fixo na reconstrução da frente (C) e a
   sonda do estado misto (F). A guarda de `main.f90` protegia esse defeito. Além disso, o traço da junção não tinha
   fechamento próprio (G).
6. **Inconsistência dimensional de Burr esclarecida?** Sim (R16): a Eq. (15) impressa usa ρ_l no lugar de ρ_g. As
   razões entre as formas são exatas (√(ρ_l/ρ_g), √(S_l/S_i)).
7. **Critério selecionado?** `TAITEL_DUKLER` (ρ_g S_i).
8. **Validade em contracorrente?** Definido sobre o candidato estratificado com velocidades com sinal: aplicável,
   sem validação experimental em contracorrente (PARTIAL).
9. **BHAGWAT_AZEVEDO2015 = publicação original?** Não reconferido nesta rodada (NOT_VERIFIED). Domínio j > 0.
10. **Fechamento não estratificado selecionado?** Bendiksen B1984 com ramo descendente (`closure_pipe_drift=2`).
11. **DYNAMIC_BURR + SUBCELL implementados?** Sim (commit `6b17a6c`).
12. **Os traços da junção recuperam estados admissíveis?** Sim nas janelas: pressão ≥ P_sep, conservação exata,
    0 passos inconsistentes. Fisicamente, porém, o traço em deriva é permissivo demais (ver 28–29).
13. **H4/H4R/H7R generalizados?** As configurações recebem o fechamento do traço via `id_left`, sem código novo de
    raiz. Funcionam nas janelas, mas não houve qualificação dedicada por configuração (PARTIAL).
14. **A transição dinâmica conserva massa e momento?** Sim: a mudança ocorre a U fixo, e os fluxos de face são
    únicos (resíduos ≤ 1,5e-10 kg nas janelas; resíduo de momento convergido ≤ 1,3e-6 Pa).
15. **Fluxos entre regimes matematicamente consistentes?** Sim: fluxo único por face e consistência F(U,U) = f(U)
    (derivação §4).
16. **Estratégia C necessária?** Não demonstrada (NOT_PROVEN). A falha física observada é a regra de seleção do
    traço, não a falta de regiões aeradas explícitas.
17. **9623 resolvido?** PARCIAL: a janela completa, mas por outra sequência de passos. A raiz em deriva no estado de
    41,0844 s não foi isolada.
18. **9624 resolvido?** Sim na janela: o traço vai a deriva no estado aceito 46 ms após a reabertura.
19. **Causa da pressão de 0,095 bar?** Pressão absoluta da célula da base do riser: rarefação de separação de
    coluna, com o líquido drenado pela junção e a face de gás selada (traço estratificado).
20. **9621 resolvido?** Sim na janela, com pressão admissível (≥ 2,243 bar).
21. **Critério da face selada fisicamente adequado?** O bloqueio excessivo vem do fechamento do traço, não do
    critério. A redução escalar não foi rededuzida para o sistema completo (PARTIAL).
22. **Jacobiano global quádruplo aprovado?** Não executado.
23. **MUSCL preserva a positividade das duas fases?** Não requalificado com a variante (R27.6 vale para os ramos
    inalterados).
24. **Janelas BE/BDF2 concluídas?** BE 2/2 (T3C05 contornada), BDF2 1/1.
25. **T3C02 preservado?** No legado, sim (bit a bit). Com a variante, não (STABLE).
26. **T3C11 concluído desde t = 0?** Sim, com a variante (600 s), mas sem reproduzir SS3.
27. **T3C12 concluído desde t = 0?** Não executado (prioridade dada aos cinco regimes representativos).
28. **SS2 fisicamente reproduzido?** Não: T4C07 → SS1 no limite (L_s 13,02 m vs 12,55 m), com período correto
    (75,6 s vs 76,1 s).
29. **SS3 fisicamente reproduzido?** Não.
30. **Aceleração computacional medida?** Não.
31. **N401 perfilado?** Não.
32. **Convergência espacial demonstrada?** Não (variante).
33. **Convergência temporal demonstrada?** Não (variante).
34. **Domínio qualificado?** O legado mantém o domínio da R27.6 (SS1 em T3C02). A variante só tem domínio numérico
    nas janelas e em STABLE.
35. **Bloqueios remanescentes?** A regra física do regime do traço da junção, OSC nunca reproduzido, SS3 e SS2 não
    reproduzidos e Jacobianos quádruplos.
36. **Aptos à campanha dos 41 casos?** Não.
37. **Link do Draft PR R27.7:** https://github.com/alegrettiLeonardo/PRIMS-F/pull/9

## 4. Matriz de hipóteses

| ID | HIPÓTESE | CAUSA | IMPLEMENTAÇÃO | TESTE | EVIDÊNCIA | STATUS | COMMIT |
|---|---|---|---|---|---|---|---|
| H1 | A guarda FIXED+SUBCELL protege um defeito real | fechamento 1 fixo na frente | `front_two_phase_closure` | legado 8/8; F_D111 | DERIVATION §2 | PROVEN / PASS | 6b17a6c |
| H2 | As correções C/F resolvem 9623 | — | idem | F_D111_T3C05_IM B2/B3 | mesma parada 41,0844 s | REFUTED / FAIL | 6b17a6c |
| H3 | O fechamento do traço da junção controla 9623/9624/9621 | traço estratificado sem solução após a reabertura | `BURR_TD` | JC_* | CRITICAL_FAILURES | SUPPORTED / PASS (janelas) | 6b17a6c |
| H4 | A nova tentativa só na rejeição do Newton basta | falha em `prepare_dissipation` do estado aceito | retry também na dissipação + reversão | J (b) → JC (c) | 9627 → 64,70 s | REFUTED (b) / PASS (c) | 6b17a6c |
| H5 | 0,095 bar é traço ou manométrica | — | — | `monitor.csv` | pressão absoluta da célula da base | REFUTED | — |
| H6 | 0,095 bar = separação de coluna com a face de gás selada | traço estratificado no *fallback* | `BURR_TD` | JC_T3C11_330 | p_rb ≥ 2,243 bar | SUPPORTED / PASS | 6b17a6c |
| H7 | Bhagwat serve ao traço | domínio j > 0 | — | JC_T3C05_IM_B3 | 0 passos em deriva | REFUTED | — |
| H8 | A variante preserva STABLE | — | — | V5_T4C20 | STABLE | PROVEN / PASS | 6b17a6c |
| H9 | A variante preserva SS1 (T3C02) | traço em deriva permanente após o *blowout* | — | V5_T3C02 | STABLE | REFUTED / FAIL | 6b17a6c |
| H10 | A variante reproduz SS3 (T3C11) | idem: amortecimento | — | V5_T3C11 | oscilação decaindo | REFUTED / FAIL | 6b17a6c |
| H11 | A variante reproduz SS2 (T4C07) | — | — | V5_T4C07 | SS1 no limite | REFUTED / FAIL | 6b17a6c |
| H12 | A variante reproduz OSC (T3C17) | a oscilação cresce até selar a base; a variante não atua | — | V5_T3C17 + V5X (reinício exato até 600 s) | SS2, ciclo-limite T 25,0 s | REFUTED / FAIL | 6b17a6c |
| H13 | Burr no estado do traço é a regra física adequada | aceleração do gás na junção torna o candidato sempre KH-instável | — | V5_* | trocas para deriva sem retorno | REFUTED (como formulado) | — |
| H14 | R27.6 demonstrou dois ciclos SS1 completos | — | — | `r277_cycle_events.py` | um completo + um interrompido | REFUTED (corrigido) | a618e56 |
| H15 | A estratégia C é necessária | — | — | — | falha atribuída à regra do traço | NOT_VERIFIED / NOT_RUN | — |
| H16 | O legado permanece bit a bit | — | opt-in | QR_c_* 8/8 | IDENTICAL | PROVEN / PASS | 6b17a6c |

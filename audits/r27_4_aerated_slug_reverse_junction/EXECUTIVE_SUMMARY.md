# R27.4 — Golfada aerada e consolidação da junção reversa: sumário executivo

Data: 2026-12-01. Branch `feature/r27-4-aerated-slug-reverse-junction` (de `8b476c4`). Código `a79869d`;
diagnósticos `95cef32`. **Sem push, sem merge.** Baselines R26 e R27.3 congeladas; campanha dos 41 casos não iniciada.
Ambiente limitado: Windows não reiniciado, C: 5,68 GiB (piso 5 GiB), *pagefile* 29,7 GB — só corridas curtas.

## Em cinco frases

1. **H7R** (ponte líquida aerada pela penetração reversa de gás: onda 1 + frente estratificado→aerado com os três saltos
   de Rankine–Hugoniot + continuidade dos três fluxos na junção) foi derivada e implementada (`MIRROR_H7R`): a janela
   T3C05 conclui e as janelas críticas com topo gasoso passam a **10/10** (11/11).
2. A causalidade é limpa: em 10 das 11 janelas a trajetória aceita é idêntica bit a bit à da R27.3; só T3C05 muda.
3. A estratégia C (células aeradas atrás da frente) **não se mostrou necessária**: a falha seguinte de T3C11 desde
   t = 0 (102,165 s, logo depois da que H7R removeu) é de outra natureza — a curva acústica do oleoduto atravessa um
   comutador C⁰ de Reynolds do fechamento estratificado e fica quase vertical em p; o problema H4 não tem raiz
   representável.
4. Matemática: FACTORED aprovado contra real128 (erro uniforme ≤ 5e-15 até `e = 0`; DIRECT perde 1/e dígitos); o critério
   selado `u_g(U_M) ≥ 0` é a velocidade de choque de um fluxo côncavo — verdadeiro para `SHI_PROFILE` (16,2 M pontos),
   falso para `SHI2005` (21,7 % não côncavo; corrigido); Bendiksen espelhado é a própria correlação por reflexão.
5. T3C02 (SS1) idêntico bit a bit à R27.3; SS2 e SS3 não demonstrados; convergência e N401 não executados por falta de
   espaço em disco.

## Respostas

1. **Causa que exige H7R**: na ponte (H7 admissível do lado do oleoduto, `s ≤ 0`), o gás do traço do riser desce
   (`u_g(U_M) = −0,857 < 0`, α_M = 0,40, j = −1,43 m/s na base): a face selada exigiria uma onda cinemática para dentro do
   riser, que viaja ao contrário; H4R não tem raiz porque o estado estratificado não recebe esse gás. O gás tem de entrar
   na ponte (PROVEN).
2. **H7R implementada?** Sim (`a79869d`, configuração 10, opt-in).
3. **Curvas de ondas admissíveis?** Verificadas em cada solução (`s ≤ 0`, `λ₁(U_L1) < s < λ₂(U_L1)`, `λ₁(U_A) < 0`,
   `λ₃(U_M) > 0`, `F_g < 0`): 0 recusas em T3C05; existência/unicidade sem prova (PARTIAL).
4. **Critério da face selada consistente?** Sim para fluxo côncavo (choque `0 → α_M` com velocidade `u_g(U_M)`); para
   não côncavo o correto é `min u_g` ao longo da onda — por isso foi restrito a `SHI_PROFILE`.
5. **Bendiksen espelhado adequado para H4R?** É a mesma correlação em coordenada refletida (θ′ = +2°, dentro de
   −30°…90°); aplicação a ponte com α ~ 0,4 não validada (PARTIAL).
6. **λ₂ = 0 qualificado?** A decisão não depende de λ₂(U_M) (depende de `u_g`); a faixa `λ₂ ≤ 0 < u_g` ocorreu 2 vezes
   (T3C05) e 9 (T3C05 com MUSCL) sem falha; sem estudo dirigido (PARTIAL).
7. **Janelas concluídas**: **10/10** (11/11 com T3C06).
8. **H7R isolada é suficiente?** Para as janelas, sim; para T3C11 desde t = 0, não (falha seguinte é do oleoduto).
9. **Frente única comprovadamente insuficiente?** Não (NOT_PROVEN depois de H7R).
10. **Arquitetura selecionada**: A (frente única + configurações locais), por ser a mínima que remove todas as falhas
    observadas; C registrada com critério observável de necessidade.
11. **Estratégia C implementada?** Não (não necessária nesta evidência).
12. **Regiões aeradas nascem/desaparecem conservativamente?** A região aerada só existe no leque da face; o fluxo é
    único por face; balanços ≤ 4,6e-12 kg em T3C05 (PARTIAL: não há região aerada de células).
13. **Recessão do selo qualificada?** Nas quatro janelas prioritárias (R27.3) e T3C05 (9 selos/8 rupturas) sem líquido
    externo.
14. **FACTORED aprovado em quádrupla?** Sim (480 estados, `e` até 0).
15. **BOUND e ACTIVE_SET preservam as equações discretas?** Sim: fluxo único por face; positividade da célula pela soma
    das saídas no Euler implícito; o conjunto ativo atua só no iterado, o resíduo completo decide a aceitação.
16. **MUSCL preserva positividade simultânea?** Líquido: sim (correção da R27.3). Gás: sem prova para a face
    reconstruída, sem violação observada (PARTIAL).
17. **BE/BDF2 qualificados?** BE sim (11/11 janelas; também no build de depuração). BDF2 + H7R: 3/4 (T4C01, T4C06,
    T3C12); T3C05 para (9621 a +9,9 s; 167 falhas do Newton de H7R em 320 tentativas) — PARTIAL. MUSCL + H7R: 4/4.
18. **Jacobiano completo das novas variantes aprovado?** Não (PARTIAL): faces H4R/H7R por diferenças da solução completa;
    real128 global NOT_RUN.
19. **T3C02 preservado?** Sim, bit a bit.
20. **T3C05 resolvido?** Sim.
21. **T3C11 ultrapassou os 102 s?** Ultrapassou a falha de 102,06 s; para em 102,165 s por outra causa (UNRESOLVED).
22. **SS2 reproduzido?** Não (não executado desde t = 0 nesta rodada; R27.3 INDETERMINATE).
23. **SS3 reproduzido?** Não.
24. **Convergência espacial?** NOT_RUN.
25. **Convergência temporal?** NOT_RUN nesta rodada (PARTIAL herdado: 0,44 %).
26. **Custo de H4R e H7R**: junção 57–96 % da CPU nas janelas; 9,1 ms por solução de face em T3C05 (H7R ativa) contra
    0,8–11 ms nas demais; custo isolado de H7R não cronometrado.
27. **Aceleração medida**: nenhuma (NOT_MEASURED).
28. **Bloqueios**: espaço em disco (reinício do Windows); comutador C⁰ do fechamento estratificado na curva acústica
    (T3C11); robustez do Newton de H7R com BDF2; SS2/SS3 desde t = 0; convergência; N401; Jacobiano das faces reversas;
    limitador MUSCL do gás.
29. **Aptos à campanha?** Não (BLOCKED).

## Matriz

| ID | HIPÓTESE | CAUSA | IMPLEMENTAÇÃO | TESTE | EVIDÊNCIA | STATUS | COMMIT |
|---|---|---|---|---|---|---|---|
| H1 | T3C05 exige gás entrando na ponte | `u_g(U_M) < 0` com ponte admissível | H7R | janela T3C05 GFR × GFH | 9621 → concluída, 283 soluções | PASS / PROVEN | `a79869d` |
| H2 | H7R não altera o resto | — | opt-in | 10 janelas + T3C02 | idênticas bit a bit (trajetória aceita) | PASS / PROVEN | `a79869d` |
| H3 | `u_g ≥ 0` é critério selado correto | velocidade de choque de fluxo côncavo | restrição a `SHI_PROFILE` | concavidade 16,2 M pontos | `SHI2005` 21,7 % não côncavo | PASS / PROVEN | `a79869d` |
| H4 | espelho de Bendiksen = mesma correlação | invariância por reflexão | — | derivação | `H4R_PHYSICAL_ADMISSIBILITY.md` | PASS / PROVEN (forma); PARTIAL (física α~0,4) | — |
| H5 | T3C11 a 102 s é H7R | sim (102,06 s) | H7R | T3C11 desde t = 0 | passa 102,06; para 102,165 | PASS / PROVEN | `a79869d` |
| H6 | a nova parada de T3C11 é do Newton interno de H4 | não: curva acústica estratificada quase descontínua (comutador C⁰) | retentativas + Newton completo | depuração `dbg4`–`dbg10` | salto de `U₃(U_L*)` 2,4e-3 em Δp = 2,2e-7 | FAIL / SUPPORTED | `a79869d` |
| H7 | estratégia C necessária | — | não implementada | janelas + T3C11 | nenhuma falha atribuível | NOT_APPLICABLE / REFUTED (nesta evidência) | — |
| H8 | FACTORED elimina cancelamento | divisão analítica do fator e | — | real128, 480 estados | ≤ 5e-15 uniforme; DIRECT 2,8e-2 em e = 1e-14 | PASS / PROVEN | `95cef32` |
| H9 | H7R robusta com BDF2 | Newton de seis incógnitas | — | GFH2 | T3C05 para; 167/320 falhas | FAIL / SUPPORTED | — |
| H10 | SS1 preservado | — | — | T3C02 900 s | idêntico bit a bit | PASS / PROVEN | — |

## Veredito

```
BACKUP_INTEGRITY              = PASS
SAFE_INTERRUPTION             = PASS
STORAGE_CAPACITY              = FAIL
LONG_CAMPAIGN_READINESS       = BLOCKED

R26_BASELINE                  = FROZEN
R273_BASELINE                 = FROZEN
SS1_T3C02_BENCHMARK           = PRESERVED

H4R_IMPLEMENTATION            = PASS
H4R_PHYSICAL_ADMISSIBILITY    = PARTIAL
SEALED_FACE_CRITERION         = QUALIFIED
H7R_ROOT_CAUSE                = PROVEN
H7R_IMPLEMENTATION            = PASS
H7R_WAVE_CURVES               = PARTIAL
H7R_CONSERVATION              = PASS

JUNCTION_LAMBDA2_POSITIVE     = QUALIFIED
JUNCTION_LAMBDA2_ZERO         = PARTIAL
JUNCTION_LAMBDA2_NEGATIVE     = PARTIAL

CRITICAL_WINDOWS_GAS_TOP      = 10/10
T3C05                         = RESOLVED
T3C11_JUNCTION_FAILURE        = UNRESOLVED

SINGLE_FRONT_ARCHITECTURE     = NOT_PROVEN
STRATEGY_C_NECESSITY          = NOT_PROVEN
STRATEGY_C_IMPLEMENTATION     = NOT_REQUIRED
AERATED_SLUG_ARCHITECTURE     = PARTIAL
TOPOLOGY_TRANSITIONS          = PARTIAL

SEAL_FORMATION                = QUALIFIED
SEAL_RUPTURE                  = QUALIFIED
SEAL_RECESSION                = QUALIFIED

FACTORED_QUAD                 = PASS
BOUND_QUALIFICATION           = PASS
ACTIVE_SET_QUALIFICATION      = PASS
MONOPHASIC_GAS_EXACT          = PASS
LIQUID_DISAPPEARANCE          = QUALIFIED
LIQUID_REAPPEARANCE           = QUALIFIED

MUSCL_LIQUID_POSITIVITY       = PASS
MUSCL_GAS_POSITIVITY          = PARTIAL
BE_POSITIVITY                 = PASS
BDF2_POSITIVITY               = PARTIAL
GLOBAL_JACOBIAN_QUAD          = PARTIAL

HYPERBOLICITY_SAMPLED_DOMAIN  = PASS
HYPERBOLICITY_GLOBAL_PROOF    = NOT_DEMONSTRATED

RESTART_QUALIFICATION         = PARTIAL
MASS_CONSERVATION             = PASS
MOMENTUM_BALANCE              = PASS

SS1_PHYSICAL_DEMONSTRATION    = PASS
SS2_PHYSICAL_DEMONSTRATION    = FAIL
SS3_PHYSICAL_DEMONSTRATION    = FAIL

SPATIAL_CONVERGENCE           = NOT_RUN
TEMPORAL_CONVERGENCE          = NOT_RUN

JUNCTION_PERFORMANCE          = PARTIAL
N401_PERFORMANCE              = NOT_RUN
MEASURED_SPEEDUP              = NOT_MEASURED

LEGACY_REGRESSION_GATE        = PASS
NEW_VARIANT_QUALIFICATION     = INCOMPLETE

SS1_READINESS                 = NOT_READY
SS2_READINESS                 = NOT_READY
SS3_READINESS                 = NOT_READY

CAMPAIGN_41_CASES             = BLOCKED
CATENARY_V1_RC                = NO_GO

PUSH                          = NOT_PERFORMED
MERGE                         = NOT_PERFORMED
```

Notas: `SS1_READINESS = NOT_READY` porque só T3C02 está demonstrado entre os SS1; `SS2/SS3_PHYSICAL_DEMONSTRATION =
FAIL` significa "não demonstrado" (não executado desde t = 0 ou parada numérica), não refutação física;
`RESTART_QUALIFICATION = PARTIAL`: todas as janelas são reinícios de estados da R26 com *replay* declarado e as
continuações de T3C11 reproduzem a parada no mesmo passo, mas não houve teste bit a bit de reinício através de H7R.

## Rastreabilidade

Documentos deste diretório; evidências em `evidence/`; dados brutos em `…/results…/r274/`; integridade em
`MANIFEST_SHA256.txt`.

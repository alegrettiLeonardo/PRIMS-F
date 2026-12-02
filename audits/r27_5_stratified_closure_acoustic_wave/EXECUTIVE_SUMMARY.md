# PRIMS-F R27.5 — Fechamento estratificado e ondas acústicas: sumário executivo

Branch `feature/r27-5-stratified-closure-acoustic-wave` (de `1adae47`), commits locais `f6309fa` (código) e os
commits de documentação listados em `STATUS.md`. Sem push, sem merge.

## Resultado em uma frase

A parada de T3C11 em 102,165 s foi **explicada e eliminada** (quadratura descontínua da curva acústica, não o atrito);
com a curva correta, apareceu o bloqueio real: em eventos de refluxo violento a junção exige ondas de compressão no
oleoduto que **não existem no domínio hiperbólico do fechamento estratificado** — uma decisão de modelagem, não um
defeito numérico. A rodada terminou numa parada de emergência por espaço em C: (pagefile), com reinício do Windows
pendente.

## Respostas (33)

1. **Causa raiz de T3C11 em 102,165 s** — `PROVEN`: a curva de onda 1 do oleoduto (`PIECEWISE`) era uma única
   linearização em `r(U₀)` que só detectava cruzamentos de comutador em número ímpar; no estado de T3C11 `u_g` passa
   por zero, `Re_g − 2000` muda de sinal duas vezes no caminho reto e o mapa `p₁ → U` salta 2,4e-3 em Δp = 2,5e-7
   (erro 1,6e-2 e sinal de `u_g` trocado em relação à curva integral). `T3C11_102165_ROOT_CAUSE.md`.
2. **O comutador de Reynolds é contínuo?** C⁰, com saltos de derivada em Re = 2000/2300 (parede) e 2000/2200
   (interface). `REYNOLDS_SWITCH_AUDIT.md`.
3. **A derivada descontínua explica a falha?** Não (`REFUTED` como causa): a curva integral não atravessa nenhum
   comutador nesse estado; o C⁰ só é condição necessária do artefato da linearização.
4. **Múltiplas raízes?** Não observadas: raiz única em todas as varreduras locais (4001 pontos em `u_g`). Sem prova de
   unicidade global; Barnea & Taitel (1992) não consultado. `ROOT_MULTIPLICITY_AUDIT = PARTIAL`.
5. **Dobras/singularidades?** Nenhuma dobra observada; a singularidade relevante é outra: **perda de hiperbolicidade**
   (espectro complexo) ao longo de ondas de compressão fortes com gás escoando para montante (T3C11 em p ≈ 2,48 contra
   2,89 exigido; T3C05 em p ≈ 1,99, +4 %).
6. **Curva acústica contínua em quádrupla?** Contínua em dupla com `INTEGRAL` (161 pontos, razão máx/média de |ΔU| =
   1,000; RK4 de quarta ordem verificada até M = 64 contra 4000 passos). Quádrupla: `NOT_RUN`.
7. **H4 tem solução admissível?** Em 102,165 s: sim, na curva integral (passos aceitos até 102,404 s). Em 102,404 s:
   `g₀ < 0` em todo z (ramo H7) e o problema interno exige uma onda fora do domínio hiperbólico → `NOT_FOUND` (não é
   prova de inexistência do problema de Riemann do sistema completo; é inexistência dentro do fechamento estratificado).
8. **Variante C¹ implementada?** Não — sem necessidade demonstrada (a causa não era o C⁰; a obstrução seguinte é em
   regime turbulento). Formulação registrada. `FRICTION_C1 = NOT_RUN`.
9. **Churchill implementada e fundamentada?** Não implementada; forma usual registrada **sem conferência no artigo
   original** (`NOT_VERIFIED`).
10. **Correlação original preservada com tratamento numérico?** Sim: `INTEGRAL` mantém Fanning + Chen e a transição
    linear; só muda a quadratura da curva de ondas.
11. **Alternativa selecionada** — `INTEGRAL` (opt-in): é a solução mínima do mecanismo causal, não altera a física e
    não depende de largura de transição. Não promovida a padrão (falha em T3C05/T3C11 pelo limite de hiperbolicidade e
    custa 2,27×).
12. **Dissipação e gradiente de pressão preservados?** Sim: nenhuma equação de governo, termo de inércia, atrito ou
    tolerância mudou; as opções afetam apenas a solução do problema de Riemann na junção (quadratura, Jacobiano por
    diferenças e escala do resíduo H7R).
13. **Jacobianos H4/H4R/H7R qualificados?** `PARTIAL`: estênceis de recurso unilaterais para H4R/H7R (corrigem o status
    73); comparação analítico × dupla × quádrupla `NOT_RUN`.
14. **Newton H7R com BDF2 corrigido?** `PARTIAL`: a escala `MIXTURE` (linha de gás escalada por max(|F_g|, |F_1|),
    coerente com o critério da face H4) elimina a estagnação; T3C05 BDF2 ainda para (9624, 44,703 s), por outra causa
    não investigada.
15. **Nova taxa de falhas do Newton** — 4/86 tentativas (4,7 %) contra 167/320 (52 %) na R27.4.
16. **λ₂ = 0 qualificado?** `PARTIAL` (só evidência indireta: faixa visitada sem falhas; testes dirigidos `NOT_RUN`).
17. **MUSCL positivo nas duas fases?** Líquido `PASS` (forma pela média, R27.3); gás `PARTIAL` (limitador de face,
    sem violação observada; forma pela média não implementada).
18. **Janelas BE e BDF2** — BE: R27.4/`PIECEWISE` 11/11 (controle HP reproduz T3C05); BE com `INTEGRAL`: 6 tentativas —
    2 concluídas (T4C06 `IM`, T3C11 `GFI`), 2 paradas pelo limite de hiperbolicidade (T3C05 `IM` e `GFI`) e 2
    interrompidas pela parada de emergência (T4C01 `IM`, T4C06 `GFI`).
    BDF2 (`MIXTURE`): 3/4. MUSCL: 4/4 (R27.4; não refeito). `CRITICAL_WINDOWS_BE_BDF2.csv`.
19. **Custo individual** (janela T3C05, por solução): H4 37,9 ms; H4R 116 ms; H7R 27,8 ms; selo com célula líquida
    2,6 ms; recusas 772 ms. H4 = 67 % do tempo da junção, que é 90 % do total.
20. **Aceleração medida** — `NOT_MEASURED` para a junção legada. A curva `INTEGRAL` passou de ~17× para 2,27× o custo
    de `PIECEWISE` (Illinois + rastreio do meio-passo + M = 2).
21. **N401 perfilado?** Não (`NOT_RUN`).
22. **T3C02 preservado?** Sim: prefixo de 638 s idêntico bit a bit à R27.4 em todos os arquivos de dados (corrida
    interrompida pela parada de emergência); 60 s completos idênticos.
23. **T3C11 desde t = 0?** Não: `PIECEWISE` para em 102,165 s; `INTEGRAL` atravessa e trava em 102,404 s.
24. **T3C12 e demais estabeleceram ciclos?** Não executados desde t = 0 (`NOT_RUN`).
25. **SS2 reproduzido?** Não.
26. **SS3 reproduzido?** Não.
27. **Estratégia C continua desnecessária?** **Não está mais demonstrado.** A obstrução de 102,404 s é exatamente o
    cenário em que o oleoduto junto à junção deixa o regime estratificado; a estratégia C (ou outra representação física
    da transição estratificado → intermitente) passa a ser candidata fundamentada. `STRATEGY_C_NECESSITY = NOT_PROVEN`
    (o limite de hiperbolicidade é necessário mas não suficiente para provar que ela resolve).
28. **Convergência espacial?** `NOT_RUN`.
29. **Convergência temporal?** `NOT_RUN`.
30. **pytest reconciliado?** Sim: 150/150 coletados e aprovados; 22/22 coletados (`PYTHON_COLLECTION_GATE = PASS`).
31. **Domínio qualificado** — uma bancada (BBN 2010, ar–água), fechamento estratificado no oleoduto, H4/H7/selo/H4R/H7R;
    SS1 (T3C02) com `PIECEWISE`; janelas críticas listadas. Exclui eventos de refluxo violento que exigem ondas fora do
    domínio hiperbólico. `DOMAIN_OF_APPLICATION.md`.
32. **Bloqueios** — (a) reinício do Windows (C: 4,71 GiB < piso de 5 GiB; pagefile 32,8 GB); (b) decisão de modelagem
    do regime do oleoduto na junção (limite de hiperbolicidade do estratificado); (c) confirmação por corrida da
    correção de regressão (`QR_i_GFH_T3C05`); (d) T3C05 BDF2 9624; (e) dados originais CALtec CR 6820 ainda não
    localizados; (f) referências Churchill (1977) e Barnea & Taitel (1992) não conferidas.
33. **Aptos à campanha dos 41 casos?** Não. `CAMPAIGN_41_CASES = BLOCKED`.

## Matriz

| ID | HIPÓTESE | CAUSA RAIZ | SOLUÇÃO | TESTE | EVIDÊNCIA | STATUS | COMMIT |
|---|---|---|---|---|---|---|---|
| R1 | C⁰ do atrito causa a parada de 102,165 s | refutada | — | curva integral não cruza comutadores | `T3C11_102165_ROOT_CAUSE.md` §2 | REFUTED | — |
| R2 | quadratura da curva acústica descontínua | linearização única + cruzamentos ímpares | `INTEGRAL` (RK4 M = 2 + Illinois) | 161 pontos contínuos; replay atravessa 102,165 s | idem; `ACOUSTIC_WAVE_QUAD_AUDIT.md` | PASS / PROVEN | f6309fa |
| R3 | raízes múltiplas no fechamento | não observadas | — | varreduras 4001 pontos | `STRATIFIED_CLOSURE_DERIVATION.md` §2 | PARTIAL | — |
| R4 | junção exige onda fora do domínio hiperbólico | perda de hiperbolicidade sob compressão com gás a montante | decisão de modelagem (usuário) | varredura de autovalores ao longo da curva (2 casos) | `STRATIFIED_CLOSURE_DERIVATION.md` §3 | SUPPORTED / BLOCKED | — |
| R5 | `z_c` sem solução esconde decisão G0 | busca em z sem raiz quando `g₀ < 0` | decisão G0 após `z_c` sem solução (só com `INTEGRAL`) | contador `junction_g0_decisions…` | `run_status` das corridas `INTEGRAL` | PASS | f6309fa |
| R6 | amostra de diferenças sem solução H4R (status 73) | estêncil central atravessando borda de existência | `face_fd_col` com recurso unilateral (opt-in) | replay 102,169 s | `LEGACY_NONSMOOTH_SOLVER.md` | PASS | f6309fa |
| R7 | Newton H7R estaciona em BDF2 | escala do resíduo de gás inatingível (1e-7 vs erro do fluxo de mistura) | `junction_h7r_scale='MIXTURE'` | janelas BDF2 | `H7R_BDF2_NEWTON_QUALIFICATION.md` | PARTIAL (167→4 falhas; 3/4) | f6309fa |
| R8 | custo concentrado em H4 | busca em z com subproblemas 2×2 | cronômetros por configuração (diagnóstico) | janela T3C05 | `JUNCTION_PROFILING.md` | PASS (medido) | f6309fa |
| R9 | caminho padrão alterado pelo recurso unilateral | recurso ativo sem opção | `face_fd_fallback` só com opções R27.5 | `qchk` (8 comparações); confirmação pendente | `REGRESSION_REPORT.md` | PARTIAL | f6309fa |
| R10 | C¹ / Churchill necessários | não causais | não implementados | — | `FRICTION_VARIANTS.md` | NOT_RUN | — |
| R11 | capacidade operacional | pagefile cresce com a memória comprometida | parada de emergência; reinício pendente | monitor de C: | `OPERATIONAL_RESOURCE_REPORT.md` §1a | FAIL | — |

## Veredito

```text
BACKUP_INTEGRITY              = PASS
SAFE_INTERRUPTION             = PASS
STORAGE_CAPACITY              = FAIL
LONG_CAMPAIGN_READINESS       = BLOCKED

R26_BASELINE                  = FROZEN
R274_BASELINE                 = FROZEN
SS1_T3C02_BENCHMARK           = PRESERVED

PYTHON_COLLECTION_GATE        = PASS

T3C11_ROOT_CAUSE              = PROVEN
REYNOLDS_SWITCH_AUDIT         = PASS
STRATIFIED_RECOVERY           = QUALIFIED
ROOT_MULTIPLICITY_AUDIT       = PARTIAL
ACOUSTIC_WAVE_CONTINUITY      = PASS
H4_ADMISSIBLE_ROOT            = NOT_FOUND

FRICTION_LEGACY               = PRESERVED
FRICTION_C1                   = NOT_RUN
FRICTION_CHURCHILL1977        = NOT_RUN
LEGACY_NONSMOOTH_SOLVER       = PARTIAL
SELECTED_STRATIFIED_CLOSURE   = NOT_SELECTED

H4_JACOBIAN_QUAD              = PARTIAL
H4R_JACOBIAN_QUAD             = PARTIAL
H7R_JACOBIAN_QUAD             = PARTIAL
GLOBAL_JACOBIAN_QUAD          = PARTIAL

H7R_BDF2_NEWTON               = PARTIAL
H7R_NEWTON_FAILURE_RATE       = 4/86 (4.7 %; R27.4: 167/320)
JUNCTION_LAMBDA2_ZERO         = PARTIAL
JUNCTION_LAMBDA2_NEGATIVE     = PARTIAL

MUSCL_LIQUID_POSITIVITY       = PASS
MUSCL_GAS_POSITIVITY          = PARTIAL
BE_POSITIVITY                 = PASS
BDF2_POSITIVITY               = PARTIAL

CRITICAL_WINDOWS_BE           = 11/11 (PIECEWISE); 2/6 (INTEGRAL, 2 interrompidas)
CRITICAL_WINDOWS_BDF2         = 3/4
CRITICAL_WINDOWS_MUSCL        = 4/4 (R27.4, não refeito)

MASS_CONSERVATION             = PASS
MOMENTUM_BALANCE              = PARTIAL
RESTART_QUALIFICATION         = PASS

H4_PERFORMANCE                = MEASURED
H4R_PERFORMANCE               = MEASURED
H7R_PERFORMANCE               = MEASURED
N401_PERFORMANCE              = NOT_RUN
MEASURED_SPEEDUP              = NOT_MEASURED

T3C11_102165_FAILURE          = RESOLVED
T3C11_FULL_TRANSIENT          = FAIL
T3C12_FULL_TRANSIENT          = NOT_RUN

STRATEGY_C_NECESSITY          = NOT_PROVEN
SINGLE_FRONT_SUFFICIENCY      = NOT_PROVEN

SS1_PHYSICAL_DEMONSTRATION    = PASS
SS2_PHYSICAL_DEMONSTRATION    = FAIL
SS3_PHYSICAL_DEMONSTRATION    = FAIL

SPATIAL_CONVERGENCE           = NOT_RUN
TEMPORAL_CONVERGENCE          = NOT_RUN

LEGACY_REGRESSION_GATE        = FAIL
NEW_VARIANT_QUALIFICATION     = INCOMPLETE
QUALIFIED_DOMAIN              = PARTIAL

SS1_READINESS                 = NOT_READY
SS2_READINESS                 = NOT_READY
SS3_READINESS                 = NOT_READY

CAMPAIGN_41_CASES             = BLOCKED
CATENARY_V1_RC                = NO_GO

PUSH                          = NOT_PERFORMED
MERGE                         = NOT_PERFORMED
```

Notas: `LEGACY_REGRESSION_GATE = FAIL` até a corrida de confirmação da correção (trajetórias aceitas idênticas em 8/8;
uma proposta recusada diferia). `MASS_CONSERVATION = PASS`: balanço de líquido ≤ 1,1e-10 kg em todas as janelas
concluídas. `MOMENTUM_BALANCE = PARTIAL`: livro-razão gravado, sem nova verificação nesta rodada. `BDF2_POSITIVITY =
PARTIAL`: T3C05 BDF2 com massa de gás mínima 2,5e-5 kg/m³ antes da parada. `SS1_READINESS = NOT_READY`: a referência
SS1 só existe com `PIECEWISE`, cuja imprecisão em ondas fortes foi demonstrada nesta rodada.

## Gráficos (`plots/`)

`friction_factor_vs_Re.png` (atrito legado e derivada logarítmica; Churchill na forma usual, não conferida),
`acoustic_curve_quadrature_convergence.png`, `eigenvalues_along_pipe_compression_wave_T3C11.png`,
`junction_cost_by_configuration.png`, `h7r_bdf2_newton_failures.png`. Não gerados (sem corridas novas após a parada de
emergência): continuação de raízes, condicionamento, iterações/passos/vazio/pressão/inventários por caso, malhas.

## Próximos passos (ordem)

1. Reiniciar o Windows (pagefile volta ao tamanho inicial); confirmar C: ≥ 5 GiB + folga.
2. Rodar `QR_i_GFH_T3C05` com o binário `build_i` e repetir `qchk` (fecha `LEGACY_REGRESSION_GATE`).
3. Decidir o tratamento do regime do oleoduto junto à junção (estratificado → intermitente; estratégia C com critério
   físico de transição) ou restringir o domínio dos casos.
4. Só então: janelas `INTEGRAL`/`I2M`/`IMM` restantes, SS2/SS3 desde t = 0, convergência.

# R27.8 — STATUS (memória persistente da rodada)

Branch `feature/r27-8-upstream-regime-five-regime-stability` a partir de `1109b26` (R27.7, Draft PR #9). Binários:
`prims_f_r278_a` (sha256 `a3520cd1…`, fontes de `66b2a68`), `prims_f_r277_c` (controle R27.7, `1b2d23d8…`),
`prims_f_r278_txtw`/`_txtr`/`_quad` (auditoria do Jacobiano). Resultados fora do repositório:
`~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r278/`.

| Gate | Estado | Evidência |
|---|---|---|
| G0 — branch, CI R27.7 no STATUS, baselines, classificador, universo 41/54, recursos | **PASS** (commit `6f09ec0`; 772 GB livres no volume WSL) | [BASELINE_MANIFEST](BASELINE_MANIFEST.md), [EXPERIMENTAL_UNIVERSE_41_54.csv](EXPERIMENTAL_UNIVERSE_41_54.csv) |
| G1 — realimentação BURR_TD, regra pelas vazões, traço adjacente/característico, ablação | **EM ANDAMENTO**: causa PROVEN; ablação J0–J5 completa; J3 nunca agiu em T3C02/T3C11 (bit a bit = ausência de ação); novas tentativas J4/J5 = recurso de convergência; `RESTRATIFICATION = PARTIAL`; candidata final **K_E = J3 + INTEGRAL + FROZEN** (commit `7c6ee60`, binário `prims_f_r278_e`); K8_T3C02 (K) em execução | [BURR_TD_FEEDBACK_ROOT_CAUSE](BURR_TD_FEEDBACK_ROOT_CAUSE.md), [RESTRATIFICATION_QUALIFICATION](RESTRATIFICATION_QUALIFICATION.md) §4 |
| G2 — falhas críticas, pressão, face selada, Jacobiano quad | **EM ANDAMENTO**: 9623@572 s ROOT_CAUSE_RESOLVED em K_E (reprodutores FZ/FS de 600 s; regressão e corridas completas na q17), OPEN em K; Jacobiano quad: classe C da quádrupla = resolução 1e-12 da inversão α→γ (NEWTON: 141/141 A a 1,3e-16; contorno 6/6 A), varredura de h em curso; face selada PARTIAL | [CRITICAL_FAILURES](CRITICAL_FAILURES_9621_9623_9624.md) §3.4, [GLOBAL_QUAD_JACOBIAN](GLOBAL_QUAD_JACOBIAN.md) |
| G3 — estabilidade global, OSC/T3C17 | **PASS (linear) / causa da divergência delimitada**: J_FULL validado por transiente P8 (σ_fit = σ_BE previsto a 0,3–0,6 %, T a 0,01 %, linear em ε) para T3C17 e T4C20; σ_∞ T3C17 = 0,0153 ± 0,0012, T4C20 ≈ 0 (STABLE não qualificado quanto à malha); bloqueio de OSC = frente H7 admissível (frente E); contorno superior REFUTADO (frente D); distinção OSC–SS3 linear (dois ramos modais), parte não linear na q17 | [OSC_T3C17_ROOT_CAUSE](OSC_T3C17_ROOT_CAUSE.md), [GLOBAL_STABILITY_DERIVATION](GLOBAL_STABILITY_DERIVATION.md) §5, [OSC_SS3_PHYSICAL_DISTINCTION](OSC_SS3_PHYSICAL_DISTINCTION.md) |
| G4 — convergência T4C07 | **PASS (malha) / PARTIAL (tempo)**: K_R SS1 em N51/N101/N201/DT2, GCI de r 0,38 %, fronteira RESOLVED; DT4 FAIL 9623 numérico (§3.10) | [SS2_T4C07_CONVERGENCE](SS2_T4C07_CONVERGENCE.md) §4 |
| G5 — cinco regimes | **FAIL**: com K_R, 2/5 representativos certos (T4C20 STABLE, T3C02 SS1) e 1/3 independentes (T4C03 SS2); T3C11 e T3C17 param por MODEL_DOMAIN_LIMIT; T4C07 dá SS1 (resolvido), T4C18 dá SS2, T3C12 fica INDETERMINATE | [FIVE_REGIME_VALIDATION_MATRIX.csv](FIVE_REGIME_VALIDATION_MATRIX.csv), [QUALIFIED_DOMAIN](QUALIFIED_DOMAIN.md) |
| G6 — regressões e publicação | **PASS**: LEGACY 8/8 (`r278_k`), make test 49/49, check_all, restart K_R bit a bit; push e Draft PR #10 (base PR #9, sem merge); CI PASS (Fortran 2018 operator verification, push 47621549972 e PR 47621595662); bundle com restauração testada | [REGRESSION_REPORT](REGRESSION_REPORT.md), [GITHUB_PUBLICATION_REPORT](GITHUB_PUBLICATION_REPORT.md) |

## Filas (uma execução pesada por vez; um script em execução nunca é editado)

`q8c` (C8_T4C07_N101, variante R27.7) → `q8` (D8_T3C02_J1_DIAG, J3_T3C02, J5_T3C02) → `q9` (J4_T3C02, J5/J3/J4/J2 em
T3C11) → `q10` (P8: transientes de pequena perturbação de T3C17 e T4C20, ε = 1e-3 e 1e-4, 300 s) → `q11` (regra J3 desde
t = 0: T3C17 600 s N51/N101/dt/2, T4C07 900 s N51/N101/dt/2/dt/4/N201, T4C20 600 s) → `q12` (independentes, escolhidos
antes de simular: T3C12 = SS3, T4C18 = OSC, T4C03 = SS2; regimes experimentais de EXPERIMENTAL_UNIVERSE_41_54.csv) → `q13` (regressão bit a bit `qreg276.sh`, 8 pares) → `q14` (janelas
críticas R27.7 com K: T3C05 BE/BDF2, T3C11 102,2 → 330 s). `q9b` (K8_T3C11 600 s, K8_T3C02 900 s) roda antes de q10. Depois de q14: `q15` (K32 = K + M = 32 sub-passos da curva INTEGRAL, binário `prims_f_r278_b` do commit `e207276`, T3C11 600 s e T3C02 900 s; bit a bit de r278_b em 2 pares) → `q16` (profiling N51/N101/N201/N401 de K, T3C02, 20 s físicos, /usr/bin/time). Leves: `lin8.sh` (Newton +
linearização), `r278_quad_audit.sh`/`qa8.sh` (Jacobiano).

## Decisões registradas

- Horizonte e critérios definidos antes das corridas (cabeçalho de cada fila).
- Classificador `49f92667…` intocado; nenhuma corrida da R27.8 altera limiares.
- `restart_closure_change='REPLAY'` na auditoria quádrupla: o registro do fechamento difere apenas na representação
  decimal (real128 lê 0,471 do deck como 4,7100000000000000E-01; o arquivo tem 4,7099999999999997E-01). Em BE, REPLAY só
  descarta a partida a quente; o Jacobiano auditado é o do estado lido.
- 2026-12-03: K8_T3C11 para com 9623 em 572,15 s. Reprodutor por restart (segundos) + build diagnóstico fora do
  repositório localizam a causa: o resíduo do selo H7 é descontínuo em p_L1 sobre a raiz (curva INTEGRAL; salto O(1/M)).
  Correção parcial opt-in (M sub-passos, `e207276`) em verificação na q15. A configuração congelada da P5 continua K
  (M = 2): as filas q11/q12 já estavam definidas e não foram alteradas.
- Pré-registro da sensibilidade do classificador e das métricas de r = L_s/s_t: commit `c93c748`, antes de q11/q12.
- 2026-12-03 (complemento técnico): q11–q16 canceladas antes de iniciar e substituídas pela q17 (`q17.sh`): regressão
  bit a bit do binário final `prims_f_r278_e` (8 pares), depois os cinco representativos com K_E (T3C11 600 s, T3C02
  900 s, T3C17 600 s, T4C07 900 s, T4C20 600 s), os independentes (T3C12, T4C18, T4C03), malha/passo (T3C17, T4C07) e as
  janelas críticas R27.7. Os horizontes são os fixados antes. Resultados de K (q9b) e de K_E não são combinados. M = 32
  (K32) não foi executado: é mitigação, não correção.
- 2026-12-03: FROZEN sem teste de direção falhava com −11 em M = 4 (contato tangencial com Re_g = 2300, desvio de
  arredondamento entre peças ~1e-10). O teste de direção (transversal / tangencial / Filippov) foi acrescentado antes
  de qualquer corrida longa com FROZEN. FS2/FS4 completam 600 s, com 0 deslizamentos.
- 2026-12-03 15:57: q9b concluída (configuração K, `prims_f_r278_a`). K8_T3C11: 9623 em 572,15 s (já registrado). K8_T3C02: COMPLETED 900 s, classificador congelado → **SS1**, T = 79,49 s, A = 0,208 bar, 8 ciclos, ciclo limite convergido (controle QR_c/J3: 79,475 s). Crise de convergência em t = 717,21 s: 81 propostas rejeitadas (3623/3624 na face), cerca de 20 min de parede, recuperação espontânea sem acionar o guarda. Resultado de K, que não é combinado com K_E.
- 2026-12-03 15:45: pré-registro da validação P8 (OSC_T3C17_ROOT_CAUSE §3.2.1): critério sobre σ_BE(Δt), não sobre Re λ, escrito antes de q10 iniciar.
- 2026-12-03: convergência de malha do par dominante (GLOBAL_STABILITY_DERIVATION §5): T3C17 σ_∞ = 0,0153 ± 0,0012 1/s; T4C20 σ_∞ ≈ 0 (|σ_∞| ≤ 3e-5, GCI 1,3e-3). O STABLE de T4C20 não está qualificado quanto à malha. Contorno superior (frente D): REFUTADO como causa (§3.2.2).
- 2026-12-03 16:10: teste de restart bit a bit de K_E fora dos eventos FROZEN (RS_KE_C/R, 605 → 620 s): saídas e checkpoint.dat idênticos. restart.dat difere só em `next_checkpoint_s` (agendamento pré-existente da R20, não corrigido para preservar a regressão; MUSCL_BE_BDF2_RESTART_QUALIFICATION §1.3). Para exercer os eventos, q17 e q18 foram canceladas antes de iniciar e recriadas: KE_T3C11 grava restart a cada 5 s (somente E/S) e a q18 executa `rst8.sh KE_T3C11 580`. A q18 também contém o perfilamento N51 → N401 (K_E, mais K como antes/depois em N51/N101) e as formas modais (L8T_*.mode.csv).
- 2026-12-03 19:29: q10 concluída. P8: T3C17 σ = +0,00959 (σ_BE previsto +0,00954), T4C20 σ = −0,00612 (previsto −0,00614), mesmo σ para ε = 1e-3 e 1e-4. A q17 (K_E) começou às 19:29 com a regressão bit a bit de `prims_f_r278_e`.
- 2026-12-03 20:18: regressão bit a bit de `prims_f_r278_e` 8/8 IDENTICAL (LEGACY_REGRESSION_GATE = PASS). check_all (-fcheck=all, FPE traps) do reprodutor FROZEN de T3C11 572–600 s: COMPLETED, sem erro.
- 2026-12-03 20:38: **KE_T3C11 (K_E, desde t = 0) para com 6000 em 47,136 s** (NEWTON_GLOBALIZATION_FAILURE; toda tentativa falha na face da junção com 1623 → 3623). K (K8_T3C11) passou por esse instante e chegou a 572 s. Reprodutor determinístico a partir de restart_step738 (45,01 s): K_E M = 2 falha no mesmo instante; K, K_E M = 4 e K_E M = 8 completam até 60 s. Resultado negativo de K_E, registrado e não combinado com K. Diagnóstico em andamento: build fdiag com hook de falha FACE na montagem (seção 11 de `r278_fdiag_patch.py`). A q17 segue (KE_T3C02).
- 2026-12-03 21:40: KE_T3C02 (K_E, `r278_e`, desde t = 0) para com 6000 em 398,96 s (3623 FACE na face 53, mesmo padrão). q17 e q18 foram interrompidas: todas as corridas restantes seriam repetidas com o binário final ("correção causal antes de simulações longas redundantes"). As corridas de `r278_e` já concluídas ficam como evidência de `r278_e`, sem combinação com o binário final.
- 2026-12-03 22:00: causa da parada de 47,136 s identificada: o passo inteiro de M = 2 não é avaliável com a peça congelada, porque a extensão da fricção sai da faixa de Reynolds além de uma comutação já cruzada (CRITICAL_FAILURES §3.5). Correção em `prims_f_r278_g` (`68a030c8…`): contração diádica só para colchetar o evento; sem cruzamento, devolve a falha original. RKG_E_738: 60 s COMPLETED. FE2G: dados **bit a bit idênticos** a FE2 (`r278_e`). A primeira versão (`r278_f`) foi rejeitada por alterar FE2. Reprodutor da parada de KE_T3C02 com `r278_g` e `r278_e` em andamento.
- 2026-12-03 22:25: RKE_T3C02 (`r278_e`, restart do último estado aceito de KE_T3C02) reproduz 6000 em 398,96 s; RKG_T3C02 (`r278_g`) completa até 460 s (4 050 contrações, todas com evento colchetado). Binário final da rodada = `prims_f_r278_g`. q19 liberada: regressão bit a bit de `r278_g`, depois os cinco representativos, independentes, malha/passo e janelas críticas (KG_*), perfilamento, restart de K_E e formas modais. Os horizontes são os de q17/q18.
- 2026-12-03 22:52: regressão bit a bit de `prims_f_r278_g` 8/8 IDENTICAL; make test 49/49; check_all do reprodutor com contração: COMPLETED, sem erro. **LEGACY_REGRESSION_GATE = PASS (binário final)**. A q19 segue com KG_T3C11 (K_E desde t = 0).
- 2026-12-03 22:40: P4.4. L_s do classificador congelado (janela de bloqueio da base) ≠ L_s de BBN p. 656 (janela de α_topo = 0); o valor do classificador é um limite inferior. T4C07 R27.7 N51: r = 1,038 contra r^BBN = 1,58. Diagnóstico secundário pré-registrado; o classificador fica inalterado (SS1_SS2_BOUNDARY_UNCERTAINTY). A configuração R27.7 de T4C07 muda de regime entre N51 (SS1) e N101 (INDETERMINATE): convergência espacial R27.7 = FAIL, causada pelo estado absorvente BURR_TD (SS2_T4C07_CONVERGENCE §1).
- 2026-12-04 00:10: **KG_T3C11 (`r278_g`, K_E desde t = 0) para com 6000 em 97,10 s** (3623 FACE, face 53). q19 interrompida (KG_T3C02 cortado), para não fazer corridas longas redundantes. Diagnóstico (fdiag seção 12, `fdiag_kg11b`):
  - não há evento constitutivo: todas as peças são turbulentas, com Re ≈ 5e4;
  - a junção resolve uma rarefação de cerca de 6 % do lado do tubo (p₀ = 2,3135 → raiz p₁ ≈ 2,177);
  - com M = 2 sub-passos RK4 iguais, um estágio sai do domínio do fechamento (código 13), embora a própria curva fique dentro, e o erro da curva M = 2 é de cerca de 1e-3 contra M = 4096;
  - LEGACY passa porque troca a peça no ponto do estágio; FROZEN M = 4 e o `r278_f` também falham.

  Correção em implementação: opt-in `junction_t1_curve_step='ADAPTIVE'` (RK4 com step-doubling dentro de cada sub-passo, estágio não avaliável = passo rejeitado) e `junction_t1_curve_rtol`. O padrão FIXED fica bit a bit `r278_g` (FE2H = FE2G IDENTICAL).
- 2026-12-04 00:15: **pré-registro da escolha de rtol**, antes de qualquer corrida com o estimador final. Candidatos: 1e-8 e 1e-10. Critérios no estado da parada de 97,10 s (varredura fdiag de 401 pontos, modo 3):
  - (a) desvio relativo máximo do ponto final da curva ADAPTIVE em relação à referência FROZEN M = 4096 ≤ 1e-6;
  - (b) razão salto/variação típica entre pontos vizinhos ≤ 10 (LEGACY M = 2: 1,3e4; FROZEN: 1).

  Escolhe-se o maior rtol que satisfaz (a) e (b). Se nenhum satisfizer, 1e-10, com o resultado registrado como falha do critério. Se a corrida passa ou não de 97,10 s **não** entra na escolha. Custo de parede e passos por curva (janela 95,40–96,5 s) são relatados, sem entrar na escolha.
- 2026-12-04 05:10: **ADAPTIVE rtol = 1e-8 (`r278_i`, a740dc4) REPROVADO nos reprodutores.** RKI_E_738: 9624 em 47,70 s (3623 FACE). RKI_T3C02: 9623 em 399,77 s (3623 FACE). Com FIXED (`r278_g`) os dois completavam. RKI_A_1566 ficou preso mais de 1,5 h num único passo depois de 96,90 s e foi morto pelo timeout de 5400 s, sem `run_status`.
  - Mecanismo (inferência): o Newton interno da junção (`t1s_solve2`) usa Jacobiano por diferenças finitas, com passo 1e-7·|q|, e aceita só resíduo < 1e-11 (`junction_seal_face_tol`). O ADAPTIVE escolhe a sequência de passos em cada chamada; o mapa p₁ → u₁ fica com saltos da ordem de rtol·|u| ≈ 1e-8, acima da tolerância, e o Newton perde o passo amortecido (1623).
  - Os critérios pré-registrados (a) e (b) não detectam esse ruído, porque medem o salto entre os 401 pontos da varredura, não na escala 1e-7 da diferença finita. Isso fica registrado como lacuna do pré-registro.
  - Teste discriminante: RKJ_E_738_R12 (ADAPTIVE com rtol = 1e-12, ruído abaixo de 1e-11) passa de 47,70 s.
  - Correção em teste: opt-in `junction_t1_curve_step='REFINE'` (`r278_j`, d42b00e1). É FIXED com M dobrado (até 32×) somente quando um sub-passo não é avaliável sem evento colchetado (a mesma condição em que FIXED devolve falha). M fica fixo pelo resto do passo de tempo, e a face é resolvida de novo desde o início com o novo M. Assim, toda face aceita usa um único mapa suave. A regra é a mesma para todos os casos e não depende do regime nem do resultado.
  - Fila do_rkr: RKR_A_1566, RKR_E_738, RKR_T3C02 e FE2J (FIXED de `r278_j` contra FE2G, bit a bit).
- 2026-12-04 07:20: **REFINE (`r278_j`, d42b00e1).**
  - RKR_E_738 60 s COMPLETED e RKR_T3C02 460 s COMPLETED, ambos com 0 elevações de M; FE2J (FIXED) bit a bit = FE2G.
  - RKR_A_1566 não passa de 97,10 s.
  - Diagnóstico fdiag a partir de um restart a 97,09 s: o domínio avaliável da curva acústica do lado do tubo é p_L* ≥ 2,1810046 (código 13 PRIMITIVE_CLOSURE abaixo disso, com qualquer M). O menor |r| do H4 em toda a região avaliável é 0,042, logo **não há raiz H4 dentro do domínio do fechamento estratificado**.
  - KG_T3C11 = FAIL 97,10 s, MODEL_DOMAIN_LIMIT, a correção depende de decisão de modelagem (CRITICAL_FAILURES §3.6).
  - **REFINE e ADAPTIVE não adotados; configuração final = K_E com `prims_f_r278_g`.** KG_T3C02 (900 s COMPLETED) é mantido.
  - q19b iniciada às 07:05: continuação pré-registrada da q19 a partir de KG_T3C17_N51, mesmos casos, horizontes e ordem. A parcial interrompida foi movida para `KG_T3C17_N51_q19cut`, sem apagar.
- 2026-12-04 11:30: resultados q19b (K_E, `prims_f_r278_g`), classificador congelado:
  - KG_T4C07_N51 900 s COMPLETED → **SS1** (T 82,54 s, A 0,491 bar, r 1,077, r^BBN(1e-3) 1,586); experimental SS2 → erro.
  - KG_T4C20_N51 600 s COMPLETED → **STABLE** (A 0,0005 bar); experimental STABLE → acerto.
  - KG_T3C02 900 s COMPLETED → **SS1** (T 79,50 s, A 0,208 bar, r 2,302); experimental SS1 → acerto.
  - KG_T3C12_N51 600 s COMPLETED → **INDETERMINATE** (só 2 ciclos na janela; T 118,1 s, A 0,708 bar, r 1,592, r^BBN 2,13); experimental SS3. A assinatura é de ciclo com bloqueio e L_s > s_t, não de SS3. O horizonte pré-registrado (600 s) é mantido.
  - **KG_T4C18_N51 (OSC independente) = FAIL na partida.** O guard encerrou por COST_STAGNATION depois de 7980 s de parede: o tempo simulado avançou 4,7e-6 s em 3600 s, parado em t = 0,073996 s. Face 53 com 3623/3624/3625 FACE e proposta NaN, Δt de 7,7e-3 até 1,9e-7. Não é TIMEOUT nem FAIL do solver; o checkpoint foi preservado. A configuração R26 (M26_T4C18) completava 1200 s.
  - Diagnóstico com matriz de variantes pré-declarada, todas desde t = 0, time_dim 1 s, teto 1500 s (`logs/do_t18.sh`):
    - S1: curva LINEAR;
    - S2: traço BURR_TD/STATE;
    - S3: R27.7 (BURR_TD + LINEAR);
    - S4: traço OFF.
- 2026-12-04 12:15: resultado da matriz T4C18 (1 s desde t = 0, teto de parede 1500 s):
  - S2 (BURR_TD + INTEGRAL): COMPLETED.
  - S3 (R27.7): COMPLETED.
  - S1 (ADJACENT_CELL + LINEAR): passa da parada, mas chega só a 0,816 s no teto.
  - S4 (traço OFF + INTEGRAL): para em 0,0724 s, como K_E.

  Leitura: a parada exige traço estratificado na face 53 (`trace_closure` = 0 em K_E; BURR_TD escolhe o ramo de deriva, código 2, desde o passo 1) **e** a curva INTEGRAL/FROZEN.

  Etapa 2, pré-declarada (`logs/do_t18b.sh`):
  - restart K_E em 0,0724 s;
  - fdiag (varredura H4 + primeira falha) até 0,08 s;
  - S5: INTEGRAL com eventos LEGACY;
  - S6: REFINE (`r278_j`).
- 2026-12-04 12:50: etapa 2 de T4C18:
  - T18_P_0724: restart K_E em 0,0724 s, COMPLETED.
  - S5 (INTEGRAL com eventos **LEGACY**): 1 s COMPLETED.
  - S6 (REFINE, `r278_j`): nenhum passo aceito em 1500 s (o passo 1 de K_E já custa cerca de 337 s de CPU). Inconclusivo por custo.
  - A fdiag de etapa 2 não rodou na primeira tentativa, porque `env278.sh` redefine `T` e o caminho de `rep8r.sh` ficou errado. Está sendo refeita com `logs/do_t18c.sh`.

  Leitura parcial: a parada depende do tratamento **FROZEN** de eventos da curva INTEGRAL com o traço estratificado (LEGACY passa), como na parada de 97,10 s.
- 2026-12-04 13:50: q19b, mais resultados:
  - KG_T4C03_N51 (SS2 independente) 900 s COMPLETED → **SS2**: T 59,11 s (σ 0,05), A 0,567 bar, r 0,583 (bloqueio em todo ciclo, L_s 7,31 m < s_t). Experimental SS2 → acerto pelo classificador congelado. O diagnóstico secundário r^BBN(1e-3) = 1,133 (faixa 1,094–1,160) fica acima de 1, então pela definição de BBN a fronteira SS1/SS2 é ambígua (SS1_SS2_BOUNDARY_UNCERTAINTY).
  - KG_T3C17_N101 **FAIL 6000 em 236,77 s** (3623 FACE na face 103 = junção em N101, proposta NaN). Até a parada: INDETERMINATE (2 ciclos, T 23,8 s, A 0,070 bar). Experimental OSC. A convergência de malha de T3C17 fica sem o nível N101.
  - T4C18: a fdiag mostra que, diferente de 97,10 s, **há raiz** no sistema da face (resíduo mínimo 1,5e-5 junto ao ponto de falha, 10 431 de 14 884 pontos avaliáveis). A curva **LEGACY** avalia os 401 pontos em todos os M. A curva **FROZEN** falha com código 14 (PRIMITIVE_ROOT_SEARCH_FAILURE): em 200/401 pontos com M = 2, 178/401 com M = 4 e M = 8, e 401/401 com M ≥ 16. A falha está sempre no 1º sub-passo, com as peças congeladas todas turbulentas, e o estado inicial tem Re_g = 2460 (gás quase parado, u_g ≈ 0,5 m/s). Um passo de 1e-9 do sub-passo avalia. A fdiag instrumentada (`r278_fdiag_patch.py` §14, varredura de frações 2^-k) está rodando.
- 2026-12-04 14:40: **causa da parada de T4C18 na partida.**
  - Varredura de frações 2^-k do sub-passo que falha (`r278_fdiag_patch.py` §14, `fdiag_t18b/h4scan.csv.frzscan`):
    - s = 1: a FROZEN falha no estágio 2 do RK4 (código 14 = PRIMITIVE_ROOT_SEARCH_FAILURE);
    - s = 1/2: falha no estágio 4;
    - s ≤ 1/4: FROZEN e LEGACY são **bit a bit iguais**;
    - a LEGACY avalia o sub-passo inteiro e termina com Re_g = 2352, ainda turbulento, sem cruzar comutação.
  - Causa (inferência forte): a extensão congelada da lei de parede turbulenta não é definida muito abaixo da sua faixa de Reynolds. A busca de raiz da recuperação primitiva visita esses Re_g pequenos em **iterandos de teste**, embora o estado procurado esteja dentro do ramo.
  - Não é limite de domínio do modelo: a raiz existe e as peças naturais do estado são as congeladas.
  - Correção (opt-in, padrão OFF; K_E e `r278_g` seguem reproduzíveis): `junction_t1_frozen_recovery='NATURAL'` (`prims_f_r278_k`, e9a54648…). Se a recuperação congelada falha com código 14, ela é repetida com as peças naturais e aceita **somente** se as peças naturais do estado recuperado forem as congeladas (mesmas equações, mesmo ramo). Caso contrário, mantém a falha. Contadores em `run_status`.
  - **Testes pré-registrados** (`logs/do_t18k.sh`), antes de qualquer resultado:
    - (1) FE2K com a opção OFF bit a bit = FE2G;
    - (2) T18_S7_NATURAL (T4C18 desde t = 0, 1 s, teto 1500 s): COMPLETED = parada resolvida;
    - (3) KG_T3C17_N101 desde o último estado aceito (236,77 s) até 260 s, com OFF e com NATURAL, para saber se é o mesmo mecanismo;
    - (4) KG_T3C11 desde o restart 1566 até 110 s com NATURAL; a expectativa é parar em 97,10 s, código 13, por limite de domínio;
    - (5) make test;
    - (6) regressão bit a bit `qreg276.sh` de 8 pares com `r278_k`.
  - Regra de adoção, fixada agora: NATURAL vira candidata a configuração final (K_F = K_E + NATURAL) somente se (1), (2), (5) e (6) passarem. Nesse caso, pela frente F, os cinco representativos e os casos independentes são **refeitos com K_F**. As corridas `r278_g` ficam como evidência de K_E, sem combinação.
- 2026-12-04 14:35 (relógio WSL): testes de `r278_k`:
  - (1) FE2K (OFF) bit a bit = FE2G;
  - (2) T18_S7_NATURAL: 1 s COMPLETED em 24 s de parede, contra a parada de K_E; 2991 repetições, 2991 aceitas, 0 recusadas;
  - (3) RKK_17N101: OFF e NATURAL param igual em 236,774 s, com 0 repetições. É **outro mecanismo**, ainda não diagnosticado;
  - (4) RKK_A_1566: continua parando em 97,10 s, com 14 repetições e 14 recusas (as peças naturais diferem: limite de domínio confirmado);
  - (5) make test 49/49 PASS.

  (1), (2) e (5) passaram e (6) vira o portão da q20. **Configuração candidata final = K_F = K_E + `junction_t1_frozen_recovery='NATURAL'`** (`prims_f_r278_k`). q19b e q19c foram interrompidas como redundantes; KG_T4C07_N101 foi cortada em 342,8 s. As corridas KG_* ficam como evidência de K_E, sem combinação com K_F.

  q20 iniciada (`tools/q20.sh`), com os mesmos casos, horizontes e ordem da q19 e prefixo KF_:
  - portão: regressão 8 pares IDENTICAL;
  - depois: representativos, independentes, malha/passo, janelas, perfilamento, restart bit a bit (KF_T3C02 ≥ 580 s, adaptação declarada) e lin8t.
- 2026-12-04 14:55: **KG_T3C17_N101, 236,77 s, diagnóstico** (fdiag a partir do último estado aceito, `fdiag_t17n101`):
  - rarefação de cerca de 2,5 % do lado do tubo (p₀ 2,861 → q_fail 2,791);
  - só a curva FROZEN com **M = 2** falha, com código 13 (um estágio do RK4 sai do domínio do fechamento): em 200 de 401 pontos;
  - FROZEN com M ≥ 4, FROZEN+ADAPTIVE e LEGACY avaliam os 401 pontos;
  - menor |r| na região avaliável com M = 2: 0,0019 (a raiz está, provavelmente, na região que M = 2 não avalia).

  É o caso para o qual o REFINE foi definido (§3.6). **Testes pré-registrados** (`logs/do_t17r.sh`, `r278_k`):
  - (a) RKK_17N101_NR: NATURAL + REFINE desde 236,77 s até 260 s;
  - (b) T18_S8_NR: T4C18 desde t = 0, 1 s, NATURAL + REFINE, teto 1500 s;
  - (c) RKK_E_738_NR: KE_T3C11 restart 738 até 60 s, NATURAL + REFINE.

  Regra: o REFINE entra na configuração final (K_G = K_F + REFINE) somente se (a) passar de 236,78 s e (b) e (c) completarem. Com 0 elevações, o REFINE é bit a bit FIXED.
- 2026-12-04 15:30: resultados de REFINE + NATURAL (`r278_k`):
  - (a) RKK_17N101_NR: 260 s COMPLETED (passa de 236,77 s). REFINE com 555 elevações em 115 passos, M máximo 32×, 176 faces resolvidas de novo; NATURAL com 362 repetições, 0 aceitas, 362 recusadas. Custo: 1604 s de parede para 23 s simulados.
  - (b) T18_S8_NR: 1 s COMPLETED, 0 elevações, 2991/2991 NATURAL aceitas.
  - (c) RKK_E_738_NR: 60 s COMPLETED, 0 elevações.

  Pela regra pré-registrada, **configuração candidata final = K_R = K_F + `junction_t1_curve_step='REFINE'`** (`prims_f_r278_k`). O driver da q20 foi parado antes de qualquer corrida de caso; a regressão de 8 pares de `r278_k`, iniciada pela q20, continua e é o portão da **q21** (`tools/q21.sh`): mesmos casos, horizontes e ordem, prefixo KR_. KG_* (K_E) não se combina com KR_*.
- 2026-12-04 16:05: **portão da q21 = FAIL ambiental, não de código.**
  - Na regressão de `r278_k`, 7/8 pares IDENTICAL. QR_r278k_T3C02_H foi morta com SIGTERM em 716,6 s (sem `run_status`) pelo guard de disco: STOP_PREVENTIVE às 16:01:16, C: livre de 25,2 → 12,3 GB em cerca de 2 min, taxa 134 MB/s, previsão 4,3 GB.
  - Por isso o `qreg` acusou DIFFERS nesse par: arquivos truncados. Nenhuma diferença de cálculo nos 7 pares completos.
  - Causa do consumo de C: (externa a esta rodada): crash dumps do WSL (`%LOCALAPPDATA%\Temp\wsl-crashes`, cerca de 1,2 GB cada, 4,75 GB no total) de `rotordin2-debug` (SIGFPE) de outra sessão/projeto (`ross-campaign-20261203 r5_doe.py`). Nada dela foi apagado nem interrompido aqui; a outra sessão foi avisada.
  - C: em 7,9 GB, abaixo do alerta de 10 GiB. O guard terminou depois do STOP_PREVENTIVE e a q21 parou no portão. **Nenhuma corrida pesada até C: voltar ao nível preferido (20 GiB)**. Quando voltar: reiniciar o guard, refazer o par T3C02_H e relançar a q21.
- 2026-12-04 16:41: C: voltou a 20,1 GB (os crash dumps externos foram removidos fora desta sessão; `r5_doe.py` não roda mais).
  - Guard reiniciado (`guard276.sh`, estado OK, MAXHEAVY 1). O STOP_PREVENTIVE foi arquivado como `STOP_PREVENTIVE.20261204T160116`.
  - **q22** iniciada (`tools/q22.sh`): é a q21 com outro portão. Os 7 pares completos de `qreg_r278k` IDENTICAL + o par T3C02_H refeito (QR_r278k2_T3C02_H), depois a lista K_R (KR_) inalterada.
- 2026-12-04 17:02: **portão da q22 PASS**. Os 7 pares completos de `qreg_r278k` são IDENTICAL, e o par refeito QR_r278k2_T3C02_H também (status 0, 900 s): **8/8 IDENTICAL** com `prims_f_r278_k`. LEGACY_REGRESSION_GATE = PASS para o binário de K_R.
- 2026-12-04 20:01: **KR_T3C11 (K_R, 600 s): FAIL em 97,10286 s**, parada por estagnação de custo. Não é TIMEOUT nem falha do solver: o guard pré-declarado COST_STAGNATION (avanço < 1e-5 s em 3600 s de parede) encerrou a corrida. Ela levou 10 770 s de parede, e o estado aceito e o checkpoint foram preservados.
  - Últimos passos: Δt caiu a 4,3e-7 s. A última iteração rejeitada é NEWTON_GLOBALIZATION_FAILURE, proposta 3623 na face 53 (FACE), λ = 7,6e-6.
  - É o mesmo ponto de KG_T3C11 (97,10 s; CRITICAL_FAILURES §3.6, MODEL_DOMAIN_LIMIT: sem raiz H4 no domínio estratificado). Com K_R, o REFINE e o backtracking fazem a corrida estagnar em vez de falhar imediatamente. A causa é a mesma e não há correção numérica legítima dentro do escopo: segue como **decisão de modelagem do usuário**.
  - Custo registrado: cerca de 1 h de parede perdida até o guard. A q22 seguiu para KR_T3C02.
- 2026-12-04 20:46: **KR_T3C02 (K_R, 900 s): COMPLETED → SS1**, que é o regime experimental (acerto). Corrida de 2 668 s de parede.
  - T = 79,47 s (σ 0,049), A = 0,208 bar, L_s = 28,87 m, 8 ciclos, bloqueio em todo ciclo.
  - r = 2,301 (ciclos 2,298–2,308); r^BBN(1e-3) = 2,360 (faixa com ε de 1e-4 a 1e-2: 2,280–2,460).
  - NATURAL: 167 411 tentativas, 0 aceitas, 167 411 recusadas, ou seja, sem efeito no estado.
  - REFINE: 12 elevações de M, em 8 passos.
  - Classificação: `r278/classifier/KR_q22_A.json`, `LS_BBN_KR_q22_A*.csv`.
- 2026-12-04 23:36: **KR_T3C17_N51 (K_R, 600 s): FAIL em 284,42101 s**, parada pelo guard COST_STAGNATION (10 200 s de parede).
  - Mesma assinatura de KR_T3C11: NEWTON_GLOBALIZATION_FAILURE, proposta 3623 na face 53 (FACE), λ = 7,6e-6, Δt caindo a 1,8e-7 s.
  - É uma parada nova (KG_T3C17_N51 foi cortada em 105,6 s na q19).
  - Diagnóstico causal em curso **antes** de aceitar a falha (`logs/do_t17n51fd.sh`):
    - (a) reprodutor K_R `r278_k` a partir de `restart.dat`, para confirmar a reprodução;
    - (b) binário `prims_f_r278_fdiag` sem a chave NATURAL (K_E + REFINE), com o mapa do resíduo H4, para distinguir MODEL_DOMAIN_LIMIT (como em 97,10 s) de falha numérica.
  - A q22 segue para os próximos casos, sem relação com este diagnóstico.
- 2026-12-05 00:45: **diagnóstico de KR_T3C17_N51 concluído: MODEL_DOMAIN_LIMIT** (CRITICAL_FAILURES §3.9), o mesmo mecanismo de T3C11 em 97,10 s.
  - O reprodutor K_R repete a estagnação perto de 284,41 s.
  - Sem NATURAL, o binário diagnóstico para no mesmo trecho, então o NATURAL não é a causa.
  - O mapa H4 mostra o domínio avaliável terminando exatamente no iterado (p_L* ≥ 2,7870765) e a raiz extrapolada 0,13 % fora do domínio estratificado.
  - Sem correção numérica legítima: é a mesma decisão de modelagem do usuário de §3.6.
  - O OSC representativo entra na matriz como FAIL em 284,42 s.
- 2026-12-05 01:01: **KR_T4C07_N51 (K_R, 900 s): COMPLETED → SS1.** O experimental é SS2, então é **erro de regime**. Corrida de 5 093 s de parede.
  - T = 82,51 s (σ 0,041), A = 0,490 bar, L_s = 13,52 m, 7 ciclos com bloqueio.
  - r = 1,078 (ciclos 1,077–1,079); r^BBN(1e-3) = 1,581 (faixa com ε de 1e-4 a 1e-2: 1,533–1,617).
  - NATURAL: 645 822 tentativas, 0 aceitas. REFINE: 59 elevações de M, em 15 passos, com multiplicador máximo de 32.
  - Praticamente igual a KG_T4C07_N51 (K_E), que deu r = 1,077 e r^BBN = 1,586. Os valores não são combinados.
- 2026-12-05 01:18: **KR_T4C20_N51 (K_R, 600 s): COMPLETED → STABLE**, que é o regime experimental (acerto). Corrida de 993 s de parede.
  - P_b pico a pico no último quarto de 1e-3 bar, sem crescimento, e a base nunca bloqueia.
  - NATURAL: 92 tentativas, 0 aceitas. REFINE: 6 elevações de M.
- **Representativos K_R completos**:

  | caso | resultado | experimental | situação |
  |---|---|---|---|
  | T3C11 | FAIL 97,10 s | SS3 | MODEL_DOMAIN_LIMIT |
  | T3C02 | SS1 | SS1 | acerto |
  | T3C17 | FAIL 284,42 s | OSC | MODEL_DOMAIN_LIMIT |
  | T4C07 | SS1 | SS2 | erro |
  | T4C20 | STABLE | STABLE | acerto |

  Classificação em `r278/classifier/KR_q22_A.json` e `KR_q22_B.json`.
- 2026-12-05 05:02: **independentes K_R completos** (q22R). Classificação em `classifier/KR_q22_C.json` e `LS_BBN_KR_q22_C*.csv`.
  - **KR_T3C12_N51 (SS3 experimental), 600 s: COMPLETED → INDETERMINATE.** Só 2 ciclos na janela (mínimo 5). T = 118,16 s, A = 0,708 bar, bloqueio com L_s = 19,95 m, r = 1,590, r^BBN(1e-3) = 2,131. É **erro**: o ciclo simulado é de golfada longa com bloqueio, não de SS3. NATURAL: 249 187 tentativas, 0 aceitas. REFINE: 512 elevações de M.
  - **KR_T4C18_N51 (OSC experimental), 600 s: COMPLETED → SS2.** T = 29,90 s, A = 0,259 bar, 14 ciclos com bloqueio, r = 0,507, r^BBN(1e-3) = 0,560. O NATURAL resolve a estagnação da partida de KG_T4C18 (1 209 628 tentativas, 1 199 769 aceitas, 9 859 recusadas). Mesmo assim o regime previsto é **erro**: OSC experimental, SS2 simulado. É a mesma saturação em SS2 descrita para T3C17 na R27.7 (OSC_T3C17_ROOT_CAUSE §1).
  - **KR_T4C03_N51 (SS2 experimental), 900 s: COMPLETED → SS2 (acerto).** T = 59,11 s (σ 0,074), A = 0,567 bar, 10 ciclos com bloqueio, r = 0,584, r^BBN(1e-3) = 1,131 (faixa com ε de 1e-4 a 1e-2: 1,086–1,163). NATURAL: 0 aceitas. REFINE: 896 elevações de M.
  - Parede: T3C12 2 602 s, T4C18 5 395 s, T4C03 5 397 s.
- 2026-12-05 05:30: **P5.9 matrizes geradas** (`tools/r278_matrix5.py`, spec `evidence/r278/classifier/spec_r278.json`; os JSON do classificador congelado foram copiados para `evidence/r278/classifier/`). São duas configurações, **nunca combinadas**: R278_FINAL_KR (`r278_k`) e R278_KE_EVIDENCE_NOT_COMBINED (`r278_g`).
  - Diferenças em relação a `r277_matrix5.py` (o classificador não foi alterado):
    - a parada pelo guard COST_STAGNATION conta como FAIL; o corte do operador conta como INTERRUPTED;
    - CONSERVATION vem de `global_balance.csv`: todas as corridas ficam em PASS, com |ΔM|/M ≤ 1e-11;
    - ADMISSIBILITY vem de `domain_events.csv`.
  - **K_R N51: 8 corridas, 6 completas, 3/6 regimes corretos.** Por regime experimental: STABLE 1/1, SS1 1/1, SS2 1/2 (T4C07 → SS1), OSC 0/1 completas (T4C18 → SS2; T3C17 FAIL), SS3 0/1 (T3C12 INDETERMINATE; T3C11 FAIL).
  - **K_E: 8 corridas, 5 completas, 3/5** (STABLE, SS1, SS2 de T4C03).
  - O t_end do classificador vem do último registro de `monitor.csv` (KR_T3C11: 97,02 s); a última solução aceita está em 97,10286 s.
- 2026-12-05 13:49: **níveis de malha e passo, primeiro bloco** (`classifier/KR_q22_G.json`):
  - **KR_T3C17_N101 (600 s): FAIL em 260,525 s.** COST_STAGNATION, 3623 FACE **na face 103** (junção de N101).
  - **KR_T3C17_N51_DT2 (Δt_max 0,03125 s, 600 s): FAIL em 260,581 s.** COST_STAGNATION, 3623 FACE na face 53.
  - Com N51 (284,42 s), são três níveis e três paradas com a mesma assinatura, entre 260 e 285 s. Antes da parada, os três oscilam sem bloqueio, com T = 23,84 / 23,88 / 23,96 s (experimental: OSC, 21,8 s) e A = 0,064 / 0,082 / 0,071 bar. A janela tem só 3 a 4 ciclos (o mínimo é 5), então o pré-parada é INDETERMINATE: não serve de evidência de OSC pelo classificador congelado.
  - A confirmação, por mapa H4, de que N101 tem o mesmo mecanismo de §3.9 está em curso (`logs/do_t17n101fd.sh`).
  - **KR_T4C07_N101 (900 s): COMPLETED → SS1.** T = 83,18 s (σ 0,028), A = 0,495 bar, L_s = 13,64 m, r = 1,087 (1,085–1,088), r^BBN(1e-3) = 1,625. Parede: 7 798 s. NATURAL: 0 aceitas. REFINE: 66 elevações de M.
- 2026-12-05 14:40: **mapa H4 de KR_T3C17_N101 confirma o mecanismo de §3.9.** O domínio avaliável termina no iterado (p_L* ≥ 2,7837497), o menor |r| é 5,1e-3 e a raiz extrapolada fica 0,36 % fora do domínio. MODEL_DOMAIN_LIMIT independente de malha e passo (CRITICAL_FAILURES §3.9, adendo).
- 2026-12-05 19:10: **níveis de passo de T4C07** (`classifier/KR_q22_H.json`):
  - **KR_T4C07_N51_DT2 (900 s): COMPLETED → SS1.** T = 82,81 s (σ 0,088), A = 0,493 bar, r = 1,082 (1,082–1,083), r^BBN(1e-3) = 1,596. Parede: 6 658 s.
  - **KR_T4C07_N51_DT4: FAIL 9623 PREPARE_DISSIPATION em 674,10 s.** Não é limite de domínio: a raiz H4 existe no próprio iterado (|r| = 2,2e-11), o resíduo é contínuo e é avaliável nas quatro grades. Mecanismo: o gás para do lado do oleoduto da junção (Re_g 2697 → 24 num sub-passo), e a peça turbulenta congelada dá código 14. A NATURAL recusa 1206/1206, corretamente, e a contração e o REFINE não são acionados. O ponto de chamada não foi isolado: NUMERICAL, ROOT_CAUSE_PARTIAL (CRITICAL_FAILURES §3.10). Pela regra pré-registrada, o nível vira FAIL e fica fora da faixa.
  - O passo efetivo caiu de fato: Δt médio 0,050 / 0,031 / 0,016 s em N51 / DT2 / DT4 (SS2_T4C07 §2.2).
  - Gráficos novos com dados reais (`r278_plots.py`): `junction_KR_T3C02_700_860`, `junction_KR_T3C17_N51_200_284`, `five_regime_comparison_KR`, `performance_KR`.
  - A q22 segue com KR_T4C07_N201.
- 2026-12-06 00:30: **KR_T4C07_N201 (900 s): COMPLETED → SS1** (`classifier/KR_q22_I.json`).
  - T = 83,57 s (σ 0,086), A = 0,498 bar, r = 1,091 (1,090–1,092), r^BBN(1e-3) = 1,644.
  - Parede: 21 950 s, com 70 208 passos e 13 949 rejeições. Δt efetivo médio: 0,0128 s.
  - Regra pré-registrada (SS1_SS2_BOUNDARY §4.2): as malhas convergem monotonicamente, com R = 0,451 e p = 1,15. O GCI fino de r é 0,38 %, e a faixa fica em 1,0868–1,0951. A faixa conservadora [mín., máx.] ± 2σ, com 4 níveis, fica em 1,0759–1,0929. Nenhuma contém 1, então **`SS1_SS2_BOUNDARY_RESOLUTION = RESOLVED`**.
  - Vereditos: `T4C07_SPATIAL_CONVERGENCE = PASS`, que é convergência espaço-temporal conjunta, porque o Δt efetivo é ∝ Δx; `T4C07_TEMPORAL_CONVERGENCE = PARTIAL`, porque DT4 é FAIL. O erro de regime de T4C07 (SS1 contra SS2) é de modelo, não numérico.
  - Gráficos: `ls_st_mesh_dt_T4C07_KR` e `performance_KR` (com N201).
  - A q22 segue com as janelas críticas KRW_ e depois com o perfilamento PFR_/PFK_.
- 2026-12-06 02:30: **causa do 9623 de KR_T4C07_N51_DT4 provada; correção opt-in `junction_t1_event_locate='CONTRACT'`** (commit `f09d8ba`, binário `prims_f_r278_l`, `35b8bbbe…`; CRITICAL_FAILURES §3.10).
  - O build diagnóstico `r278_sdiag` localiza as 1206 falhas no laço Illinois de localização do evento. O passo inteiro é avaliável, mas a fração de teste tem o estágio 4 do RK4 com Re_g → 0 nas peças turbulentas congeladas.
  - CONTRACT contrai a fração de teste até a maior avaliável e continua só com o cruzamento colchetado antes dela; é a regra da contração de passo de §3.5.
  - Reprodutor de 674,10 s: com o padrão PLAIN, a saída é bit a bit igual à de K_R (19 arquivos); com CONTRACT, completa até 674,2 s, com 14 contrações e 0 falhas.
  - **q23 pré-registrada e armada** (`tools/q23.sh`, espera a q22). Ordem: portão LEGACY de 8 pares de `r278_l`, depois KS_T4C07_N51_DT4, _N51 e _N51_DT2 com K_S = K_R + CONTRACT, a 900 s, comparando cada nível com o KR_ correspondente por prefixo bit a bit.
  - K_S é uma configuração separada. A configuração final continua K_R, e CONTRACT não é promovido.
- 2026-12-06 03:00: **janelas críticas K_R (q22A): 0/3 completam** (MUSCL_BE_BDF2 §2; CRITICAL_FAILURES §4.1).
  - KRW_T3C05_IM (BE): 9623 em 38,20 s. KRW_T3C05_H2M (BDF2): 6000 em 38,00 s, 9 195 s de parede. KRW_T3C11_330: 9623 no primeiro passo depois do restart de 102,165 s. Com BURR_TD (R27.7), as três completavam.
  - T3C05: o diagnóstico `R05IM_SD` mostra 14 951 entradas no bloco de contração do passo inteiro, com código 13 e nenhum cruzamento antes da fração avaliável. CONTRACT não se aplica (`R05IM_LC`: mesma parada, 0 contrações de localização). Classificação: MODEL_DOMAIN_LIMIT provável, sem a extrapolação H4.
  - BE e BDF2 param no mesmo intervalo. `BDF2_QUALIFICATION = FAIL` nas janelas, sem defeito próprio do BDF2. MUSCL: NOT_RUN (nenhum deck usa `use_muscl=.true.`).
  - A q22 segue com o perfilamento PFR_/PFK_, depois rst8 e lin8t, e então a q23.
- 2026-12-06 03:20: **sensibilidade do classificador (K_R) = PASS** e **distinção OSC×SS3 não linear = NOT_DEMONSTRATED** (CLASSIFIER_SENSITIVITY §4; OSC_SS3_PHYSICAL_DISTINCTION §2).
  - Pares das 9 corridas completas: medição 36/36, limiar 108/108, janela 14/18; limiar + janela 96,8 %. As únicas mudanças são SS1 → INDETERMINATE em T4C07 (S7a). Gás na base nunca negativo nas 14 corridas.
  - T3C17: gás contínuo, blowdown de 6–8 %, amplitude crescendo ×1,6–1,8 a cada 2T até a saída do domínio (sem ciclo limite). T4C18: ciclo estacionário SS2, com bloqueio. T3C12: ciclo estacionário com r 1,59 e blowdown de 69 % (descritores de SS1, inferência).
- 2026-12-06 03:10: **perfilamento N51 → N401 medido** (H4_OPTIMIZATION_N401 §2), além de pressão e quantidade de movimento K_R (COLUMN_SEPARATION §2.1, QUALIFIED_DOMAIN).
  - 20 s, 338 passos em todos os níveis. Parede: N51 61,7 s, N101 64,7 s, N201 91,8 s, N401 111,2 s (× 1,80 para 8× células). A face da junção cai de 87 % para 43 %, e o restante é linear em N. RSS ≤ 9 MB.
  - K_R contra K: 1,40× (N51) e 1,18× (N101), efeito da curva FROZEN, sem otimização. `N401_PERFORMANCE = PARTIAL`; H4 continua NOT_RUN.
  - Pressão mínima K_R 2,29 bar a (`PRESSURE_ADMISSIBILITY = PASS`); resíduo convergido da quantidade de movimento ≤ 3,8e-6 Pa.
  - Em execução: rst8 KR_T3C02 580 (q22) e `make test`/check_all de `r278_l` com o reprodutor CONTRACT sob check_all.
- 2026-12-06 03:40: **q22 concluída** (`q22.DONE` 03:13).
  - Restart bit a bit de K_R (`rst8.sh KR_T3C02 580`): **PASS**, 582,18 → 900 s, com eventos FROZEN, contração, REFINE, NATURAL e passos rejeitados na janela (MUSCL_BE_BDF2 §1.5). `RESTART_QUALIFICATION = PASS` para BE/K_R.
  - `lin8t.sh`: o preflight recusou sobrescrever os diretórios L8T_*_L da frente D (3/12), e o `tee` truncou os cinco `L8T_*.top.txt` daquela data.
  - Os arquivos foram regenerados com `tools/lin8u.sh`: run id novo, mesmo binário `r277_c`, mesmo deck e mesmo estacionário. Os autovalores e as frações de |x|² são **idênticos** aos publicados (GLOBAL_STABILITY_DERIVATION §5, OSC_T3C17_ROOT_CAUSE §3.2.2). Agora estão arquivados em `evidence/r278/linmap/`, e o gráfico `mode_shapes_mesh` foi gerado.
  - `r278_l`: make test 49/49 e check_all no reprodutor CONTRACT, COMPLETED, sem violações (REGRESSION_REPORT §9).
  - q23 iniciada às 03:16 (portão LEGACY de `r278_l`).
- 2026-12-06 04:30: **publicação**. Push da branch e Draft PR #10 (https://github.com/alegrettiLeonardo/PRIMS-F/pull/10), com base na branch da R27.7 (PR #9 intacto) e sem merge. CI: PASS (Fortran 2018 operator verification, push 47621549972 e PR 47621595662). Bundle `r278_commits.bundle` com restauração testada. EXECUTIVE_SUMMARY, GITHUB_PUBLICATION_REPORT, MANIFEST_SHA256 e handoff escritos. A q23 (K_S) continua.
- 2026-12-06 05:20: **portão da q23 FAIL 7/8 → causa: conjunto de referência** (REGRESSION_REPORT §9.1).
  - O `qreg276.sh` foi chamado sem pares explícitos e comparou com os originais da R27.4. A única diferença (uma proposta rejeitada de GFH_T3C05 em 41,454 s) já existe em todos os binários desde a R27.7.
  - Contra a base da rodada (QR_c da R27.7) e contra `r278_k`: 8/8 IDENTICAL. O check_all de `r278_l`/`r278_g` no par não tem armadilhas e dá saídas idênticas.
  - q23b iniciada às 05:14 (KS_T4C07_N51_DT4, _N51, _N51_DT2; passo 2 da q23 sem alteração).
- 2026-12-06 10:50: **q23b concluída** (`q23.DONE` 10:31) → K_S verificada em corrida completa (SS2_T4C07_CONVERGENCE §2.3; CRITICAL_FAILURES §3.10; REGRESSION §9).
  - KS_T4C07_N51_DT4, _N51 e _N51_DT2: **3/3 COMPLETED 900 s**, todas SS1 pelo classificador congelado. KR_T4C07_N51_DT4 parava com 9623 em 674,10 s.
  - Convergência temporal de K_S pela regra pré-registrada: r 1,0788 / 1,0817 / 1,0838, R 0,697, p 0,52, extrapolado 1,0885, GCI 0,55 %. T: GCI 0,15 %, p 1,21. Nenhuma faixa contém r = 1.
  - A comparação por prefixo KS_ × KR_ dá DIFFERS nos três níveis: as saídas se separam em t ≈ 37,8 s, na primeira contração de localização. K_S é outra trajetória; o ciclo limite coincide com o de K_R a 0,3 %.
  - Vereditos K_R inalterados (`T4C07_TEMPORAL_CONVERGENCE = PARTIAL`). K_S segue separada e não promovida; repetir os 5 + 3 casos com K_S é decisão do usuário.

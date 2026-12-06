## Atualização: R27.8 — seleção de regime a montante e qualificação dos cinco regimes, 06/12/2026

Auditoria: [audits/r27_8_upstream_regime_five_regime_stability/EXECUTIVE_SUMMARY.md](../audits/r27_8_upstream_regime_five_regime_stability/EXECUTIVE_SUMMARY.md)
(continuidade em `STATUS.md`).

- **Branch** `feature/r27-8-upstream-regime-five-regime-stability`, criada de `1109b26` (R27.7, PR #9 Draft, não
  mergeado) e empilhada sobre ela. **Draft PR #10 (https://github.com/alegrettiLeonardo/PRIMS-F/pull/10)**, base `feature/r27-7-burr-dynamic-closure-conservative-junction`,
  sem merge. Bundle `r278_commits.bundle` (precisa de `1109b26`).
- **Configuração final K_R** (`prims_f_r278_k`, `e9a54648…`, fontes `883eb37`). Todos os opt-ins têm padrão bit a bit
  igual ao legado (LEGACY 8/8):
  - `junction_trace_regime='ADJACENT_CELL'` e `burr_probe_basis='FLOW_RATES'` (66b2a68). A causa do estado absorvente
    de BURR_TD está provada: fallback na reabertura e base de estado da sonda;
  - `junction_t1_acoustic_curve='INTEGRAL'` (M = 2) e `junction_t1_curve_events='FROZEN'` (e207276, 7c6ee60,
    9437da1, c0ffb0b): eventos de comutação localizados, curva contínua;
  - `junction_t1_frozen_recovery='NATURAL'` (883eb37) e `junction_t1_curve_step='REFINE'` (c4e758b). ADAPTIVE
    (a740dc4) foi reprovado.
- **Configuração separada K_S** = K_R + `junction_t1_event_locate='CONTRACT'` (f09d8ba, `prims_f_r278_l`). É a
  correção causal do 9623 numérico de T4C07 com Δt/4 (localização Illinois sem contração). Não é final nem promovida.
  Na q23b, KS_T4C07 com Δt_max 0,0625, 0,03125 e 0,015625 s completa 900 s nos três níveis, sempre SS1 (GCI temporal
  de r 0,55 %). Ela diverge de K_R a partir de t ≈ 37,8 s, na primeira contração de localização. Os outros 7 casos
  não foram rodados com K_S. Promover CONTRACT é decisão do usuário.
- **Cinco regimes com K_R**: T4C20 STABLE ✔, T3C02 SS1 ✔, T4C03 SS2 ✔ (independente).
  - T4C07 (SS2) → SS1, numericamente resolvido: N51/N101/N201, GCI de r 0,38 %, faixa 1,087–1,095. É erro de modelo
    (golfada longa).
  - T4C18 (OSC) → SS2.
  - T3C12 (SS3) → INDETERMINATE.
  - T3C11 (97 s), T3C17 (260–285 s) e as janelas de T3C05 (38 s) param por **MODEL_DOMAIN_LIMIT** (sem raiz H4 no
    domínio do fechamento estratificado da junção) → **decisão de modelagem do usuário**.
  - Resultado: 2/5 e 1/3, `FIVE_REGIME_QUALIFICATION = FAIL`.
- **Outros**:
  - sensibilidade do classificador: PASS;
  - J_FULL contra P8 a 0,3–0,6 %;
  - Jacobiano quad: PARTIAL (classe C explicada);
  - MUSCL: NOT_RUN;
  - BDF2: FAIL na janela, no mesmo ponto que BE;
  - perfilamento N51 → N401 medido (× 1,80 de parede; K_R 1,40× mais rápido que K); H4: NOT_RUN;
  - restart K_R: PASS bit a bit (BE; KR_T3C02 582–900 s).
- Campanhas 41/54: BLOCKED. Catenary V1: NO_GO.

## Atualização: R27.7 — DYNAMIC_BURR + SUBCELL e fechamento do traço da junção; qualificação dos cinco regimes, 02/12/2026

Auditoria: [audits/r27_7_burr_dynamic_closure_conservative_junction/EXECUTIVE_SUMMARY.md](../audits/r27_7_burr_dynamic_closure_conservative_junction/EXECUTIVE_SUMMARY.md)
(continuidade em `STATUS.md`).

- **Branch** `feature/r27-7-burr-dynamic-closure-conservative-junction` de `c60ed5d` (PR #8 mergeado; tag
  `R276_BURR_STRATIFIED_STABILITY_BASELINE`). Solver `6b17a6c`, ferramentas `5a21dbd`, auditoria `a618e56` e
  seguintes. **Draft PR #9** (https://github.com/alegrettiLeonardo/PRIMS-F/pull/9), sem merge pelo agente. Binário
  final `prims_f_r277_c` (sha256 `1b2d23d8…`).
- **Implementado (opt-in):**
  - `front_two_phase_closure()`: a parte bifásica da frente SUBCELL usa o fechamento da célula (antes, 1 fixo).
  - A sonda de Burr da célula de frente usa a parte bifásica.
  - `junction_trace_regime='BURR_TD'` (exige `DYNAMIC_BURR` e T1): Taitel–Dukler no candidato estratificado do
    traço U_L*, no estado aceito, com confirmação no convergido. Nova tentativa com o outro fechamento após rejeição do
    Newton ou falha de `prepare_dissipation` no estado aceito (96xx = 8000 + 16xx vêm daí, não do Newton).
  - A guarda SUBCELL exige LIQUID_BRIDGE, IMPLICIT e `closure_pipe=1`.
- **Legado:** 8/8 bit a bit (T3C02 900 s incluído); unit 49/49; pytest 150/150; diagnósticos 22/22.
- **Janelas críticas (variante):**
  - 9624 (BDF2) e 9621 (T3C11) resolvidos nas janelas.
  - 9623 PARCIAL: atravessado por outra sequência de passos, com o traço passando a deriva só em 44,534 s.
  - T3C11 0,095 bar = pressão absoluta da célula da base (separação de coluna com a face de gás selada); com a
    variante, p_rb ≥ 2,243 bar.
  - Bhagwat no traço: 0 passos em deriva (domínio j > 0).
- **Cinco regimes:**
  - Tabelas 3–5 de BBN (54 casos) em `evidence/r277/BBN2010_EXPERIMENTAL_CASES.csv`.
  - Classificador congelado `r277_classify5.py` (hash `49f92667…`).
  - Legado R26: OSC 0/8, SS3 nenhum completo.
  - Variante: T4C20 STABLE ✔; T3C02 (SS1) → STABLE ✗; T4C07 (SS2) → SS1 no limite; T3C11 (SS3) completa desde t = 0,
    mas decai; T3C17 (OSC) com variante inativa e oscilação sustentada (INDETERMINATE em 300 s).
  - Mecanismo: o traço vai a deriva na reabertura e não volta, o gás penetra sempre e os ciclos são amortecidos.
  - **NEW_VARIANT_QUALIFICATION = FAIL**; o regime do traço deve vir do oleoduto a montante (próxima rodada).
- **Correção da R27.6:** a janela estendida de T3C11 tem um ciclo SS1 completo e um interrompido.
- Não executados: Jacobiano quádruplo, convergência, N401, H4, T3C12. Campanha global não iniciada; Catenary V1 NO_GO.

## Atualização: R27.6 — estabilidade do estratificado e transição intermitente, 02/12/2026

Auditoria: [audits/r27_6_stratified_stability_intermittent_transition/EXECUTIVE_SUMMARY.md](../audits/r27_6_stratified_stability_intermittent_transition/EXECUTIVE_SUMMARY.md)
(continuidade em `STATUS.md`).

- **Branch** `feature/r27-6-stratified-stability-intermittent-transition` de `8c6bccf`; ferramentas `5271b27`, solver +
  testes `485ac47`, diagnósticos `38abd24`, auditoria `47d07c1`, handoff `756d259`, orçamento de tempo do CI `7366ee8`,
  janela estendida `9687d83`. PR #7 (Draft) **mergeado pelo dono do repositório** em `main` (0824aa3, head 756d259);
  commits posteriores no PR **Draft #8** (https://github.com/alegrettiLeonardo/PRIMS-F/pull/8, sem merge pelo agente);
  CI da branch PASS 49/49 a partir de `7366ee8` (a `main` falha no CI até o #8 entrar)
  (`make test --timeout 600`: `test_kinematic_reservoir` ≈ 270 s excedia os 180 s padrão). Bundle
  `r276_commits.bundle` (precisa de `8c6bccf`).
- **Causa da perda de hiperbolicidade — PROVEN**: faixa linear da velocidade interfacial 2000 < Re_l < 2200
  (∂u_i/∂u_l ≈ −6…−7). Primeiro estado não hiperbólico = intermediário da curva integral da onda 1 do oleoduto;
  nenhum estado aceito/iterado é não hiperbólico; Hugoniot viola Lax (não resolve); atrito C⁰ 2000–2300 inocente.
- **`stratified_stability='BARNEA1991'`** (diagnóstico): margens IKH/VKH (B&T 1992), X de Taitel–Dukler, C_V, C_IV,
  ∂F/∂R_L por candidato de junção com espectro complexo; λ₂ do PRIMS-F = C_V de B&T.
- **`interfacial_velocity_transition='MONOTONE'`** (opt-in experimental, sem parâmetro livre): u_i = 1,8 u_2000 em
  2000 < Re_l < 3600. Elimina o artefato (varredura 0/936; candidatos complexos 45 271 → 1 420 em T3C11, 112 232 → 2 em
  T3C05) **mas não muda nenhum desfecho**; 3,8× mais lenta em T3C11. Não promovida — decisão do usuário.
- **Correção da R27.5**: a "parada de T3C11 em 102,404 s" vinha de corridas **interrompidas** com binários
  intermediários; com f6309fa (e com 485ac47) a janela completa 130 s (bloqueio da base do riser, pressão 2,26 → 2,73 bar).
- **Janela estendida T3C11 (`D_T3C11_330`, padrão)**: **dois ciclos SS1 completos** (bloqueio → riser cheio →
  penetração → blowout; intervalo 78,21 s; p_rb máx. 2,996 bar), balanço ≤ 5,9e-12 kg. Para em 258,570 s (9621) na
  reabertura da base após o 2º blowout: Fr_j 2,92, refluxo na junção j_trace −1,12 m/s (família A da R26), com
  0 candidatos na faixa de u_i. O experimento é **SS3**: regime divergente (o modelo superestima a severidade; ressalvas:
  reinício R27.4, sem malha/passo). Detector `r276_cycle_phases.py` validado em T3C02 (79,40–79,53 s).
- **Bloqueio real**: T3C05 para em 41,084 s (BE) e 44,703 s (BDF2, 9624) com LINEAR e MONOTONE; a junção H4 explora
  estados do oleoduto com IKH ≪ 0 e X_TD ≈ 600 → **fechamento intermitente na junção necessário** (não implementado;
  `DYNAMIC_BURR` incompatível com `junction_front='SUBCELL'`). Estratégia C desnecessária (U já conservativo).
- **Regressão**: 8/8 com f6309fa e com 485ac47 (GFH_T3C05: referência R27.4 de binário intermediário, 1adae47 = f6309fa
  provado); T3C02 900 s idêntico; unitários 49/49; Python 150/150 + 22/22; identidade binária 485ac47 = `c9ed6ae0…`.
- **Ambiente**: C: ≈ 13 GiB (alvo 20 GiB não atingido; consumo do lado Windows com VHDX/pagefile constantes).
- Vereditos: FIRST_NON_HYPERBOLIC_STATE PROVEN; HUGONIOT_RESOLVES NO; STRATEGY_C NOT_NEEDED;
  INTERMITTENT_JUNCTION_CLOSURE NOT_IMPLEMENTED; T3C05_WINDOW FAIL; T3C11_REGIME_VS_EXPERIMENT DISAGREES;
  SS2/SS3 NOT_DEMONSTRATED; CAMPAIGN_41_CASES
  NOT_READY; MERGE NOT_PERFORMED; CATENARY_V1_RC NO_GO.

## Atualização: R27.5 — fechamento estratificado e curvas acústicas, 02/12/2026

Auditoria: [audits/r27_5_stratified_closure_acoustic_wave/EXECUTIVE_SUMMARY.md](../audits/r27_5_stratified_closure_acoustic_wave/EXECUTIVE_SUMMARY.md)
(continuidade em `STATUS.md`).

- **Branch** `feature/r27-5-stratified-closure-acoustic-wave` de `1adae47`. Código `f6309fa`; documentos `95f3e43`;
  este handoff no commit seguinte. Sem push, sem merge. Bundle `r275_commits.bundle` (precisa de `1adae47`).
- **Causa de T3C11 em 102,165 s — PROVEN**: quadratura `PIECEWISE` da curva de onda 1 do oleoduto (uma linearização +
  só cruzamentos de comutador em número ímpar) → mapa `p₁ → U` descontínuo e erro 1,6e-2 com sinal de `u_g` trocado.
  Não é o C⁰ do atrito (a curva integral não cruza comutadores). C¹/Churchill não implementados (não causais).
- **`junction_t1_acoustic_curve='INTEGRAL'`** (opt-in): RK4 em M = 2 passos fixos de pressão + Illinois nos
  comutadores; contínua; custo 2,27× em T3C02. Atravessa 102,165 s e trava em 102,404 s.
- **Bloqueio real**: a junção exige ondas de compressão do oleoduto fora do domínio hiperbólico do fechamento
  estratificado (espectro complexo com gás escoando para montante; T3C11 e T3C05). Decisão de modelagem do usuário
  (transição estratificado → intermitente junto à junção / estratégia C com critério físico, ou restringir domínio).
- **`junction_h7r_scale='MIXTURE'`** (opt-in): falhas do Newton H7R com BDF2 167/320 → 4/86; T3C05 BDF2 ainda para
  (9624, 44,703 s). Cronômetros por configuração: H4 = 67 % da junção (37,9 ms/solução), H4R 116 ms, H7R 27,8 ms.
- **Regressão**: 7/8 idênticas; numa (R27.4 T3C05 H7R) uma proposta recusada mudava pelo recurso unilateral do Jacobiano
  reverso → recurso restrito às opções R27.5 (`face_fd_fallback`); confirmação por corrida pendente. T3C02 idêntico
  até 638 s (corrida interrompida). Unitários 47/47.
- **Ambiente**: parada de emergência — *pagefile* 32,8 GB, C: chegou a 2,31 GB; agora 4,71 GiB (< piso 5 GiB).
  **Reiniciar o Windows antes de qualquer corrida.** O *scratchpad* da sessão foi apagado pela limpeza do Windows.
- Vereditos: T3C11_ROOT_CAUSE PROVEN; T3C11_FULL_TRANSIENT FAIL; SS2/SS3 FAIL; LEGACY_REGRESSION_GATE FAIL (até a
  confirmação); CAMPAIGN_41_CASES BLOCKED; CATENARY_V1_RC NO_GO.

## Atualização: R27.4 — H7R (ponte aerada por gás reverso) e consolidação da junção reversa, 01/12/2026

Auditoria: [audits/r27_4_aerated_slug_reverse_junction/EXECUTIVE_SUMMARY.md](../audits/r27_4_aerated_slug_reverse_junction/EXECUTIVE_SUMMARY.md)
(continuidade em `STATUS.md`; `CRITICAL_WINDOWS_COMPARISON.csv`; `SS1_SS2_SS3_COMPARISON.csv`).

- **Branch** `feature/r27-4-aerated-slug-reverse-junction` de `8b476c4`. Código `a79869d`; diagnósticos `95cef32`;
  documentos no commit seguinte. Sem push, sem merge. Bundle `r274_commits.bundle` (precisa de `8b476c4`).
- **H7R** (`junction_gas_reversal='MIRROR_H7R'`): onda 1 + frente estratificado→ponte aerada (três saltos de RH) +
  continuidade dos três fluxos na junção; entra quando H7 é admissível no oleoduto mas `u_g(U_M) < 0`. Janelas
  críticas com topo gasoso **10/10**; só T3C05 muda de trajetória (as demais idênticas bit a bit à R27.3).
- **Critério selado** `u_g(U_M) ≥ 0` = velocidade de choque de fluxo côncavo: válido para `SHI_PROFILE` (côncavo em
  16,2 M pontos), não para `SHI2005` (21,7 % não côncavo) → restrito. Bendiksen espelhado = mesma correlação refletida.
- **FACTORED** aprovado contra real128 (≤ 5e-15 até `e = 0`; DIRECT perde 1/e dígitos).
- **T3C11 desde t = 0**: passa 102,06 s (H7R) e para em 102,165 s em H4 — a curva acústica do oleoduto atravessa um
  comutador C⁰ de Reynolds do fechamento estratificado (salto de `U₃(U_L*)` 2,4e-3 em Δp = 2,2e-7). Estratégia C não
  necessária nesta evidência. BDF2 + H7R: T3C05 falha (Newton de seis incógnitas).
- **Ambiente**: Windows não reiniciado; C: 5,68 GiB; *pagefile* 29,7 GB → convergência, N401 e corridas longas NOT_RUN.
- Vereditos: T3C02 PRESERVED (bit a bit); SS2/SS3 não demonstrados; LEGACY_REGRESSION_GATE PASS (47/47; pytest 134 +
  3 módulos pré-existentes não coletáveis); CAMPAIGN_41_CASES BLOCKED; CATENARY_V1_RC NO_GO.

## Atualização: R27.3 — desaparecimento conservativo da fase líquida e junção com λ₂ ≤ 0, 01/12/2026

Auditoria: [audits/r27_3_conservative_phase_disappearance_junction/EXECUTIVE_SUMMARY.md](../audits/r27_3_conservative_phase_disappearance_junction/EXECUTIVE_SUMMARY.md)
(continuidade em `STATUS.md`; `CRITICAL_WINDOWS_ABLATION.csv`; `SS1_SS2_SS3_COMPARISON.csv`; figuras em `plots/`).

- **Branch** `feature/r27-3-conservative-phase-disappearance-junction` de `b6b8896`. Código `e7d7873`, `79a4ca6`,
  `5cd1396`; ferramentas `2abadc7`, `cd88a6e`. Sem push, sem merge. Baseline R26 congelada; campanha não iniciada.
- **Causa (PROVEN)** das paradas no esvaziamento do topo: Jacobiano com ruído ∝ 1/U₁ (fechamento em `(α,u_l,u_g)` com
  `1 − C₀α` cancelando). Solução: `gas_limit_recovery='FACTORED'` (holdup `e = U₁/ρ_l` + velocidade relativa fatorada),
  `liquid_flux_positivity='BOUND'` (limite de célula doadora com Jacobiano exato; nas faces MUSCL pela média da
  célula), `newton_liquid_update='ACTIVE_SET'`. `U₁ = 0` exato ocorre e as células voltam a encher; 0 kg pelo topo.
- **Junção**: `junction_gas_reversal='MIRROR_SLUG'` — selada admitida por `u_g(U_M) ≥ 0`; transmissão reversa H4R com
  Bendiksen espelhado. Janelas com topo gasoso: 0/10 → 9/10. Falta H7R (frente + reversa contra oleoduto
  estratificado: T3C05; T3C11 desde t = 0 para aos 102 s) → estratégia C (golfada aerada atrás da frente).
- **Qualificação**: T3C02 golden preservado (79,48 × 79,47 s); célula 64 U₃ = quádrupla em 1e-18 (restart em texto
  `r273_text_restart.py`); hiperbolicidade 3,24 M estados até 5,5 bar a (pressão de BBN é absoluta); 47/47 testes;
  regressão legada idêntica; *overflow* da atualização exponencial achado no build de depuração e corrigido.
- **Não reproduzidos**: SS2 (T4C06 INDETERMINATE), SS3 (T3C11 parada). Convergência temporal 2 níveis; espacial e N401
  NOT_RUN. Custo T4C06 com topo gasoso: 22 s CPU/s.
- **Ambiente**: duas paradas preventivas (09:01, 13:45) por expansão do *pagefile* do Windows (16,5 → 30,3 GB); C: com
  ~5,4 GB. Reiniciar o Windows antes de novas corridas longas.
- Vereditos: CRITICAL_WINDOWS_GAS_TOP 9/10; SS1/SS2/SS3 NOT_READY; CAMPAIGN_41_CASES BLOCKED; CATENARY_V1_RC NO_GO.

## Atualização: R27.2 — limite gasoso do fechamento, contorno do topo com estado externo físico, 30/11/2026

Auditoria: [audits/r27_2_boundary_phase_limit_consolidation/EXECUTIVE_SUMMARY.md](../audits/r27_2_boundary_phase_limit_consolidation/EXECUTIVE_SUMMARY.md)
(continuidade em `STATUS.md`; `ABLATION_MATRIX.csv` com 92 corridas; `R26_R27_R271_R272_COMPARISON.csv`).

- **Branch** `feature/r27-2-boundary-phase-limit-consolidation` de `9bbcc56`. Código `357d8c5`, `abdea30`, `3b9d23d`;
  testes `78617a2`. Sem push, sem merge. Baseline R26 congelada; campanha dos 41 casos não iniciada.
- **Fechamento** (opt-in, `closure_riser=2`): `drift_gas_limit='SHI_PROFILE'` (adaptação de Shi 2005 sobre Bendiksen — a
  construção da R27.1 não é Shi 2005 e altera a deriva também para α ≤ B) e `drift_relation='SHI2005'` (fiel). Limite
  gasoso demonstrado; hiperbólico em 419 040 estados/configuração; 8011 resolvido no nível do estado. SHI2005 falha na
  junção perto da horizontal (`m(θ)` → 0). BBN + `ABS` + limite gasoso: raízes múltiplas — não usar.
- **Contorno**: `outlet_backflow='GAS_RESERVOIR'|'LIQUID_RESERVOIR'` (Godunov da onda cinemática com α_R = 1/0). 3132 de
  T4C06 atravessado. **A convergência das variantes da R27.1 dependia do líquido injetado pelo topo**: conexão exposta ao
  gás 0/10 janelas (o topo esvazia de líquido e o solver para), conexão submersa 10/10.
- **Restart**: formato 4 com registro do fechamento; mudança de lei só com `restart_closure_change='REPLAY'`.
- **Desde t = 0**: referência SS1 (T3C02) SS1 com conexão exposta, T 79,5 s, 7 ciclos, sem líquido pelo topo; T3C11/T3C12
  (SS3) saem SS2/SS1 e T4C06/T3C03 sem ciclo estabelecido, todos com 44–91 kg de líquido externo (conexão submersa).
- **Pendências**: desaparecimento da fase líquida numa célula (peças parciais em `3b9d23d`); geometria do separador
  (CALtec CR 6820, não localizado); H9 da junção; Jacobiano quádruplo com as relações novas.
- Vereditos: SS1/SS2/SS3 NOT_READY; CAMPAIGN_41_CASES BLOCKED; LEGACY_REGRESSION_GATE PASS (46/46 testes, pytest
  150 + 22); CATENARY_V1_RC NO_GO.

## Atualização: R27.1 — qualificação constitutiva de Bendiksen, hiperbolicidade, junção e contorno do topo, 30/11/2026

Auditoria: [audits/r27_1_mathematical_consolidation/EXECUTIVE_SUMMARY.md](../audits/r27_1_mathematical_consolidation/EXECUTIVE_SUMMARY.md)
(continuidade em `STATUS.md`; matriz `CLOSURE_ABLATION.csv`, 148 corridas).

- **Branch** `feature/r27-1-mathematical-consolidation` a partir de `c0344b1`. Código: `df07ecc` (variantes opt-in);
  demais commits são documentação/evidência. Sem push, sem merge. Baseline R26 intacta; campanha dos 41 casos não iniciada.
- **Variantes (experimentais, nenhuma promovida)**: `bendiksen_form` BBN | BBN_SIN2 | B1984; `bendiksen_blend`
  WLINEAR | SMOOTH | VBHERM; `bendiksen_downflow` ABS | B1984. Padrão idêntico bit a bit (regressão 58 linhas, 44/44
  testes). A forma B1984 representa a Tabela 1 de Bendiksen com RMS 1,4 % contra 7,0 % de BBN.
- **Hiperbolicidade**: `det M = E·ε`, `ε = ∂U₃/∂j`; `α C0 > 1` é a aproximação de `ε < 0`. Nenhuma variante é
  hiperbólica em `α > α_c ≈ 0,84` com `j > 0`; os dois 8011 foram reproduzidos com uma célula aceita acima de `α_c`.
  O limite de gás (`α → 1`) não existe; a extensão tipo Shi (2005) foi só analisada em Python (**decisão de modelo**).
- **Junção**: `ACOUSTIC` resolve as 9623; `BRACKET` resolve as 9214 e é desnecessário com transição contínua;
  `B1984/SMOOTH` falha na face (3623) com a base do riser no intervalo `[2,3; 3,5]`, `VBHERM` não.
- **Contorno do topo = bloqueio principal**: (i) com `λ₂ > 0` e `u_l < 0` o contorno injeta líquido sem dado de
  separador — 64 de 64 janelas concluídas da ablação, as duas corridas longas da R27 e 5 das 19 corridas concluídas da
  baseline R26 (T4C16, T4C03, T4C07_R, T3C15, T3C18); (ii) o 3132 de T4C06 é o cruzamento `λ₂ = 0` na saída
  (`j/j* = 0,999998`); `RESERVOIR` não resolve.
- A configuração `B1984` + `VBHERM` + regra descendente conclui os 11 fixtures, mas **não está qualificada** (é a que
  mais recebe líquido do contorno).
- **Pendências**: geometria/inventário do topo da bancada (dado); limite de gás (decisão); contorno conservativo e
  troca em `λ₂ = 0`; H9 da junção; variantes desde `t = 0`; chaves do fechamento na assinatura do restart;
  quádrupla com variantes (`NOT_RUN`); depuração × release diverge com variantes (init A/B PASS, causa não demonstrada).
- Vereditos: `CLOSURE_VARIANTS`, `CONTINUOUS_TRANSITION`, `HYPERBOLICITY`, `MONOPHASIC_LIMITS`, `JUNCTION` = PARTIAL;
  `TOP_BOUNDARY` = FAIL; `SS1/SS2/SS3_READINESS` = NOT_READY; `REGRESSION_GATE` = PASS; `CATENARY_V1_RC` = NO_GO.

## Atualização: R27 — famílias A/B, restart determinístico, guardas de domínio, Catenary V1 RC, 30/11/2026 (rodada 27)

Auditoria: [audits/r27_catenary_qualification/EXECUTIVE_SUMMARY.md](../audits/r27_catenary_qualification/EXECUTIVE_SUMMARY.md)
(e `STATUS.md`, matriz `R27_CASE_MATRIX.csv`, baseline congelado `R26_CATENARY_BASELINE.json`).

- **Branch** `feature/r27-catenary-qualification-20261130` a partir de main `df7f201` (PR #6 mesclado pelo usuário).
  Commits `cad62ce` (restart), `4e2db53` (famílias B/A), `a5953ec` (guardas) e o de documentação. Sem push, sem merge.
- **Família B — PROVEN**: o Newton interno da face (selo com líquido à esquerda) testava r₁ relativo a |F₁|; na inversão
  do líquido F₁ → 0 e a precisão exigida caía abaixo do arredondamento (c_l·ulp(ρ)). Raiz existente e bem condicionada.
  Opção `junction_seal_flux_scale='ACOUSTIC'`; limite de admissibilidade λ₂ = 0 em j_traço = −0,376 m/s demonstrado.
- **Família A**: com `LINEAR`, falha do critério de parada da recuperação nas quinas da faixa (18/18 despejos) →
  `recovery_root_test='BRACKET'` (nunca aceita salto como raiz). Limites de modelo: **sem hiperbolicidade para
  α > α_c = 1/C₀** (8011 = autovalores complexos de Roe) e **refluxo no topo** sem dado do separador (3132).
- **Restart**: 3 defeitos do passo 0 corrigidos; contrato `check_restart_determinism.sh` D1–D5 bit a bit (BE e BDF2).
- **Guardas**: `scripts/domain_guard.py` + `validation/domain/CATENARY_V1_DOMAIN.json` (v1.0-R27); `domain_monitor`
  OFF/WARN/STOP (eventos Fr_j, refluxo no topo, α_c, margem da junção, contracorrente).
- **Mapa R27 incompleto** (3 paradas preventivas por expansão do pagefile do Windows; usuário optou por finalizar):
  4 completos (T3C21, T4C15 idênticos à R26; T3C03 SS1 353,5 s e T3C12 SS1 111,0 s, novos mas fora do domínio), 5
  interrompidos com restart (T3C01, T3C02 — idêntico à R26 em 912 s —, T3C13, T3C18, T4C08), 32 não executados.
- **Regressão de código PASS** (padrão e opções R13–R26 bit a bit, 43/43 Fortran, 150 + 22 pytest).
- **Vereditos**: R26_BASELINE FROZEN; R27_NUMERICAL_QUALIFICATION PARTIAL; FAMILY_A/B PARTIAL; SS2/SS3 NOT_QUALIFIED;
  REGRESSION_GATE INCOMPLETE; **CATENARY_V1_RC NO_GO**.
- **Adendo — Bendiksen (1984) original conferido** (P2.1 PASS; `FAMILY_A_BENDIKSEN.md` § 1): o original usa **sen²θ** em
  C₀ (Fig. 11), não sen θ como BBN 2010; declara v_B **contínuo** na transição (p. 477) e recomenda a troca em Fr ≈ 2,3
  para θ ≤ 30° (p. 476); ramo alto e transição só medidos em D ≤ 2,42 cm. Dados de escoamento descendente (D = 5 cm,
  −5°) corroboram j* em ~10 %. `closure_riser=2` mantido (reprodução de BBN); mudança de forma = decisão do usuário.

## Atualização: qualificação Catenary V1.0 — contracorrente, GAS, convergência espaço–tempo e mapa-piloto, 28/11/2026 (rodada 26)

Relatório: [PRIMSF_R26_CATENARY_CONSTITUTIVE_NUMERICAL_STABILITY_QUALIFICATION.md](PRIMSF_R26_CATENARY_CONSTITUTIVE_NUMERICAL_STABILITY_QUALIFICATION.md).
Matriz e domínio: [PRIMSF_CATENARY_V1_QUALIFICATION_MATRIX.md](PRIMSF_CATENARY_V1_QUALIFICATION_MATRIX.md) e
[PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md](PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md).

- **Commits e binário.**
  - Commits: `7c8cba28` (`bendiksen_transition='LINEAR'`, opt-in) e o commit de relatório e evidências.
  - Binário final `prims_f_r26_final`, SHA-256 `15c9ad62…`, idêntico ao `r26a`.
  - A branch vai para o GitHub como PR depois da rodada, a pedido do usuário. Sem merge.
- **Prontidão: `RESEARCH_ONLY`.** O candidato a `CATENARY_V1_RC_RESTRICTED` está definido: estabilidade linear em
  todo o mapa; SS1/SS2 no nível do modelo com j_l0 ≳ 0,3 e j_g0 ≲ 0,7 m/s. Condições: guarda prévia de domínio,
  correção da família B e convergência num caso SS2 e a 2,7 bar.
- **P1 (contracorrente).**
  - O 1071 é limitação matemática do Chexal: 3 raízes a 40 dígitos, C3 Hölder 0,001, faixa múltipla de 12–14 % de U₃.
  - Bendiksen: recuperação única para α < α_c fora de Fr_j = 3,5. O `LINEAR` (código original) é hiperbólico e
    tem 320 verificações, mas o cruzamento sustentado de Fr_j = 3,5 não converge.
  - Ghiaasiaan BLOCKED.
  - Bhagwat +4,94 s (+6,5 %) no período; Chexal pára com 1071 em 108,8 s.
- **P2 (robustez).**
  - Positividade derivada (Euler para qualquer β; BDF2 com condição de histórico).
  - Cadeia 1625: drenagem WAVE → U₂ = 4,5·10⁻²⁹³ → estágio RK4 perde o gás → DFduj com α = 0 → 31 → 1625.
  - **GAS não é proporcional à escala gasosa:** ativo em ≈ 1/3 das faces bifásicas; GAS − WAVE = +1,28 / +0,69 /
    +0,48 s (N51/N101/N201); 2–3× a CPU. O Jacobiano EXACT corta 64 % do Newton.
  - 3621: H7 com λ₂ > s (BLOCKED).
  - MUSCL em quádrupla exato (306 colunas). A coluna U₃ da célula 64 continua NOT_VERIFIED.
- **P3 (caso 2).**
  - T_∞ = 78,88 ± 0,07 s; A_∞ = 0,2128 ± 0,0005 bar.
  - **Travamento de fase:** o período discreto é um múltiplo inteiro de Δt.
  - BDF2 com p = 1,42 (reinícios RESTART por evento de frente: 400/792/1562 em N51/N101/N201); Euler com p = 1,09
    converge para o mesmo limite.
  - Erro espacial do período abaixo do quantum de Δt; N401 INDETERMINATE (≈ 37 h).
- **P4/P5 (mapa).**
  - Matriz de 41 casos (BBN 2010 Tabelas 3/4; os casos 13–20 da Tabela 4 foram acrescentados durante a redação).
  - Critérios congelados: `CRITERIA_R26.json`, `abfcc863…`.
  - Linear: 40/41 em N51, 41/41 com N101 nos marginais (T3C20, T4C15).
  - Não linear: 19 válidos (6 SS1, 6 SS2, 7 STABLE), período a ±4 % do BBN, ΔP 19–86 % abaixo do experimento.
  - 19 paradas em duas famílias:
    - A: Fr_j = 3,5 do Bendiksen no blowdown (13 casos e todo o SS3);
    - B: formação do selo com u_l < 0 no riser inteiro, T1 1623 na face 53 (6 casos de vazão baixa).
  - Auditoria do momento: riser quase estático; o déficit de amplitude é de inventário expulso.
- **Regressões:** PASS — binário final idêntico ao de campanha; 41/41 Fortran; pytest 123 + 22; padrão, opções R13–R25, baseline R18, restart Euler/BDF2, livro-razão e CRANFIELD bit a bit; LINEAR idêntico a STEP no SS1 de referência.
- **Armadilhas (também na memória).**
  - `grep -o '.{0,30000}'` sobre o transcript levou o grep.exe a 15 GB, o pagefile a 25 GB e C: a 0,3 GB. A guarda
    entrou em EMERGENCY, e as 4 corridas foram retomadas e costuradas (`r26_stitch.py`). O TaskStop não mata os
    filhos do Git-Bash.
  - `lin_map2` excedeu o teto por < 1 min (corrigido).
  - Jobs LIGHT nunca ganham o lock com ≈ 25 MEDIUM na fila: usar `priority26.sh`.
  - Depois do incidente o orçamento ficou < `HEAVY_MB`: a classe HEAVY nunca foi admitida (P3T_R101_dt03 BLOCKED).
  - Os decks `BCREF` com `nodes=101` são recusados (estado inicial N51).
- **Não resolvido:** famílias A e B; SS3; guarda de domínio; cota evanescente sem erro O(Δs); N401; Roe N101 com
  Δt 0,03125; U₃ da célula 64; dados de contracorrente.

## Atualização: instalação de Cranfield reconstruída, S104 + S101 com controle de nível e de pressão acoplados, 27/11/2026 (rodada 25)

Relatório: [PRIMSF_R25_CRANFIELD_S104_S101_CONTROL_COUPLING_VALIDATION.md](PRIMSF_R25_CRANFIELD_S104_S101_CONTROL_COUPLING_VALIDATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits `52c2936` (modelo
`CRANFIELD`, `test_cranfield_equipment`, `baselines/R24_SS1_BASELINE.json`) e o commit de relatório/evidências que
segue. Binário final `prims_f_r25_final` = `r25b` (5dc7636c…, recompilado do HEAD `52c2936` com árvore limpa:
idêntico). `r25a` (c9df82cd…) tinha o formato do `cranfield.csv` errado (24 em vez de 25 reais): não usar.

- **Opção nova (opt-in; padrão byte-idêntico):** `separator_model='CRANFIELD'` com `cran_*` obrigatórios (sem padrões
  escondidos): S104 com a geometria da tese (D 0,5, H 0,5, tampos 0,0762 m; V_s = 0,11812 m³; nível por inversão
  exata do volume; span 0,5 m), V126 com PID (back-calculation, filtro derivativo, curso [0,1], atuador de 1ª ordem),
  linha de gás isentrópica **reversível** S104 → S101, S101 de gás com PI de pressão no vent crítico. Resolvido dentro
  da condensação estática do fluxo de saída: secante externa em p4 → regula falsi de Illinois em p1 (S101) → em M_l
  (S104); falha de raiz do nível = `EQ_SEP_FLOODED`. Coeficientes K_v, C_g, C_v e p_sp do equilíbrio do deck.
  `cranfield.csv` (26 colunas), registro `CRANv001` no restart (depois do `EQUIPv01`), linha `cranfield_final_*`.
- **Verificação:** `test_cranfield_equipment` 136 417 verificações (40/40 Fortran); balanço acoplado ≤ 2,6·10⁻¹² kg;
  Jacobiano DF 1,24·10⁻⁶; restart bit a bit Euler/BDF2 e através de um ciclo (4 retomadas da E6 com blowdown e saída
  da cabeça). Achado: a linha de gás inverte quando o nível do S104 cai (p4 < p1); a lei √Δp não é diferenciável em
  vazão nula e a ordem temporal das variáveis do gás cai nessas inversões (física, não regularizada).
- **DOE (desde 414 s de `BCREF_E_N51`, Burr, N51, Euler; parâmetros sintéticos):** E1 77,21 s / 0,204 bar; E3 (S104
  + S101 ∞) 75,48; E4 (S101 2 m³) 70,85; E5 (+ PI nível) 73,08; E6 (+ PI pressão) 73,05 / 0,190 bar / P_s p-p 0,005;
  E7 (alimentação estrangulada Eq. 3.32) **bit a bit = E6**; sensibilidades: V_1 0,5 → 65,47 s (P_s p-p 0,015),
  V_1 8 → 75,46; K_p nível 0,5/8 → 71,32/75,55; pressão P-só/rápido ≈ E6. Em todo o conjunto 65,5 ≤ T ≤ 75,6 s;
  fração de líquido perdida pelo riser ≈ 0,18 em todos (experimento ≈ 0,47) → o déficit de amplitude é do
  oleoduto–riser. SVD: só uma combinação (V_1 + K_p nível) acima da resolução; controle de pressão não identificável.
  SS1 × experimento: FAIL quantitativo / EXPLORATORY (sem PASS de validação).
- **Achado principal — volume da alimentação:** E7c (volume 0,01 m³ entre a V113 crítica e o oleoduto, 10 kPa;
  sintéticos) 82,07 s / 0,207 bar (+12,3 %); vazão de gás de entrada +42 % a −1,7 s e −39 % a +14,1 s do mínimo de
  P_b (BBN Fig. 10: +26…+41 % a −2,5…−5,7 s, −14…−18 % a +12,6…+15,8 s). Hipótese de capacidade aditiva REFUTADA
  pelas previsões registradas antes: E7d (0,02 m³) 82,96 s (previsto ≈ 90), E7e (20 kPa) 77,82 s (previsto ≈ 82;
  vazão +27 %/−16 %, a amplitude medida). O acréscimo acompanha a massa trocada pelo volume através da restrição por
  ciclo, (V_f/RT)Δp_f,p-p; nenhum ponto reproduz período e amplitude da vazão juntos; ΔP_b 0,20–0,21 bar. Próximo
  passo físico: volume e regime reais da alimentação na campanha de Wordsworth (V113 não crítica segundo o BBN;
  T103 2,57 m³ citado pelo BBN).
- **P0.4:** armadilha de underflow só no laço: WAVE 1º underflow 55,94 s (`module_jacobian.f90:53`), GAS nenhum em
  70 s; do estado da falha: α² em `module_closure_law.f90:491`. U2 = 4,5·10⁻²⁹³ é binary64 **normal** (a R24 disse
  "denormal"). Operação fatal 1625 não isolada.
- **P4.1:** estado crítico = j > 0 com j_l → 0⁻; Bhagwat–Ghajar 2014 indefinido para j_l < 0 ((1 − x)^1,5, x > 1);
  La = 0,052 (52,5 mm) e 0,143 (19 mm) ≥ 0,025 → mesmo regime de Froude (a R24 errou ao descartar 19 mm pelo diâmetro).
  BLOCKED pelo acesso a dados (Ghiaasiaan 1995). Lazy-S: Caso A extraído (Tab. 6.1: 0,99/0,2 m/s, 195,9 s; Ap. F com
  vazão de gás inconsistente ×7) — NOT_IMPLEMENTED (polilinha + frentes múltiplas).
- **Armadilhas:** restart a meio de ciclo com `VOLUME_VALVE` e p_feed < p_in do estado dá inversão imediata,
  reportada como `EQ_FEED_NOROOT` (12722) porque a derivada do ramo invertido é NaN (E7b); comparar retomadas
  excluindo a última linha (passo encurtado para `time_dim`) e as colunas `*_residual_cum` do `global_balance.csv`;
  `awk -v t=1.2E+02` em mawk compara como texto (usar `t+0`); a métrica de defasagem do mínimo de P_s salta entre dois
  mínimos rasos quando P_s p-p ≈ 0,005 bar; armadilha global de underflow dispara em `main.f90:768` (perturbação
  inicial) — ativar só no laço.
- **Regressões:** 40/40 Fortran; pytest 123 + 22 (`PRIMS_BIN` = `prims_f_r25_final`); padrão byte-idêntico; opções
  R13–R18 e R23–R24 (FLUX, tabelados, BDF2 + RESTART, `DYNAMIC`, `VALVE`, `GAS`) bit a bit; `R18_SS1_BASELINE`;
  restart Euler/BDF2; livro-razão 4,2·10⁻¹² kg; `XF_BDF2_130`; DOE R21 A/C — `evidence/r25/regression/`.
- **Operação:** guarda `guard25.sh` (`MAXRUN` 4/2/0, `MAXHEAVY` 1/0, `MAXLIGHT` 2) + `slot25.sh HEAVY|LIGHT`;
  nenhuma campanha pesada (C: 3,3–12,9 GB; critério ≈ 12 GB); surto externo 16:37 (C: 3,3 GB) sem perda. Backup em
  `artifacts/primsf-r25-20261127/backup` (restauração R24 + R25 conferida, 119 binários). 12,2 GB de CSV brutos
  R19–R24 classificados como reproduzíveis; meio independente BLOCKED. Fechamento: C: 8,7 GB livres, pagefile
  21,6 GB, VHDX 236 356 MB (folga ext4 ≈ 33,7 GB), `RES/r25` 1,6 GB, `evidence/r25` 71 MB.
- **Não resolvido:** parâmetros do S101/controladores (UNKNOWN na tese); N101 Δt 0,03125, N401, mapas (disco);
  RESERVOIR/3621; Jacobianos em quádrupla dos ramos novos; Lazy-S; fechamento na reversão do líquido.

## Atualização: separador e alimentação gasosa concentrados com acoplamento implícito, falha 3625, convergência e casos independentes, 27/11/2026 (rodada 24)

Relatório: [PRIMSF_R24_DYNAMIC_BOUNDARY_COUPLING_CONVERGENCE_VALIDATION.md](PRIMSF_R24_DYNAMIC_BOUNDARY_COUPLING_CONVERGENCE_VALIDATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits `9046dd2` (equipamentos
concentrados, `test_equipment_lumped`, `R23_SS1_BASELINE.json`), `39c461a` (limite de positividade na velocidade do
gás) e o commit de relatório/evidências que segue. Binário final `prims_f_r24_final` = `r24d` (4daf6171…,
recompilado do HEAD `39c461a` com árvore limpa: idêntico). Binários de campanha: `r24b` (04f11881…, DOE), `r24c`
(6c5eb1a9…, correção contábil do balanço BDF2; saídas do solver idênticas às do `r24b`).

- **Opções novas (opt-in, fora da assinatura do restart; padrão byte-idêntico):**
  - `separator_model='DYNAMIC'` (+ `separator_volume_m3`, `separator_liquid_m3`, `separator_level_tau_s`,
    `separator_downstream_Pa`, `separator_temperature_K`): vaso rígido, gás ideal isotérmico, válvula de gás (bocal
    isentrópico, crítico/subcrítico) e controle de nível proporcional (τ_L = 0: controle ideal). p_s é resolvida
    DENTRO do fluxo de contorno da saída (condensação estática por secante): o fluxo da face e a entrada do vaso são
    o mesmo número e o Jacobiano de contorno por DF já contém d p_s/dU.
  - `gas_feed_model='VALVE' | 'VOLUME_VALVE'` (+ `feed_pressure_Pa`, `feed_volume_m3`, `feed_temperature_K`,
    `feed_ref_inlet_Pa`, `valve_gamma`). Coeficientes das válvulas vêm do equilíbrio do deck (não ajustados).
  - Esquema temporal dos equipamentos = o do passo (Euler ou BDF2 com o mesmo γ); estado comprometido só após a
    aceitação; bloco `EQUIPv01` no restart; `equipment.csv` com balanço acoplado por fase (10⁻¹¹–10⁻¹⁵ kg).
  - `gas_flux_bound_speed='GAS'` (exige `gas_flux_positivity='LIMITED'`): β = max |u_g| no limite G ≤ β U2.
- **3625/FLUX resolvida:** o limite com a velocidade de onda (≈ c_l) drena a cauda de gás da base do riser por
  1 + β Δt/Δx ≈ 380 por passo e o resíduo FLUX resolve essa drenagem até o underflow (α = 10⁻²⁸⁹). Com `GAS`:
  FLUX desde t = 0 até 650 s, 5 ciclos, T = 72,79 s, balanço 6·10⁻¹¹ kg. **Não usar como padrão:** A/B na baseline
  isotérmica 78,46 contra 77,19 s, 1105 rejeições, 2× o tempo de parede.
- **DOE físico (D1–D4, parâmetros sintéticos, desde 414 s de `BCREF_E_N51`):** D1 77,19 s / 0,204 bar; separador
  (0,4/0,2 m³, τ_L 30 s) 50,77 / 0,117; alimentação (válvula a 4 bar) 77,44 / 0,204; ambos 50,91 / 0,118. O sinal
  do efeito do separador depende do controle de nível: τ_L 0 → 82,54 s / 0,296 bar (amplifica, mas fase de P_s
  oposta à medida); τ_L 10/30/120 s → 61,9 / 50,8 / 47,2 s; V 0,1 m³ suprime o SS1; válvula a 8 bar ≡ vazão
  constante. Nenhum conjunto reproduz período, amplitude e fases do experimento (85,6 s, 0,51 bar, P_s cai no
  blowdown, Q_g +60 % antes do mínimo de P_b). **Próximo passo físico:** descrição do separador/linha de gás de
  Cranfield (Montgomery 2002, handle 1826/3965, download recusado ao agente) e, se houver, controle de pressão PI
  com ganhos da fonte.
- **Convergência (Burr, contornos constantes):** temporal N51 Euler 76,430 / 77,187 / 77,562 / 77,738 (Richardson
  77,89); BDF2 + RESTART 77,702 / 77,905 / 77,969 / 77,957. Malha Δt 0,0625: Roe 77,187 / 77,581 / 77,865; BDF2/Roe
  77,905 / 78,258 / 78,488; BDF2/MUSCL N101 78,729 / N201 78,744 (sem pico de vazio). **T∞ ≈ 78,8 ± 0,1 s**
  (EXPLORATORY, sem GCI). N401 e N101 Δt 0,03125 (`H2_F_N101_dt0.03125`, parou em 137 s) não executados.
- **Casos independentes (BBN Tabela 4):** PRIMS-F = modelo BBN a 4 % (T4C8 142,2 contra 137 s; T4C11 146,3 contra
  143 s); mesma lacuna experimental do SS1 (T +30 %, ΔP × 0,3).
- **Chexal em contracorrente inclinada:** a recuperação pclv não é inversível (3 raízes, c_k até 1,6·10⁻⁶); sem
  dados de 52 mm (único conjunto inclinado: 19 mm). BLOCKED com demonstração.
- **Armadilhas:** restart sem bloco de equipamento inicia os equipamentos no equilíbrio (BDF2: recursão do balanço
  inicializada com o incremento do riser — `r24b` tinha 1,3·10⁻³ kg de deslocamento contábil); `initial_u_file`
  recusa U2 = 0 exato (estados com células líquidas do SUBCELL não podem ser congelados para varredura);
  `pkill -f PAT` num guarda cujo argumento contém PAT mata o próprio guarda (só matar executáveis de solver);
  `rejected_to_u.py` não lê expoente de 3 dígitos (usar `r24_rej_to_u.py`); `r23_cycles.py` conta mínimos
  secundários duas vezes nos casos da Tabela 4 (usar o período da física R22); `wsl -- bash -c '... $VAR'` continua
  comendo variáveis: só scripts; `test_junction_seal` excede 180 s com a máquina carregada (`--timeout 1500`).
- **Regressões:** 39/39 Fortran (novo `test_equipment_lumped`, 1605 verificações, BE ordem 0,993, BDF2 2,012);
  pytest 123 + 22 (integração do preflight com `prims_f_r24_final`); padrão bit a bit; opções R13–R23 bit a bit;
  `R18_SS1_BASELINE`; restart Euler/BDF2; livro-razão 4,2·10⁻¹² kg; final em `evidence/r24/regression/`.
- **Operação:** limite de 4 corridas por lançadores com trava compartilhada (`slot3.sh`), teto publicado pelo guarda
  (`guard24d.sh`: `MAXRUN` 4/2/0 por orçamento com pico do pagefile e pior taxa). Quatro surtos externos de carga
  comprometida do Windows (08:33, 09:26, 11:29, 13:37; pagefile até 23,7 GB); duas paradas preventivas
  bem-sucedidas (`RES/r24/incidents/`). Backup em `artifacts/primsf-r24-20261127/backup` (bundle restaurado e
  conferido); ≈ 11 GB de CSV brutos sem cópia fora do VHDX. C: com ≈ 7 GB livres no fechamento.
- **Não resolvido:** 3621/`RESERVOIR`; Jacobianos em quádrupla (célula 64/U3); projetores até 10⁻³⁰ com `GAS`;
  N401; ordem espacial assintótica; DOE contorno × fechamento; mapas de estabilidade; τ_L 5 s com 0,2 m³.

## Atualização: história do BDF2 nos remapeamentos, Jacobiano do limitador, contornos experimentais do SS1, 26/11/2026 (rodada 23)

Relatório: [PRIMSF_R23_BDF2_ROBUSTNESS_BLOWDOWN_BOUNDARY_VALIDATION.md](PRIMSF_R23_BDF2_ROBUSTNESS_BLOWDOWN_BOUNDARY_VALIDATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits `2bc3714` (opções,
testes, regressão do livro-razão), `33bece6` (valores tabelados antes do diagnóstico inicial) e o commit de
relatório/evidências que segue. Binário final `prims_f_r23_final` = `r23f` (28cee12a…, recompilado do HEAD:
idêntico); `r23e` ≡ `2bc3714` (f1b5a918…).

- **Opções novas (opt-in, fora da assinatura do restart):**
  - `bdf2_remap_history='RESTART'`: remapeamento conservativo = evento, passo seguinte em Euler. Remove o pico de
    vazio do BDF2 atrás da frente do riser (N101: α_B 0,35 → 0,054; BDF2/MUSCL 0,52 → 0,051) e a falha 9621
    (BDF2 Δt 0,015625: controle sem a opção para em 25,33 s com 9621; com ela, 130 s). `SHIFT` foi refutado e
    removido. **Use RESTART sempre que combinar BDF2 com remapeamentos** (frentes, `riser_head_exit='REMAP'`).
  - `gas_flux_jacobian='EXACT'`: derivada do limite de positividade ativo (o legado `PSI` omite ∂ψ; erro 1,0).
  - `gas_residual_scale='FLUX_FROZEN'`: escala FLUX congelada no iterado base para o teste de descida.
  - `newton_linear_scaling='EQUILIBRATED'`: solução (R_s J C_s) y = −R_s r; gás pela escala FLUX congelada.
  - `inlet_gas_table`, `separator_pressure_table` (tempo s; kg/s ou Pa abs; sem extrapolação: 9701/9702).
- **Fixture FLUX:** as três correções acima + `eigen_gas_row='STRUCTURED'` (R22) são todas necessárias:
  59,999 → 60,08 → 66,12 → 107,4 s (colapso de Δt sob ponte líquida: o LAPACK zera a linha gasosa de |A| com
  U2 ≤ 1e-18) → 130 s desde 100 s; desde t = 0 para em 66,57 s na face da junção (3625, classe da R19).
  STRUCTURED sozinho não muda nada (59,999 s).
- **Convergência (Burr, N51):** Euler 76,44 / 77,18 / 77,55 s (ordem 0,97, Richardson 77,94); BDF2 + RESTART
  77,710 / 77,898 / 77,950 s (ordem 1,85, Richardson 77,97). Malha (Δt 0,0625, Euler): Roe 77,18 / 77,58 / 77,87
  (ordem ≈ 0,5, não assintótica), MUSCL 78,01 / 78,08 / 78,17; MUSCL N101 Δt 0,03125: 78,47. T∞ ≈ 78,6–79,3 s
  (EXPLORATORY). N401 não executado.
- **Contornos experimentais (BBN 2010 Fig. 10 digitalizada, `r23_digitize_bbn_fig10.py`, `r23_bc_tables.py`):**
  DOE 2² desde 414 s de `BCREF_E_N51`. P_s imposto (0,11 bar p-p) aprofunda o blowdown (riser perde 39–41 % do
  líquido contra 19 %; P_b mín. 2,59–2,61 contra 2,60 exp.) mas pula um ciclo (sem concordância ciclo a ciclo);
  vazão de gás imposta alonga o ciclo para 84–88 s (exp. 80–84) e eleva a correlação a 0,70. EXPLORATORY: séries
  impostas são respostas do experimento. **Próximo passo físico:** capacitâncias do separador e da linha de gás
  (NOT_IMPLEMENTED), não ajuste de fechamento.
- **Regressões:** 38/38 Fortran (novos: `test_gas_flux_limiter_jacobian`, `test_structured_projectors`); pytest
  123 (`PYTHONPATH=scripts` é necessário para `tests/`) + 22 diagnósticos (a integração do preflight precisa de
  `PRIMS_BIN`/`PRIMS_BASE`); `baselines/check_remap_ledger_bdf2.sh` (FAIL com `a2a3150`, PASS desde `6bc0cc8`,
  restart através da saída bit a bit; `REUSE_CONT=` reaproveita a corrida contínua); final em `evidence/r23/regression/`.
- **Operação:** C: com ≈ 15 GiB livres; incidente de 26/11 15:51 (pico externo: pagefile + outra sessão) parou
  tudo pelo guarda de 5 GiB; depois paralelismo 2 e limiar de lançamento 14 GiB. `tr -d '\0'` no pipe do WSL
  bufferiza: monitores precisam de `grep --line-buffered` sem `tr`. `plot_temporal_pyvista.py` agora aceita o
  expoente de 3 dígitos sem E do Fortran; MP4 indisponível (sem ffmpeg).
- **Não resolvido:** 3625 na junção (FLUX desde t = 0); 3621/`RESERVOIR`; ordem espacial; célula 64/U3 e MUSCL
  em quádrupla; Chexal em contracorrente inclinada (BLOCKED, Eo 49 × 371); casos independentes e mapas.

## Atualização: EOS isotérmica de Burr, robustez BDF2/MUSCL, DOE 2³ e física do SS1, 26/11/2026 (rodada 22)

Relatório: [PRIMSF_R22_BURR_ISOTHERMAL_ROBUSTNESS_DOE23_SS1_VALIDATION.md](PRIMSF_R22_BURR_ISOTHERMAL_ROBUSTNESS_DOE23_SS1_VALIDATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits `a2a3150` (opções de
robustez, teste, linhas de base, ferramentas), `6bc0cc8` (remapeamento de saída com BDF2) e o commit de
relatório/evidências que segue. Binário final `prims_f_r22f` (e7022b44…); DOE A–H com `r22d` (caminho idêntico
bit a bit ao `r21e`); `prims_f_dbg22*`/`prims_f_fcj*` são só de diagnóstico.

- **Decisão do usuário:** a EOS isotérmica de Burr (`gas_eos='ISOTHERMAL'`, K = R T) é a referência para SS1/BBN;
  a EOS da dissertação (`BAROTROPIC`, 343 m/s) e os padrões ficam intactos. O código usa um único coeficiente
  `cfg%nCg`; 343² é a velocidade do som **isentrópica** usada como lei linear (nem isotérmica nem isentrópica).
- **Linhas de base** (`baselines/`): `R21_SS1_BASELINE`, `BURR_ISOTHERMAL_SS1_BASELINE` (+ `.json`),
  `R22_SS1_ROBUST`, `BURR_ISOTHERMAL_SS1_ROBUST`; lançador `run_baseline.sh NOME ID WALL [overrides]`. Estado
  inicial isotérmico: `fixtures/U_ISO_N51_dp250.txt` (nunca usar o barotrópico com a EOS de Burr: reverte a
  saída em 4 ms). `check_restart*.sh` aceitam `IC_FILE=`.
- **Deck × BBN 2010 (caso 2):** ṁ_g −1,0 %, Q_l +0,8 %, T 293,25 × 292,85 K, ρ_l 997 × 1000, μ_l 0,89 × 1,0 mPa s,
  D +0,07 %. Com os valores do BBN o período muda só +0,31 s. O estacionário isotérmico reproduz o do BBN.
- **Opções novas (todas opt-in, fora da assinatura do restart):**
  - `riser_head_exit='REMAP'`: o 3133 da N101 **não era refluxo**; era o fluxo de saída do passo em que a frente
    sai (traço líquido o passo inteiro). Remapeamento U := U_B na última célula, lançado no balanço; reinicia a
    história do BDF2 (sem isso o BDF2 criava 0,5 δ de massa).
  - `eigen_gas_row='STRUCTURED'`: componente gasosa dos autovetores acústicos pela linha do gás de A (LAPACK
    devolve ruído quando U2 ~ 1e-39): resolve 9623; arredondamento do fluxo gasoso de Roe ∝ U2 (referência de
    60 dígitos, `r22_eigen_reference.py`).
  - `riser_head_dissolve='NO_JUMP'` (inclui NO_LIQUID): φ ≤ −1 com s Δt < Δx ⇒ não há salto; resolve 6200 com Euler.
  - `front_split_start='ROBUST'`: partida da secante fora da lacuna de Froude de Bendiksen; resolve 6204.
  - `outlet_backflow='RESERVOIR'` + `outlet_reservoir_alpha` (EXPERIMENTAL): aceita a entrada em refluxo; o ciclo
    saída → refluxo → saída é **bloqueado pela junção** (3621). α do reservatório > 1/C₀ é recusado (133).
- **DOE 2³ (N51, Δt 0,0625 s, 800 s), 8/8 qualificados:** T = 71,69 / 72,97 / 72,50 / 73,62 (A–D, dissertação) e
  77,19 / 78,57 / 78,01 / 79,28 s (E–H, Burr). Efeitos: EOS +5,57, BDF2 +1,26, MUSCL +0,75 s; interações ≤ 0,07 s
  (abaixo da dispersão entre ciclos, 0,16 s). A–D reproduzidos bit a bit.
- **Convergência (Burr):** Euler N51 76,44 / 77,19 / 77,56 s (ordem 1,00; Richardson 77,94); BDF2 78,57 → 78,20
  (por cima; Δt 0,125 sem ciclo estabelecido; Δt 0,015625 para em 25,3 s, 9621). N101: Euler/Roe 77,59,
  Euler/MUSCL 78,06, BDF2/Roe 80,05, BDF2/MUSCL 80,20. **O BDF2 a Δt 0,0625 s não é convergido no tempo em N101**
  (a proximidade com os 80,4 s do BBN é fortuita): o vazio atrás da frente rastreada ao chegar ao topo é 0,05 com
  Euler e 0,33–0,56 com BDF2 em N101 (pico não monótono do BDF2, cresce com a malha a Δt fixo). T∞ (Burr) ≈ 78,8 s (envelope 78,6–79,0, não certificado);
  dissertação 73,2 ± 0,2 s mantida. Limitadores: ≤ 0,04 s entre minmod/van Leer/MC; van Leer mantido.
- **Física:** intervalo selado = V_g Δp/(K ṁ_g0) (V_g = 0,0696 m³ constante); a EOS de Burr soma 40 % em 1/K e
  tira 22 % de Δp ⇒ +4,5 s selado, +1,1 s em penetração + blowdown. ΔP é 95 % hidrostática: vazio médio do riser
  no mínimo 0,19–0,25 (PRIMS-F e BBN) contra ≈ 0,5 no experimento; origem (fechamento × entrada de gás e
  separador oscilantes do experimento, Fig. 10 do BBN) **não determinada**. α máx. e Fr máx. do ciclo estão na
  última célula do riser ~4 s depois do selo, não na frente. Sem refluxo na saída em nenhum caso.
- **Não resolvido:** `gas_residual_scale='FLUX'` falha em 60 s (derivada do limitador de positividade ausente
  no Jacobiano; **não** é arredondamento, ao contrário do registrado na R20); selo intermitente com BDF2 e Δt
  ≤ 0,015625 s; refluxo pela junção; ordem espacial (N201 não executado); coluna U3 da frente (diferença abaixo
  do erro da referência; causa do patamar NOT_VERIFIED); auditoria quádrupla MUSCL; P3.4; P3.5.
- **Pitfalls:** C: enche com o VHDX do WSL **e com o pagefile** (cache de páginas do WSL ao ler dezenas de GB):
  usar `RES/r22/guard_disk.sh`, no máximo 4 corridas, nunca compactar arquivos grandes durante campanha; o
  livro-razão do monitor só fecha com `REMAP` a partir do `r22f`; estado barotrópico + EOS isotérmica falha na
  partida; IDs de corridas mortas bloqueiam o preflight (apagar diretório, deck e manifesto); aspas em scripts
  gerados (`"restart_write='LAST'"`).
- **Próximos passos:** entrada de gás e pressão do separador variáveis no tempo (teste da amplitude); derivada
  do limitador; BDF2 em N101 com Δt 0,03125 s e N201 com Burr; junção com escoamento reverso.

## Atualização: BDF2 e MUSCL no solver, DOE de dissipação numérica, EOS de Burr, 25/11/2026 (rodada 21)

Relatório: [PRIMSF_R21_BDF2_MUSCL_NUMERICAL_DISSIPATION_SS1.md](PRIMSF_R21_BDF2_MUSCL_NUMERICAL_DISSIPATION_SS1.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits `e741697` (BDF2 + SUBCELL,
restart formato 3, baseline R20), `72f95ce` (MUSCL), `12686e8` (auditorias de Jacobiano em instantes/quádrupla,
status 6201/6202/6204, ferramentas, `check_restart_bdf2.sh`, `R20_SS1_BASELINE.json`) e o commit de relatório/evidências que segue
`12686e8`. Binário final `prims_f_r21h` (d624b6be…); campanhas com `prims_f_r21e` (4aa49936…). r21b e r21d não usar.

- **BDF2 com SUBCELL** (`time_scheme='BDF2'` + `bdf2_admissibility='HISTORY'`): malha fixa ⇒ GCL trivial, história
  conservativa; recuo para Euler quando (1+g)U^n − gU^{n−1} < 0 (log `bdf2_history.csv`). Ordem 2 em G1/G2 (Cauchy
  4,0), G3 (cruzamentos da frente do riser) sem ordem identificável. Restart formato 3 com histórico, bit a bit.
- **MUSCL** (`spatial_reconstruction='MUSCL'`, `muscl_limiter` MINMOD/VANLEER/MC): conservativas, incrementos em
  razão (positivo em ponto flutuante), Jacobiano exato pentadiagonal (KL=KU=8). Faces da junção/frentes em 1ª
  ordem; unilateral só nos contornos (junto à junção estagnou o Newton). Não bem balanceado no contorno (transiente).
- **DOE 2² N51, Δt 0,0625, 800 s**: 8 ciclos estabelecidos em A/B/C/D. Período 71,69/72,97/72,50/73,61 s;
  E_t = +1,20 s, E_h = +0,73 s, E_th = −0,08 s (aditivos). Refino: Euler ordem 1,16 (Richardson 72,32 s); BDF2 converge
  por cima; MUSCL N51→N101 +0,03 s (1ª ordem +0,39 s). T∞ ≈ 73,2 ± 0,2 s: erro da linha de base ≈ −1,5 s.
- **Jacobiano (P0.5)**: colunas da junção e da frente do riser corretas (diferença ∝ 1/h é ruído da referência);
  MUSCL correto (passo maior que ΔU entre células atravessa o limitador); U2 evanescente correto em precisão
  quádrupla (≤ 5,3e-13; `r21_quad_build.sh`, `wp = real128`).
- **Burr**: linha de base usa gás barotrópico C_g = 343 m/s (ρ_g 28,5 % menor que o isotérmico de Burr); junção T1
  conservativa (|Δp| ≤ 356 Pa ≠ continuidade de p de Burr). Com `gas_eos='ISOTHERMAL'` (Burr): 77,19 s, 0,203 bar,
  2,68 m (+5,5 s; perto do modelo BBN2010 80,4/0,22/2,92). Linha de base não alterada: decisão do usuário.
- **Limites de robustez com baixa dissipação**: BDF2 Δt 0,125 → 9623 (ponte líquida φ = 8,9e-5, 1623); BDF2 Δt
  0,015625 → 6200 (selo intermitente); N101 BDF2 → 3133 (refluxo na saída após blowdown); N101 BDF2+MUSCL → 6204
  (frente do riser sem decomposição na célula 93).
- **Pitfalls**: ID de corrida > 32 caracteres ⇒ preflight aborta (regime truncado); nunca editar um script bash em
  execução (lê incrementalmente); build quádrupla recusa palavra baixa DELTA (`r21_u_to_quad.py`); `job20.sh` não
  sobrepõe opção congelada.
- **Próximos passos**: contorno de saída em refluxo; frente do riser sem decomposição; decisão sobre a EOS da linha
  de base; N101 com BDF2/MUSCL; limitadores no ciclo estabelecido; fluxo de gás ∝ U2.

## Atualização: restart nativo com frentes, saída e dissolução da frente do riser, balanço global, 25/11/2026 (rodada 20)

Relatório: [PRIMSF_R20_SUBCELL_RESTART_BDF2_MUSCL_SS1_QUALIFICATION.md](PRIMSF_R20_SUBCELL_RESTART_BDF2_MUSCL_SS1_QUALIFICATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits `9e90fc6` (baseline R19),
`fc62d70` (restart), `ba87e19` (TRACE + balanço global), `da2ea78` (dissolução + ponto fixo), `4ed2005`/`405e982`
(regressão do restart), `10b4a48` (auditoria de Jacobiano, LIMITED_UP, FLUX), `8bbeac2` (JF de Nemoto) e os de
ferramentas/evidências/documentos. Binário final `prims_f_r20g` (658e9a2b…). r20b tinha E/S recursiva: não usar.

- **Baseline R19 congelado**: `baselines/R19_SS1_BASELINE.json` (+ `.overrides`, mesmo conjunto da R18). As N401 da
  R18 (r18g, sem RH) e da R19 (r19b, com RH) são campanhas diferentes.
- **Restart nativo** (`restart_write='LAST'|'ALL'`, `restart_file=`; formato v2 com checksum do arquivo, v1 lido):
  12 reinícios bit a bit em pontos críticos; recusa malha/opções/arquivo truncado ou corrompido; BDF2 recusado.
  Regressão: `baselines/check_restart.sh`. Use restart files como fixtures curtas (ex.: `r20/runs/GBC_N51/
  restart_step*.dat`, `F6200_CONT/restart_step596.dat`, `F9623_CONT/restart_step6822.dat`).
- **Frente retida no topo** era artefato do contorno (média da célula na saída). `riser_head_outlet='TRACE'`
  (opt-in) resolve: 10–14 s → 0,2 s. **Não muda período, amplitude, α máx., Fr máx.**
- **6200**: frente fraca entra em células já com gás; após o cruzamento φ ≤ 0 ⇒ não existe salto (α_B | líquido).
  `riser_head_dissolve='NO_LIQUID'` (opt-in) para de rastrear sem mudar U. N51/Δt 0,0625 completa 500 s.
- **1623/9623 da N401**: `riser_head_start='FIXED_POINT'` (opt-in) resolve α_R*(a)=a (raiz 0,3154). Raízes
  tangentes não detectadas.
- **Balanço global** `global_balance=.true.`: ≤1,6e-13 kg, ≤4e-15 kg, ≤1,2e-10 kg m/s por passo, incluindo
  remapeamento/topologia/saída. Use-o, não `momentum_ledger.csv`, para conservação.
- **Jacobiano** (`PRIMS_JAC_AUDIT_OUT=`): 2286/2289 colunas consistentes; colunas de gás evanescente (U2~1e-21)
  não verificáveis em dupla precisão; complex-step não aplicável (resíduo não analítico).
- **LIMITED_UP** (assintótico nas faces limitadas) e **gas_residual_scale='FLUX'** (resolve o balanço local, mas
  Newton falha em 61,23 s no piso de arredondamento do fluxo gasoso de Roe ~3e-20): EXPLORATORY.
- **Recessão da frente do riser BLOQUEADA**: subir a pressão do separador inverte a saída → `BC_DATA_REQUIRED`.
- **Convergência**: ordem temporal ≈1 (N51 1,00; N101 0,93); envelope T∞ ∈ [72,9; 74,1] s, ordem espacial não
  identificável. Usar Δt efetivo, nunca Δt máx.
- **Nemoto JF**: lido sem definição (aviso do gfortran; varia com o modelo de memória). Referência determinística
  que reproduz as figuras: `JF=0`.
- **Não implementado**: BDF2+SUBCELL, restart BDF2, MUSCL, casos independentes, mapas de estabilidade. Suíte
  completa de regressão não reexecutada com r20g.
- **Próximos passos**: BDF2+SUBCELL com histórico no restart; MUSCL; contorno de saída com refluxo; fluxo gasoso
  com arredondamento ∝ U2; N401 em mais Δt; suíte completa.

## Atualização: qualificação numérica do ciclo SS1, linha de base congelada, referência de Nemoto, 25/11/2026 (rodada 19)

Relatório: [PRIMSF_R19_SS1_NUMERICAL_CONVERGENCE_PHYSICAL_VALIDATION.md](PRIMSF_R19_SS1_NUMERICAL_CONVERGENCE_PHYSICAL_VALIDATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits `712e3ba` (linha de base +
diagnósticos; fonte do binário da campanha r19b `e0e1ac1e…`), `adfcf68` e `b1c40c8` (teste do limitador +
diagnósticos; binário final r19c `5d7cefbd…`), `629569e` (referência Nemoto), `9911bc5` (regressão da linha de base) e
os commits de ferramentas/evidências/documentos que seguem. O relatório é montado por
`r19_report_tables.py` a partir de `evidence/r19/report_template.md` e dos JSON de análise.

- **Linha de base `R18_SS1_BASELINE`** (`baselines/R18_SS1_BASELINE.overrides`): SUBCELL + R-H completo + fluxo
  `LIMITED` + `EXPONENTIAL` + `FORWARD` + `PRESSURE` + `HEAD`. Lançar com `baselines/run_r18_baseline.sh`; regressão
  bit a bit de 130 s com `baselines/check_r18_baseline.sh`. As corridas `N51_HEAD` e `N51_HEAD_RH` da rodada 18 são
  reproduzidas bit a bit.
- **N401 da rodada 18: causa da parada demonstrada.** O palpite fixo α_B = 0,1 da frente do riser não resolvia a face
  de junção no passo 6921 (245,52 s; status 1623 → 9623). A criação da frente agora tenta candidatos (o 0,1 é mantido
  quando funciona) e registra em `riser_head_guess.csv`. Aquela corrida tinha zero ciclos estabelecidos.
- **`run_status.txt`**: contadores das opções R17/R18 escritos com qualquer integrador; com r19c também resíduo de
  momento do passo convergido, resíduo gasoso por faixa de U2 e defeito dos remapeamentos. Ler CSV com expoentes de
  três dígitos sem a letra (`6.88-112`): usar `num()` das ferramentas `r19_*.py`.
- **Limitador de positividade (delimitado, não incondicional).** Cota a priori m^{n+1} ≥ (m^n + r)/(1+ν) em células
  internas do riser; não cobre junção, contornos, célula da frente nem existência/convergência. Quando a cota atua o
  gás sai a β ≈ c_l, não a u_g (limite assintótico não satisfeito). A linha gasosa do Jacobiano não leva dψ/dU.
  Abaixo de ~1e-22 kg/m³ o fluxo gasoso de Roe é arredondamento. Teste: `tests/test_gas_flux_limiter.f90`.
- **Balanço local de gás não é resolvido abaixo de 1e-13 kg/m³** (norma escalada por max(U2, 1e-7)); erro absoluto
  ≤ 5e-19 kg por célula e passo. A massa gasosa mínima chega a 1e-150 kg/m³: risco de subfluxo não excluído.
- **Isolamento das correções:** `FORWARD` necessária (sem ela 3090 em 91 s); `EXPONENTIAL` necessária para o passo
  (sem ela Δt ~ 0,005 s); **`PRESSURE` redundante em N51 e N101** com a frente do riser (não retirada; N201/N401 não
  auditadas). `junction_h4_start='EXPAND'`: 0 acionamentos na linha de base N51 e na corrida N401 da R18 (não atua
  na falha de 245,52 s); candidata a remoção, não removida.
- **Frentes:** RH líquido 2e-13, gás 0, momento 5e-7 Pa; remapeamento conservativo a 1e-15; momento do passo
  convergido 2e-7 Pa. O `momentum_ledger.csv` é recalculado depois da atualização das frentes e mostra valores
  grandes que não são defeitos. Frente de penetração = salto de uma célula a u_g (contato). λ₂ − u_g medido coincide
  com a Eq. (104) de Evje & Flåtten (2007) (0–0,7 %): o campo de vazio **não** é LD com líquido compressível.
- **Refinamento:** período 71,0 s (N51, Δt 0,125) → 72,7 s (N201, Δt 0,03125); Richardson espacial em Δt 0,03125:
  ordem 0,81, 73,0 s. "Mesmo Δt máx." não é "mesmo Δt" nas malhas finas (rejeições). Convergência conjunta não
  demonstrada. Ciclo-limite qualificado (≥ 5 ciclos estabelecidos consecutivos) em N51/N101/N201 com Δt 0,03125
  (8 ciclos cada; em N51 o retorno de Poincaré contrai ~0,2 por ciclo até 5e-9) e em N101/Δt 0,125; N51/Δt 0,125 não
  (dispersão de ±0,1 s por quantização dos eventos); N401 com 2 ciclos.
- **Falhas/anomalias abertas:** `B19_N51_dt0.0625` para em 36,47 s com 6200 (frente de gás fraca, α_B = 0,0028,
  hipersensível à compressibilidade); em N51/N101 com Δt 0,03125 a frente fica retida na última célula do riser
  durante o blowdown (fração líquida 0,4–2 %), efeito não isolado.
- **Nemoto (2008):** `validation/reference/nemoto2008/`. As curvas de Chexal das Figuras 6–11 só são reproduzidas com
  a rotina como impressa (`JF` nunca atribuído ⇒ j_l = 0 na correlação). `module_chexal_1992` = rotina da tese em
  2495 pares (|ΔC0| ≤ 3e-6). Contracorrente inclinada com a ponderação da tese: 0–4 raízes; **BLOCKED**.
- **Não fazer:** citar positividade incondicional; citar convergência de malha do período; usar `momentum_ledger.csv`
  como medida de conservação com frentes ativas; retirar `PRESSURE` da linha de base sem auditar N201/N401;
  reiniciar corridas com frente ativa (o checkpoint não guarda o estado das frentes); usar a rotina de Chexal da
  tese de Nemoto como referência da correlação.
- **Próximos passos:** estado das frentes no checkpoint (destrava reinício, BDF2 + SUBCELL e Jacobianos em alta
  precisão nos fixtures); critério para não rastrear frentes fracas; saída da frente pela última célula; N401 em
  mais níveis de Δt; investigação constitutiva da diferença para o experimento (vazio máximo no riser 0,33,
  amplitude ≈ metade); MUSCL e validação com casos independentes só depois desses portões.

## Atualização: R-H completo, fluxo de gás com positividade, frente de penetração no riser — primeiro ciclo SS1, 25/11/2026 (rodada 18)

Relatório: [PRIMSF_R18_FULL_RH_POSITIVITY_RISER_FRONT_SS1_CYCLE.md](PRIMSF_R18_FULL_RH_POSITIVITY_RISER_FRONT_SS1_CYCLE.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits `b551060` (checkpoint de
código), d601469 (frente de penetração e busca H4), d7f90cf (relatório e evidência), (o commit seguinte a d7f90cf) desta entrada. Binário final
`ec1049bf…` (`prims_f_r18_final`).

- **Primeiro ciclo-limite de SS1** (riser Bendiksen, oleoduto estratificado, Euler implícito). Conjunto de opções:
  `junction_front='SUBCELL'`, `gas_flux_positivity='LIMITED'`, `newton_gas_update='EXPONENTIAL'`,
  `boundary_jacobian_u2='FORWARD'`, `junction_seal_ijac_u2='PRESSURE'`, e `riser_front='HEAD'` nas malhas finas.
  N51: período 70,9 s, x máx. 3,23 m, ΔP 0,26 bar; N101: 71,4 s, 3,33 m. Experimento 85,6 s / 0,51 bar; modelo
  publicado 80,4 s / 0,22 bar / 2,92 m. **Nada ajustado; a diferença não foi investigada.**
- **`front_momentum_jump='RANKINE_HUGONIOT'`**: trecho líquido da célula de frente com o salto de pressão dinâmica;
  resíduo de momento 250–550 Pa → 3e-7 Pa; efeito de 0,02 s no período. O padrão segue pressão única (rodada 17 bit a bit).
- **`gas_flux_positivity`** (`PROBE`, `LIMITED`): fluxo de gás limitado ao intervalo da célula doadora
  −βU2_R ≤ F2 ≤ βU2_L, combinação convexa Roe/upwind com o maior peso de Roe admissível. Conservativo; Euler
  implícito mantém U2 ≥ 0 para qualquer Δt. Atua só na cauda evanescente da base do riser.
- **Falhas de fase evanescente achadas em sequência:** regra dos 90 % do Newton (→ `EXPONENTIAL`); Jacobiano do
  contorno de saída, 3090 (→ `FORWARD`); Jacobiano da junção em U2 do riser (→ `PRESSURE`, já existente).
- **Cauda de gás no riser:** campo linearmente degenerado com Bendiksen (N₂ ~ 1e-7; Bhagwat não, N₂ até −0,3), mas a
  cauda do SS1 é uma **rampa contínua**, não um salto. Rastreá-la como frente falha 0,3 s após o selo; não entrou no
  código (patch e corridas `FT18_*` guardados em `evidence/r18/attempt_tail_tracking`).
- **`riser_front='HEAD'`**: frente de penetração do gás rastreada no riser (salto real 0 → 0,053). Dá robustez à
  reabertura: sem ela a busca H4 da junção parte de α ~ 1e-22 e falha na 2ª reabertura em N101/N201 (9623).
  `junction_h4_start='EXPAND'` não resolveu isso; fica desligada.
- **Evje & Flåtten (2007) não foi lido** (403/502). Flåtten & Munkejord (2006) lido (Jacobiano Eq. 45; Apêndice A).
- **Defeito conhecido:** contadores `front_*`, `gas_flux_*`, `riser_head_*` de `run_status.txt` só são escritos com
  BDF2 (bloco errado); usar os CSV. Corrigir com novo binário e regressão.
- **Não fazer:** citar o ciclo como validado; rastrear a cauda como frente nítida; usar só o fluxo limitado em malhas
  finas; trocar o padrão de `SUBCELL` para o salto R-H sem refazer as regressões da rodada 17.
- **Próximos passos:** investigar a diferença de período (fechamentos do riser e do oleoduto, volume de gás a
  montante, Δt); BDF2 com `SUBCELL`; Chexal (recusa 1071); terminar/analisar N201 e N401 se ainda em execução.
  Contracorrente inclinada segue como frente independente, sem alteração.

## Atualização: frente líquida nítida no oleoduto (subcelular, ALE localizado), 24/11/2026 (rodada 17)

Relatório: [PRIMSF_R17_SUBCELL_LIQUID_FRONT_ALE.md](PRIMSF_R17_SUBCELL_LIQUID_FRONT_ALE.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits 74a311a (código e teste) e c21566d
(relatório e evidência). Binário final `027df64c…` (`prims_f_r17_final`).

- **Nova opção, desligada por padrão:** `junction_front='SUBCELL'`. A célula do oleoduto que contém a frente é
  reconstruída como trecho estratificado (α_S da vizinha a montante, defasado, mais deslocamento fixado na entrada) e
  trecho líquido; ṡ = u_g do trecho estratificado; fluxos relativos F − ṡU contínuos. Células a jusante são líquido
  puro (fechamento id 8, U2 = 0 exato). Junção com lado líquido: `t1s_liquid_left`. Cruzamento de face = remapeamento
  conservativo no estado aceito. Saída `front.csv`. Reinício: `front_init_cell`, `front_init_offset`.
- **Qualificado:** formação, propagação, cruzamento para montante e para jusante, recuo, desaparecimento com
  reabertura em H4. Massa 6e-13 kg; gás na junção exatamente zero com frente; x contra ∫ṡ dt 6,6 mm em 2,06 m; contra
  o balanço de líquido de Baliño 21 mm; Lax sempre positivo. Padrão byte-idêntico; opções 10–13 bit a bit.
- **SS1 N51 (riser Bendiksen):** selo 51,557 s; cruza a face em 57,43 s; para em 61,29 s com a frente a 2,06 m.
  **Sem ciclo.** Causa: gás zerando na base do riser (célula 54: 2e-26 contra 1,5e-16 na 55); o fluxo de Roe entre
  células perde positividade. É o P1.4 pendente. Igual com `PICARD`; igual em oleoduto grosso.
- **Aproximações:** pressão única na célula de frente (salto dinâmico de 250–550 Pa não carregado); α_S defasado;
  um cruzamento por passo; sem BDF2.
- **Defeitos achados e corrigidos na rodada:** contaminação de α_S pela face interna (estágio 1); raiz errada da EOS
  com U2 < 0 (achada pelo teste unitário); frente contada duas vezes na junção (H7 a partir de U_S).
- **Não fazer:** tratar `SUBCELL` como solução do SS1; usar H7 com a frente rastreada na última célula (dupla
  contagem); zerar gás do riser por limiar.
- **Próximo passo (precisa de autorização):** cauda de gás e frente de penetração rastreadas no riser, ou fluxo com
  positividade para fase evanescente. Contracorrente inclinada segue como frente independente, sem alteração.

## Atualização: seleção dinâmica de fechamento e frente líquida móvel, 24/11/2026 (rodada 16)

Relatório: [PRIMSF_R16_DYNAMIC_BURR_MOVING_LIQUID_FRONT_SS1.md](PRIMSF_R16_DYNAMIC_BURR_MOVING_LIQUID_FRONT_SS1.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits 2d8c543 (código e teste) e a5ff4dd
(relatório e evidência). Binário final `147984da…` (`prims_f_r16_final`).

- **Nova opção, desligada por padrão:** `closure_selection='DYNAMIC_BURR'`. Cada célula do oleoduto usa o fechamento
  estratificado enquanto o candidato estratificado do seu estado conservado existe e é estável; senão usa
  `closure_pipe_drift` (padrão 3, Bhagwat). `burr_criterion`: `TAITEL_DUKLER` (padrão), `BURR53`, `PRINTED`. Os regimes são
  reavaliados no estado convergido e o passo é repetido até ficarem consistentes (`regime_max_updates`). Saída: `regime.csv`.
  U nunca é alterado numa troca. Padrão byte-idêntico; opções das rodadas 10–13 bit a bit.
- **Critério:** três variantes nas fontes. Em α = 0,0746: `PRINTED` (ρ_l, S_l) 0,0143 m/s; `BURR53` (ρ_g, S_l) 0,330;
  `TAITEL_DUKLER` (ρ_g, S_i) 0,627. Fatores exatos √(ρ_l/ρ_g) = 23,09 e √(S_l/S_i). **Correção à rodada 15:** o 0,63 era
  Taitel–Dukler, não Eqs. (53)–(54). A forma adimensional do pedido é a `PRINTED`.
- **Documento de Burr:** o PDF com a numeração (20)/(61) não está na máquina; existe a fonte LaTeX
  `multiPhaseFlow/figs/sistema_oleoduto_riser.txt` (sha `c7a03883…`), com erros de transcrição (α(γ) com sen(πγ); critério
  sem unidade de velocidade).
- **Resultado principal (negativo):** com a seleção dinâmica o fixture de 56,8 s passa e o SS1 com riser Bendiksen roda
  250–400 s sem parada, **mas sem intermitência**. O selo de 51,6 s dura 2,2–3,4 s; depois o gás atravessa a zona não
  estratificada (u_g = C0 j + V_gj > 0) e o sistema amortece para um regime permanente com 4,5 m de oleoduto em deriva
  (4,50 m em N51; 4,55 m em N101). Com Bendiksen no oleoduto a zona toma o oleoduto inteiro. Com `PRINTED` não há selo.
  Conservação 2e-11 kg.
- **Chexal + dinâmico:** nunca aciona (a frente não se move); trajetória igual linha a linha à fixa; 1071 em 64,494 s.
- **Não feito:** testes isolados de frente com resíduos RH, Hugoniot/Liu, N201/N401, P1.3, P1.4 (Newton e reinício do BDF2),
  MP4. Funções legadas de `module_flow_regime` (`alphap_from_h`, `h_from_alphap`, `criteria_stab_flow`) não auditadas.
- **Não fazer:** tratar `DYNAMIC_BURR` como solução do SS1; usar `PRINTED` (torna o estacionário não estratificado); remover a
  guarda 1071; relaxar o teste de Lax.
- **Próximo passo:** frente nítida dentro do oleoduto (célula mista = trecho estratificado + trecho só líquido, fluxo de gás
  nulo a jusante; frente H7 passa para a face seguinte quando a célula enche). Decidir antes com o autor do modelo se a regra
  de troca de regime do texto deve valer para a célula que contém a frente.

## Atualização: Chexal em toda a faixa publicada e transmissão conservativa unificada, 24/11/2026 (rodada 15)

Relatório: [PRIMSF_R15_CHEXAL_FULL_RANGE_UNIFIED_DRIFT_FLUX_QUALIFICATION.md](PRIMSF_R15_CHEXAL_FULL_RANGE_UNIFIED_DRIFT_FLUX_QUALIFICATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commit bf53949 (ferramentas, evidência, relatório).
**Nenhum arquivo de `scr/` mudou**: o binário do HEAD é o da rodada 14 (`ea3fddf7…`). Nenhuma corrida do solver foi lançada.

- **P0.1 PASS.** `module_chexal_1992` confere com o artigo de 1992 a 3,8e-16 (18 536 estados) e com a listagem EPRI-PCLV de
  Nemoto (2008, Ap. C) a 9,8e-15 fora de dois conjuntos de fronteira (j_g = 0 exato; j_l = 0 com j_g < 0). Não falta ramo
  publicado aplicável a ar–água. Ferramentas: `chexal_ref.py`, `chexal_probe.f90`, `chexal_reference_compare.py`.
- **P0.2 PASS.** A recusa 1071 ocorre exatamente em u_l = 0 (célula 94 de N51, 16,9° da vertical, α = 0,4296, j = 0,445 m/s).
  Origem: restrição do artigo (contracorrente só vertical, p. 262) aplicada pela guarda do módulo. Fixture:
  `r14/runs/A14_C2_CPL_N51` (`chexal_reversal.py`).
- **A continuação do código EPRI não serve:** C3 vale 2 em j_l = 0 (Eq. 3-34) e ~1 para j_l < 0 (Eq. 3-36); a transição
  ocupa |j_l| < 1e-3 m/s. 56 % da faixa de U3 abaixo da reversão fica em |u_l| < 2e-4 m/s e há três raízes logo acima. O
  mesmo vale no tubo vertical.
- **P0.3 BLOCKED: `CHEXAL_FULL_RANGE` não foi criado** (não há ramo original ausente; não dar esse nome a extrapolação).
- **P0.4 PASS no cocorrente ascendente:** fórmula de dH/dj conferida a 2e-19; raiz única (mínimo de (dH/dj)/rho_l = 0,172);
  gás puro recuperado em α → 1; 40 de 40 estados hiperbólicos. **Quina em α = 0,733** (L = 1): λ2 salta de 4,72 para 2,82 m/s.
- **P0.5:** coeficientes médios de Nemoto mudam pouco o estacionário (−75 Pa na base) e muito o transiente (C0 local de 0,37
  a 1,18; u_g muda até 0,40 m/s). Não eliminam a reversão. Só diagnóstico; nada no solver.
- **P1.1 — correção da rodada 14:** a falha do Bendiksen em 56,8 s **não** é uma configuração transônica ausente. É a frente
  de acumulação saindo da face e alagando a última célula do oleoduto: comprimento alagado igual em N51 e N101 no mesmo
  instante (0,49 m aos 3 s); as duas recusam com a célula 87 % cheia; o "s = −4,9 m/s" é u_g do fechamento estratificado
  avaliado na média da célula (pelo balanço a frente anda a 0,65 m/s). Baliño et al. (2010) dão x_max = 2,92 m neste caso.
- **Referências:** Bendiksen conferido no PDF de Baliño et al. (2010), Eqs. 32–36: PASS. A listagem original (Nemoto, Ap. B)
  **interpola entre Fr = 3,495 e 3,505**; o salto é da forma impressa. SS1 = caso 2 da Tabela 3 de 2010 (85,6 s; 0,51 bar;
  modelo publicado 80,4 s e 0,22 bar). As vazões de gás dos casos A–E de Nemoto são ~3x as de 2010 (inferência das tabelas).
- **Invalidado:** `r13/p03/OP_STALL_h1e-7.csv` e `OP_STALL_h1e-5.csv` (`evidence/r15/invalidated_r13.json`).
- **Não feito:** P1.2 (só projeto), P1.3, P1.4 (Newton com fase evanescente; reinício do BDF2), P2 (nenhuma campanha),
  curvas de Hugoniot do P1.1, animações.
- **Não fazer:** derivar uma "H8" na face; relaxar o teste de Lax; usar a continuação EPRI em contracorrente inclinada;
  tratar a média de Nemoto como correlação local; usar as vazões de gás de Nemoto (2008) nos casos A–E.
- **Próximo passo:** troca de regime por célula no oleoduto pela Eq. (15) de Burr (estratificado → deriva), opcional e
  experimental, para a frente andar pela malha; qualificar com `p05/U_ben_fail_old.txt`. Pendências: velocidade de qualquer
  sinal no detector, as duas formas da Eq. (15), face interna entre fechamentos diferentes, regra de retorno.

## Atualização: Bendiksen, junção genérica T1/H4/H7 e ciclos SS1, 24/11/2026 (rodada 14)

Relatório: [PRIMSF_R14_BENDIKSEN_GENERIC_JUNCTION_SS1_QUALIFICATION.md](PRIMSF_R14_BENDIKSEN_GENERIC_JUNCTION_SS1_QUALIFICATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Evidência em `RES/r14` e `evidence/r14`.
Commits `39ba635` (diagnósticos e ferramentas) e `0302f2c` (relatório e evidência). Binário final `ea3fddf7…`.

- **Nada mudou na física nem na numérica.** Só diagnósticos de escrita: `PRIMS_SEAL_WAVE_OUT` (cada recusa 1621
  da face selada), `PRIMS_SEAL_LAX_OUT` (margem de Lax da frente H7 por passo) e `bdf2_steps.csv` (método de
  cada passo do BDF2 e o motivo do Euler). Default e as 11 opções das rodadas 10–13 bit a bit iguais.
- **P0.1 PASS:** o binário final da rodada 13 (`545a4e73…`) é reconstruído bit a bit do commit `358c2de`. Os 87
  manifestos: 26 `VALID`, 41 `EQUIVALENT`, 14 `REPRODUCED`, 6 `INVALID` (as `T2_*`, BDF2 puro, já substituídas
  pelas `T3_*`), 0 `NOT_VERIFIED`. Lacuna registrada: `OP_STALL_h1e-7/-5` usaram o binário r13d com o manifesto
  de `OP_STALL`. Ferramenta: `binary_audit.py`.
- **P0.2:** a implementação do Bendiksen (`closure_riser=2`) coincide com BBN2010 eqs. 32–36 **como transcritas
  no projeto**. Os PDFs de BBN2010 e de Bendiksen (1984) não estão na máquina (download HTTP 502): conferência
  direta **NOT_VERIFIED**. O documento Burr só dá a forma genérica do *drift-flux*.
- **P0.3 PASS (40 dígitos, `bendiksen_limits.py`):**
  - α → 0⁺ regular: u_g e λ₂ → C_d j + U_d; campo da curva cinemática regular.
  - λ₂ ≈ u_g em todo o domínio (campo cinemático quase linearmente degenerado; com Chexal não é).
  - **α → 1⁻ não existe:** singular em α_c = 1/[C_d(1 − ρ_g/ρ_l)] ≈ 0,84. Risco para a expulsão do gás num ciclo.
  - **Fr = 3,5 é um salto** (u_g −2,9 %); uma faixa de U₃ (0,45 % a 10 % de largura) não tem ramo consistente.
    Recusa legítima; o SS1 não chega lá (Fr máx. 1,29).
- **P0.4:** a junção já é genérica (tudo passa por `t1_flux`/`t1_eig` com o id do fechamento de cada lado). A
  única dependência explícita do Chexal é a guarda de qualificação em `main.f90`, **mantida**. Duas regiões sem
  configuração de onda: (A) alagamento do fim do oleoduto, λ₂(U_L1) → s na frente H7; (B) descida no riser com
  λ₂ ≤ 0 (Bendiksen: j ≤ −U_d/C_d ≈ −0,30 a −0,38 m/s).
- **P0.5 — a falha do Bendiksen em 56,8 s é a região A:** a frente H7 perde a condição de Lax. A margem
  λ₂(U_L1) − s cai de 1,63 m/s a ~1e-8 m/s em 5,3 s enquanto a última célula do oleoduto alaga (α 0,56 → 0,0746;
  s → −4,9 m/s). Com Chexal a margem fica em 1,61 m/s. Mesmo estado de falha com Δt/2 e a partir do estado do
  BDF2. **Não é hipótese do Chexal, nem limite do Bendiksen, nem Jacobiano.** Falta uma configuração transônica
  (rarefação cinemática do lado do oleoduto presa à frente). **Correção: BLOCKED** (não relaxar o teste).
  Fixture: `p05/U_ben_fail_old.txt` (8 s de CPU).
- **Achado novo — parada por massa de gás evanescente:** com BDF2 a corrida Bendiksen para em 56,00 s por
  colapso de Δt. Causa: U₂ da 1ª célula do riser chega a 1e-21 e a regra de positividade da busca linear
  (0,9·U_k/|δU_k|) dá λ inicial de 1e-14 a 3e-10. Independe do esquema (Euler a partir do mesmo estado também
  trava). Com U₂ = 1e-12 naquela célula (**só diagnóstico**) a corrida anda 0,76 s e cai na mesma recusa 3621.
  Não corrigido: exigiria mexer na globalização/admissibilidade.
- **P1.1:** reta de reversão j = αU_d/(1 − αC_d) (0,31 m/s em α = 0,43); 19 estados em contracorrente, todos
  hiperbólicos. O solver nunca chegou a u_l < 0 com Bendiksen (mínimo +0,24 m/s). Validação física **BLOCKED**.
- **P1.2:** o re-selo curto não é exclusivo de N401 nem defeito do BDF2. Depois da 1ª penetração o gás passa
  como um filete (1e-2 kg/m²s contra 528 de líquido) enquanto a coluna do riser ainda cresce; o sinal do filete
  é a diferença de duas taxas quase iguais. Menos difusão numérica ⇒ o filete cruza zero. A duração converge em Δt (N401: 0,88 → 2,63 → 2,85 s) e não em malha (N201 0,9 s; N401 2,9 s). 1º intervalo com Δt e malha extrapolados: T ≈ 37,85 s, Δp ≈ 43,05 kPa (os 37,75 s / 42,85 kPa da rodada 13 estavam 0,3–0,5 % baixos).
- **P1.3:** os passos de Euler do BDF2 híbrido ficam na fase selada (N401, Δt 0,125 s: 77 de 82; 66 por
  positividade). **Ali o esquema é Euler.** Conservação 1e-12 kg. **O reinício do BDF2 não é bit a bit:** o
  checkpoint não guarda U^(n−1); a diferença é o erro de um passo de Euler (45 Pa no 1º passo, 0,34 Pa 3 s
  depois). Reinício bit a bit do BDF2: **NOT_IMPLEMENTED**.
- **P1.4 NOT_IMPLEMENTED; P2 BLOCKED** (nenhum ciclo; sem comparação com Baliño).
- **Não fazer:** relaxar λ₂(U_L1) > s; pôr piso em U₂; tratar o re-selo como evento físico; citar o artigo
  original de Bendiksen sem o PDF; comparar transiente de 56 s com T_exp/Δp_exp.
- **Próximos passos, na ordem:** (1) configuração transônica do lado do oleoduto (curva de onda, mapa, Jacobiano
  implícito, transição H7 ↔ nova) com fixture `U_ben_fail_old`; (2) tratamento da fase evanescente na regra de
  positividade (tolerância absoluta ligada ao arredondamento do sistema linear), como opção; (3) configuração
  para λ₂ ≤ 0 no riser; (4) BBN2010 e Bendiksen (1984) em PDF para fechar o P0.2; (5) histórico do BDF2 no
  checkpoint; (6) só então ciclos e Baliño.

## Atualização: Newton acoplado, BDF2, custo da junção e contracorrente mecanicista, 24/11/2026 (rodada 13)

Relatório: [PRIMSF_R13_FULL_NEWTON_BDF2_MECHANISTIC_COUNTERCURRENT.md](PRIMSF_R13_FULL_NEWTON_BDF2_MECHANISTIC_COUNTERCURRENT.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Evidência em `RES/r13` e `evidence/r13`.
Commits `358c2de` (código e ferramentas) e `0258fce` (relatório e evidência). Binário final `545a4e73…`.

- **Regra nova de operação:** toda corrida passa por `run_preflight.sh` (preflight + manifesto JSON + corrida
  vigiada). Sem manifesto `PASS` nada é lançado. 87 manifestos nesta rodada; `test_preflight.py` 16/16.
- **Opções novas (todas opt-in; default byte-idêntico ao `cf746ef`):**
  - `roe_path_quadrature='SPLIT'`: quadratura de Roe por trechos nas trocas de regime do estratificado; a
    dissipação fica contínua nos estados.
  - `newton_jacobian='COUPLED'` (com `dissipation_mode='FULLY_IMPLICIT'`): J_full = J_lag + (∂R/∂D)(∂D/∂U).
    **Use sempre junto com `SPLIT`.**
  - `time_scheme='BDF2'` (+ `bdf2_dissipation`): BDF2 de passo variável; Euler no 1º passo, nos reinícios, nas
    trocas H4↔H7, quando a extrapolação de uma massa de fase não é positiva e depois de rejeição.
  - `closure_geometry_cache='MEMO'|'NEWTON'`: reuso da inversão α → γ. **`MEMO` é bit a bit igual e 2,1× mais
    rápido: use nas campanhas.**
  - `junction_seal_unqualified_riser`: só exploração (NOT_VERIFIED por definição).
  - Checkpoint `DELTA` com 7ª coluna (palavra baixa de U₁); `initial_u_file` aceita a 4ª coluna.
  - Diagnósticos: `PRIMS_PICARD_TRACE_OUT`, `PRIMS_PICARD_OPERATOR_OUT`.
- **Correções à rodada 12:**
  - `DELTA` **não** é "δρ": é armazenamento compensado de U₁ = (1 − α)ρ_l (hi + lo). δU₁ = δρ_l só nas células
    quase só líquido. Formulação em δρ_l/δp: NOT_IMPLEMENTED.
  - O checkpoint não gravava a palavra baixa (corrigido; restart sob H7 bit a bit igual à corrida contínua).
  - A extrapolação "indicativa" (1º SEAL 27,4 s; T 38,3 s; Δp 43,5 kPa) estava alta: com o erro temporal
    removido os limites são ≈ 27,8 s, 37,8 s e 42,9 kPa.
- **P0.3 PASS:** o Picard trava em 53,05 s por **troca de ramo**, não por perda de contração (ρ(B) = 0,065 na
  parte suave). Re_g cruza 2000 numa face do oleoduto; um nó de Gauss atravessa a quina do Fanning e D salta
  4,4 %; ciclo exato de período 2. Taxa do salto 3,46e-2 ⇒ Δt < 6,8e-8 s para caber em `tol_res` (colapso
  observado: 4,6–7,6e-8 s).
- **P0.2 PASS:** com `SPLIT` + `COUPLED`, ‖R_full‖ ≤ 1e-10 em todos os passos até a recusa (N51, N201; BDF2 em
  N51, N101), **ao custo do esquema congelado** (338 s × 348 s em N51). Sem `SPLIT` nenhuma matriz passa de
  53,05 s. Picard + `SPLIT` também passa, 6× mais caro. Acoplado × congelado: ≤ 44 Pa.
- **P1.1 PASS com redução de ordem:** ordem 2 em trecho suave (1,8–2,3); erro 63–72× menor que Euler pelo
  mesmo custo; com a dissipação em U^n a ordem cai para 1,3 (por isso o default é extrapolar).
  **BDF2 puro falhou em N401 (28,70 s): não preserva positividade** numa célula que esvazia de gás sob o H7.
  Com o recuo para Euler nesses passos, N51–N401 completam (N401: 497 passos BDF2 + 82 de Euler).
- **P1.2 PASS (meta de 5× não atingida):** 54 % da CPU era uma bisseção de 43 passos repetida com o mesmo α
  (97,5 % das chamadas). `MEMO`: N51 311 → 146 s (2,14×), 8 arquivos bit a bit iguais; N401 em 451 s. O que
  resta é o Jacobiano implícito do selo por diferenças (6900 estados por solução da face).
- **P1.3 BLOCKED (validação):** a recusa 1071 ocorre em j_l → 0⁻ com j ≈ +0,45 m/s e α ≈ 0,45 (padrão
  intermitente). O fechamento separado B (equilíbrio do movimento relativo) tem duas raízes (α ≈ 0,015 e
  ≈ 0,99), longe do estado, e não prevê *flooding* com interface lisa. A via com base primária é a lei de
  bolhas em j (Bendiksen = `closure_riser=2`, a do modelo de referência). **A junção selada não está
  qualificada para ela:** a corrida exploratória falha em 56,8 s na face da junção (3621).
- **P1.4:** a "estagnação em 5e-7" era troca de sinal do erro (ordem assintótica 2 a partir de N = 800).
  Protótipo `MEQ` (reconstrução do desvio do equilíbrio local com vazão e atrito): equilíbrio a O(h⁴), ordem
  2 fora dele. Limitador `mc` não converge no Newton implícito do protótipo. Solver: NOT_IMPLEMENTED.
- **P2:** série de malha com BDF2 (Δt 0,125): Δp 40,97 / 42,20 / 42,68 / 42,80 kPa; T 36,52 / 37,30 / 37,61 /
  37,71 s. Erro em N401 ≈ 0,1 %. Em N401 com BDF2 aparece um re-selo curto (37,58–38,51 s): outro evento de
  limiar; robustez da sequência de eventos NOT_VERIFIED.
  **Ciclos e Baliño: BLOCKED** — todas as corridas param na recusa 1071 logo depois do último SEAL.
- **Regressões PASS:** 31/31, 123, CLI 8/8, deck 6/6, preflight 16/16; default byte-idêntico; opções das
  rodadas 10–12 bit a bit iguais às corridas da rodada 12.
- **Próximo passo:**
  1. Requalificar a junção T1/H4/H7 para um riser *drift-flux* (Bendiksen): único caminho visível para passar
     da reversão do líquido e obter ciclos.
  2. Dados de fração de vazio (D ≈ 50 mm, 10–30° da vertical, j_l ≤ 0 com j > 0).
  3. Robustez dos eventos de limiar (N801 ou Δt menor em N401).
  4. Jacobiano analítico do selo (custo).
  5. MUSCL implícito (perfil de equilíbrio para o sistema completo; limitador diferenciável).

## Atualização: Jacobiano global, resíduo lagged × completo, δρ no H7, PIECEWISE, MUSCL e contracorrente, 24/11/2026 (rodada 12)

Relatório: [PRIMSF_R12_JACOBIAN_H7_MUSCL_COUNTERCURRENT_QUALIFICATION.md](PRIMSF_R12_JACOBIAN_H7_MUSCL_COUNTERCURRENT_QUALIFICATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Evidência em `RES/r12` e `evidence/r12`.
Commits `422d82e` (código e ferramentas) e `2287da2` (relatório e evidência). Binário final = binário das campanhas
(`00a1045f…`).

- **Opções novas (todas opt-in; default byte-idêntico ao `cf746ef`):**
  - `u1_storage='DELTA'`: U₁ = hi + lo (two-sum sem erro); o incremento δρ_l sobrevive ao arredondamento na
    atualização de Newton, em R₁, na pressão, no incremento da dissipação e nos estados T1 da junção.
    **Use nas campanhas.**
  - `dissipation_mode='PICARD'`: ponto fixo na dissipação; aceita só com R(U; D(U)) ≤ `tol_res`. Requer `ASSEMBLED`.
  - `junction_seal_ijac_u2='PRESSURE'`: passo de U₂ do Jacobiano implícito do selo escalado pela pressão.
  - `junction_t1_acoustic_substeps < 0`: RK4 sem evento, só verificação cruzada.
  - Diagnósticos: `PRIMS_JACOBIAN_FWD_OUT`, `PRIMS_FULL_RESIDUAL_OUT`; `deck_audit.py --all`.
- **P0.1 PASS:** 19 células com U₂ < 1e-9 verificadas por diferença avançada admissível (h ≫ U₂).
  - Células 203/204: 3,5e-8 / 3,1e-8.
  - Célula 202 (1ª do riser) tinha um defeito real de 3,0e-3: o passo relativo de U₂ zerava a derivada do
    Jacobiano implícito do selo. Com `PRESSURE`: 2,9e-6; J·v 6,6e-7 → 6,7e-9. Default inalterado.
- **P0.2 PASS com qualificação:** o default converge o resíduo com dissipação congelada, R(U; D_k), não R(U; D(U)).
  - ‖R_full‖ nos estados aceitos: 4e-5 … 2e-2 (∝ Δt^1,64).
  - Contra o `FULLY_IMPLICIT` (N51, 0–45 s): ≤ 9,6 Pa até 28 s, ≤ 42 Pa depois; PEN 0,04 s. Isto é, ≤ 0,1 %.
  - `PICARD` × `FULLY_IMPLICIT`: 2,4e-5 Pa. Mas o `PICARD` **falha em 53,05 s** (Δt colapsa; interrompido à mão).
  - Newton totalmente acoplado (∂D/∂U analítico): NOT_VERIFIED.
- **P0.3 PASS:** o 1º SEAL é evento de limiar. Com Δt = 0,5 s o Euler implícito reduz 8 % o modo dominante e
  suprime os modos 2–3; a 1ª depressão de G_g\* só roça o zero (7,7e-4) e o selo fica para 63,45 s.
  - Limiar de semente: ≈ 224 Pa (Δt 0,125) e ≈ 251 Pa (Δt 0,5). **A semente de 250 Pa está no limiar em Δt = 0,5.**
  - 3 de 4 previsões confirmadas; a que falhou mostrou que o limiar não depende só do modo 1.
- **P0.4 PASS (δρ); δp NOT_VERIFIED:** erro de pressão 2,45e-12 → 6,8e-16 (3628×).
  - N201: 1572/311 passos, 2953 s → 581/34, 795 s. N401: 3833/822, 8428 s → 592/33, 962 s (8,8×).
  - Mesma solução enquanto os passos coincidem (≤ 2,5e-7 Pa).
- **P1.1 PASS:** Euler com evento e RK4 concordam a 5,7e-3 Pa; erro M = 1: −25,5 Pa na onda de partida; 1ª ordem;
  contínua (3e-10); custo linear em M. M = 1 nas campanhas. Referência em precisão estendida: NOT_VERIFIED.
- **P1.2 NOT_VERIFIED:** MUSCL não integrado. Protótipo isolado com vazão: ordem 2,00 de truncamento; erro do
  equilíbrio discreto estagna em ≈ 5e-7 sem causa isolada.
- **P1.3 BLOCKED:** sem relação de escorregamento medida perto de D = 52,5 mm a ≈ 17° da vertical (só CCFL em
  50–51 mm; fração de vazio só em 19 mm).
- **P2:** 1ª ordem em malha e em tempo no 1º intervalo SEAL → SEAL.
  - `DELTA`, Δt 0,125: Δp na base 39,00 / 40,28 / 40,92 / 41,24 kPa e T 35,37 / 36,27 / 36,74 / 36,96 s (N51 → N401).
  - Em Δt (N101): Δp 38,30 / 40,28 / 41,28 kPa (0,25 / 0,125 / 0,0625 s).
  - Extrapolação indicativa: 1º SEAL ≈ 27,4 s; T ≈ 38,3 s; Δp ≈ 43,5 kPa. **O erro temporal é 5–6× o de malha.**
  - **Ciclo-limite e Baliño: NOT_VERIFIED.** As 8 corridas param na recusa 1071, 0,3–0,6 s depois do 2º SEAL.
    O intervalo medido é transiente de partida; não comparar com T_exp = 85,6 s / Δp_exp = 0,51 bar.
- **Decks:** 57/57 sem parâmetro perdido (`deck_audit.py --all`); a auditoria completa rodou depois das campanhas.
- **Regressões PASS:** 31/31, 123, CLI 8/8, deck 6/6; default byte-idêntico; `ASSEMBLED`/CS/PW bit a bit iguais.
- **Próximo passo:**
  1. Dados de fração de vazio em contracorrente inclinada (D ≈ 50 mm, 10–30° da vertical): único bloqueio do ciclo.
  2. Erro temporal: Δt menor ou 2ª ordem no tempo.
  3. Custo da face da junção (96 % da CPU em N51).
  4. MUSCL implícito: isolar a estagnação do equilíbrio discreto.

## Atualização: proveniência, Jacobiano global, Chexal/Roe/PIECEWISE, SS1 até a recusa, 23/11/2026 (rodada 11)

Relatório: [PRIMSF_R11_PROVENANCE_GLOBAL_JACOBIAN_H7_QUALIFICATION.md](PRIMSF_R11_PROVENANCE_GLOBAL_JACOBIAN_H7_QUALIFICATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` e PR #5 intocados. Evidência em `RES/r11` e `evidence/r11`.
Commits `92802b8` (código e ferramentas) e `c6637b5` (relatório e evidência). Binário final `6feee26c…`; campanhas com
`prims_f_r11_campaign` (`6c54dd50…`).

- **P0.1 PASS:** 43/43 decks classificados pelo que o **solver lê** (`PRIMS_PARSE_ONLY_OUT`): 34 VALID (só `out_dir`
  de sondas) e 9 INVALID → REPRODUCED.
  - Correções da rodada 9: segmento N101 (23/2001 falhas DIRECT; continuidade 1,6e-12) e retirada de "9323 não
    reproduz congelado".
  - Proteções: `make_deck.py` verifica o corpo e gera manifesto; `PRIMS_REFUSE_EXISTING_OUT`; `test_make_deck.py` (6).
- **P0.2 PASS:** passo complexo ≤ 6e-14 contra 60 dígitos em todos os ramos (100 estados); quinas recusadas.
  - Correção: α = 0 e α = 1 agora declinados (eram h-dependentes).
- **P0.3 PASS:** 700 faces hiperbólicas (inclusive U₂ ~ 1e-22); \|A\| = R\|Λ\|R⁻¹ até cond(R)·ε (≤ 1e-9, cond ≤ 1,2e6).
  - A secante é por quadratura, não exata (informativo).
- **P0.4 PASS:** `newton_jacobian='ASSEMBLED'` (opt-in).
  - A matriz montada é a derivada exata do resíduo LAGGED: 1203/1206 colunas validadas contra o resíduo
    verdadeiro, mediana 8,4e-10, banda exata; 3 colunas U₂ ≤ 1,8e-19 não são resolúveis por diferenças em
    dupla precisão.
  - O 2070 vinha do flag FD "pegajoso" até a aceitação. Fixture passa; **N201 passa 35,41 s e chega a 65,32 s**
    (recusa 1071).
- **P1.1 PASS:** o PIECEWISE cruza Re_g = 2300 em t = 0 (traço em 2304,1).
  - Erro de integração: LINEAR 66 Pa, PW 26 Pa contra a curva integral (`junction_t1_acoustic_substeps`, 1ª ordem).
  - Depois do 1º passo: ≤ 1e-2 Pa.
- **P0.5 (δp/δρ) e P1.2 (MUSCL): NOT_VERIFIED** (não integrados). Patamar H7 quantificado (≈ 4e-11 por quantum em
  Δt = 0,0125 s).
- **P1.3:** N51/N101/N201 (Δt 0,125) e N101 (Δt 0,25/0,0625) completam o 1º intervalo e param na recusa da
  contracorrente inclinada (64,4–65,3 s).
  - Δt = 0,5 está fora do regime assintótico (1º SEAL em 63,3 s).
  - 1º SEAL: 28,705/28,337/28,162/28,088 s (N51→N401); em Δt: 29,050/28,337/28,035; ≈ 27,5 ± 0,3 s (indicativo).
  - T e Δp do intervalo variam 1–2 % por nível.
  - N401 em curso (`runs/ASM_N401_dt0.125`).
- **P2 BLOCKED:** dados de contracorrente inclinada só com D = 19 mm (Ghiaasiaan 1995) ou só CCFL (50–51 mm).
- **Regressões PASS:** 31/31, 123, CLI 8/8, deck 6/6; default byte-idêntico ao `cf746ef`; CS/PW bit a bit iguais
  à rodada 10.
- **Próximo passo:**
  1. Incógnita δρ_l (patamar H7).
  2. Fechamento de contracorrente inclinada (dados com D ≈ 50 mm).
  3. MUSCL implícito.
  4. Ciclo-limite e comparação com Baliño.

## Atualização: derivada Chexal exata, Fanning por trechos, términos SS1, 23/11/2026 (rodada 10)

Relatório: [PRIMSF_CHEXAL_ROE_FANNING_H7_QUALIFICATION.md](PRIMSF_CHEXAL_ROE_FANNING_H7_QUALIFICATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` e PR #5 intocados. Evidência bruta em `RES/r10`.
Commits `bd23f44` (código e ferramentas) e `84f6668` (relatório e evidência). Binário final `e59d1c37…`.

- **Opções novas (default byte-idêntico, §8 do relatório):**
  - `chexal_derivative='COMPLEX_STEP'`: derivada exata, por passo complexo, do resíduo Chexal cocorrente
    em `chexal_derivatives_si`. É o ponto único para células, caminho de Roe, Jacobianos e junção.
    - Quinas exatas continuam recusadas.
    - Ramos não suportados usam o FD original.
  - `junction_t1_acoustic_curve='PIECEWISE'`: curva acústica T1 do duto com evento na troca de regime do
    fechamento estratificado (Re 2000/2200/2300).
- **P0.1 PASS:** com CS, α\* ≤ 1e-10 é bit a bit igual ao DIRECT; α\* = 1e-8 muda ≤ 1,6e-12.
  ASYMPTOTIC é redundante. **Use CS + DIRECT.**
- **P0.2 PASS:**
  - 0/5727 falhas da derivada (FD: 27);
  - CS × FD ≤ 1,9e-9; × mpmath ~1e-13 SI.
  - \|A\| = R\|Λ\|R⁻¹ explícito: NOT_VERIFIED (montagem inalterada).
- **P0.3:**
  - **9323 eliminado.** No checkpoint real de 32,72 s, a face 204 falha com FD (1323) e passa com CS.
  - N201 passa 32,72 s (DIRECT e ASYMPTOTIC). Até ali, coincide com a rodada 9 a 2e-8 Pa.
  - **Novo término N201 35,36–35,41 s (ASSEMBLY 2070):**
    - Patamar ‖R‖ ≈ 1,0–1,6e-10 > `tol_res`.
    - O solver escala para o Jacobiano completo FD, que não deriva em U₂ = 1,8e-22: célula 204, sob a ponte
      H7; passo < `step_min`.
    - Confirmado na fixture: congelado converge, completo falha.
- **P0.4 PASS:** Fanning em Re = 2300 contínua com quina (f′ +1,344e-5 → −1,547e-6). O salto de 5,5 Pa era da
  curva acústica linearizada.
- **P0.5 PASS:**
  - Fixture H4: salto 1,965e-2 → 3,4e-9; uma raiz.
  - N51 passa 53,98 s: SEAL 28,70 → PEN 35,49 → BLOW 57,07 → SEAL 64,08 s; T = 35,39 s,
    Δp_base = 39,0 kPa.
- **Términos N51/N101 (64,49 / 65,01 s):** recusa Chexal 1071 da contracorrente inclinada, com u_l → 0 em
  θ = 72,7°. **P2 BLOCKED** (sem dados); Baliño NOT_VERIFIED (só o intervalo de partida).
- **P1.1 (δp/δρ) e P1.2 (MUSCL implícito):** não integrados (NOT_VERIFIED).
- **P1.3:** parcial (malha); Δt NOT_VERIFIED.
- **Ferramenta:** `make_deck.py` editava o comentário de proveniência em decks re-derivados (`out_dir`,
  `initial_u_file`, `time_dim` perdidos). Corrigido.
  - A afirmação da rodada 9 ("9323 não se reproduz congelado") foi retirada: a varredura era do estado t = 0.
  - `runs/CSPWA_P250_N201` foi sobrescrito, preservado como `.overwritten_by_probe_20261123` e regenerado.
- **Diagnóstico novo:** `PRIMS_ASSEMBLY_FAIL_OUT` e `face_diff_last` (somente escrita).
- **Regressões PASS:**
  - Fortran 31/31, Python 123, CLI 8/8;
  - default byte-idêntico ao `cf746ef` (N51 0–20 s);
  - com CS, arredondamento (≤ 7,6e-10 Pa);
  - com PIECEWISE, ≤ 1,6e-2 Pa desde t = 0 (indicador não isolado).
- **Próximo passo:**
  1. Derivada exata (CS/analítica) da face no Jacobiano completo, em ∂/∂U₂ com U₂ → 0.
  2. Patamar de resíduo ≈ `tol_res` em células quase líquidas: integrar as incógnitas δp/δρ (protótipo
     da rodada 7, ~3500×), com a fixture N101_dt0.25 como aceite.
  3. Fechamento de contracorrente inclinada (dados), para passar do 1º intervalo.
  4. Refinamento em Δt com CS + PIECEWISE.

## Atualização: limite Chexal α → 0, junção H4/H7, MUSCL isolado, 24/11/2026 (rodada 9)

> **Correção (rodada 10):** a frase "não se reproduz no estado congelado" sobre o 9323 está errada. A
> varredura usou o estado t = 0 por um defeito de `make_deck.py`. Refeita, ela se reproduz (face 204).

Relatório: [PRIMSF_CHEXAL_ASYMPTOTIC_H7_MUSCL_QUALIFICATION.md](PRIMSF_CHEXAL_ASYMPTOTIC_H7_MUSCL_QUALIFICATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` e PR #5 intocados.

- **Opção nova** `junction_seal_alpha0='ASYMPTOTIC'` (default DIRECT, byte-idêntico):
  - campo da curva cinemática avaliado em α* = 1e-10 quando α < α*;
  - erro ≤ α*\|ϕ(α*) − ϕ₀\| ≈ 1e-18;
  - continuidade 4e-13; em H4, diferença de arredondamento (\|Δp_in\| ≤ 3e-10 Pa).
- **P0.1:** Chexal (como implementado) dá C₀ = O(α^0,45), G_g = U₂V_gj0 + o(U₂), F_g C¹ não C², λ₂ real.
  - Conferido com mpmath 60 dígitos.
  - O status 53 é o teste por diferenças de `chexal_derivatives_si`: falha até 2,8 % em α ∈ [1e-17, 1e-12].
- **P0.2:** fixtures 1625/1627 eliminados. N201 vai de 32,12 a 32,72 s e para em 9323: mesmo teste, agora
  na matriz de Roe (`DFduj` num nó de Gauss).
- **P0.3:** o salto H4 de 5,5 Pa ocorre em Re_g = 2300 (Fanning C⁰) da célula do duto, via a curva acústica
  linearizada em r₁(U_L).
  - Raiz única; 2×2 bem condicionado.
  - Correção pendente (curva acústica integral que detecte a troca).
- **P0.4 BLOCKED.** **P1.1:** protótipo MUSCL isolado PASS (ordem 2; equilíbrio só com reconstrução
  hidrostática; paredes O(1) com fonte pontual). SS1 BLOCKED.
- **P1.2:** N101 completa SEAL → PEN → BLOW → SEAL (T = 36,31 s, Δp_base 40,4 kPa, transiente). Demais
  eventos NOT_VERIFIED. **P1.3 BLOCKED. P2 NOT_VERIFIED.**
- **Próximo passo:**
  1. Derivada analítica (ou limite) do Chexal em α → 0 também em `DFduj`/matriz de Roe.
  2. Curva acústica integral com detecção da troca de Fanning.
  3. Só então δρ/δp, MUSCL e ciclos.

## Atualização: espectro, falhas H4/H7, equilíbrio discreto, visualização, 23–24/11/2026 (rodada 8)

Relatório: [PRIMSF_SS1_SPECTRAL_H7_MUSCL_QUALIFICATION.md](PRIMSF_SS1_SPECTRAL_H7_MUSCL_QUALIFICATION.md).
Mesma branch/worktree da rodada 7; sem push/MR/merge; `main` e PR #5 intocados.

- **Diagnósticos novos (opt-in por ambiente, default byte-idêntico ao `cf746ef`):**
  - `PRIMS_STEADY_NEWTON_OUT`: Newton em L(U) = 0, segundos até 801 nós.
  - `PRIMS_LINEARIZATION_KIND=ANALYTIC`: J_L analítico com A e dS por célula.
  - `PRIMS_FACE_SCAN_OUT`, `PRIMS_NEWTON_PROBE_*`, `PRIMS_GSCAN_*`: reprodução de falhas da face.
- **P0.1 PASS:** σ_max(h) limitado e convergente (0,0688 → 0,0695 s⁻¹, 51→801 nós).
  - Hiperbólico em todas as células; σ_∞ = +0,002 s⁻¹.
  - A instabilidade vem das fontes; 3 famílias instáveis no limite.
  - Os modos 2–3 são amortecidos numericamente em malha grossa.
- **P0.2 BLOCKED:** as três falhas foram reproduzidas.
  - H7: a curva cinemática até z = 0 avalia o Chexal em α ≈ 1e-15 e falha com CLOSURE_DERIVATIVE de modo
    intermitente; a seleção H4/H7 alterna.
  - Correção exige o limite analítico α → 0 do fechamento (derivar e qualificar).
  - H4 (N51): subproblema interno mal condicionado (NOT_VERIFIED).
- **P0.3 BLOCKED** (integração exige outro armazenamento da incógnita em todas as avaliações).
- **P0.4 PASS:** perturbação física equivalente em coordenadas modais (≤ 1,3 % no modo 1).
- **P1.1 MUSCL BLOCKED pelo gate** (P0.2/P0.3).
- **P1.2:** 1º SEAL convergente em h e Δt com detecção refinada (ordem ≈ 1); t* ≈ 27,4 ± 0,3 s. Demais
  eventos NOT_VERIFIED.
- **P1.3 BLOCKED; P2 NOT_VERIFIED.**
- **Visualização:** `plot_temporal_pyvista.py` (PyVista 0.48.4 / VTK 9.6.2; MP4 via `imageio-ffmpeg` em
  `RES/pylib`, `PYTHONPATH`).
- **Próximo passo:**
  1. Limite analítico α → 0 do Chexal na curva cinemática (ou endpoint fechado), qualificado contra
     referência independente, para remover as falhas H7.
  2. Condicionamento do subproblema interno H4.
  3. Só então: incógnita δρ/δp e MUSCL.

## Atualização: SS1 — malha, semente, piso H7, MUSCL, contracorrente, 23/11/2026 (rodada 7)

Relatório: [PRIMSF_SS1_MESH_CONVERGENCE_MUSCL_COUNTERCURRENT.md](PRIMSF_SS1_MESH_CONVERGENCE_MUSCL_COUNTERCURRENT.md).
Máquina `BRJGSD461043` (WSL `weg-linux`). Branch `implementation/ss1-mesh-muscl-countercurrent-20261123`,
worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123`, base `cf746ef`. `main` local = `origin/main` =
`f3717dd` (fast-forward de `4572f95`). Sem push nem merge; PR #5 intocado. Evidência bruta:
`~/Documentos/PRIMS-F-ss1-mesh-results-20261123/`.

- **Git nesta máquina:** o WSL não alcança o GitHub (TLS reset). Use espelho no Windows
  (`git clone --mirror`) e `git fetch <espelho> '+refs/heads/*:refs/remotes/origin/*'` no WSL.
- **Ambiente:** gfortran 13.3.0, OpenBLAS (não MKL), 4 núcleos. Fortran 31/31, Python 123, CLI 8/8.
  Reprodução da rodada 6 a ≤ 4,7e-10 Pa (0–20 s).
- **P0.1:** as três campanhas da rodada 6 estão concluídas e versionadas em `cf746ef`. Os dados brutos
  da máquina anterior são MISSING_REMOTE_EVIDENCE.
- **P0.2/P0.3: a não convergência do primeiro selo é da semente, não do esquema.**
  - A IC legada (EDO contínua amostrada) não é o equilíbrio discreto: desvio O(h) de 109/52/25 Pa.
  - O estacionário discreto (Euler implícito, Δt = 1e4 s) existe e fica exatamente estacionário com
    ΔP = 0 (150 s).
  - Ele é linearmente instável: σ₁ ≈ 0,069 s⁻¹, T₁ ≈ 49,5 s, convergente em h.
  - Com semente física (ΔP = 250 Pa, w = 2 m), o primeiro selo converge: 28,81/28,43/28,18 s
    (N51/101/201), contra 53,2/94,4/96,6 s com a IC legada.
  - Em Δt (N101): 29,17/28,43/28,08 s, ordem ≈ 1,05; limite estimado 27,4–27,8 s (± ≈ 1 s).
  - Amplitude: 50 Pa sela um ciclo depois (67,6/67,9 s em N51/N101); 1000 Pa sela em 19,8 s.
    O instante do selo salta por ciclos na amplitude da semente (evento de limiar).
  - Modos curtos do riser são amortecidos numericamente (ordem 1 em h); os modos 2–3 tendem a instáveis
    no limite. Afeta a convergência de ciclos. NOT_VERIFIED: limitação de Re λ em k → ∞.
  - N401 não foi feito (custo do estacionário). Um intervalo SEAL→SEAL (N101): 36,24 s,
    Δp_base 40,4 kPa (partida).
  - A gaussiana de 1 % não importa (N51 sem ela: 53,06 s).
- **Diagnóstico novo (opt-in, default byte-idêntico):** `PRIMS_LINEARIZATION_OUT=<arq>` com
  `initial_u_file` escreve o Jacobiano do operador semidiscreto (LAG e FULL) e para.
  `linear_spectrum.py` dá os autovalores.
- **P0.4:** protótipo independente: incógnitas ρ − ρ_ref ou p reduzem o piso ≈ 3500×. Integração
  NOT_VERIFIED.
- **P1.1 BLOCKED:** o caminho implícito recusa `use_muscl`; não há MUSCL implícito.
- **P1.3 BLOCKED:** fonte mais próxima Ghiaasiaan et al. 1995 (19 mm, 0–60° da vertical); insuficiente.
- **Modo de falha novo pós-PEN** (P250_N51, 53,98 s): F₃* da face T1 53|54 descontínuo em U (≈ 11 Pa entre
  iterados a 1e-9), com G_g* = 0,64 em H4. Mecanismo NOT_VERIFIED.
- **Próximo passo:**
  1. Campanhas de período e amplitude a partir de semente física (não da IC legada).
  2. Investigar a descontinuidade da face T1 pós-PEN.
  3. Integrar a incógnita deslocada (piso H7).
  4. Fechamento de contracorrente inclinada (dados com D ≈ 50 mm).

## Atualização: qualificação numérica T1 + LIQUID_BRIDGE, Jacobiano implícito, 22/11/2026 (rodada 6)

Relatório: [PRIMSF_T1_SEAL_JACOBIAN_PERFORMANCE_QUALIFICATION.md](PRIMSF_T1_SEAL_JACOBIAN_PERFORMANCE_QUALIFICATION.md).
Branch `implementation/t1-seal-jacobian-20261122`, a partir de `56998bb`. Sem push nem merge; `main`
intacta (`f3717dd`). Evidência bruta em `~/Documentos/PRIMS-F-t1seal-jac-results-20261122/`.

- **Opções novas, desligadas por default.** Com os defaults o binário é byte-idêntico a seal5,
  T2, Bhagwat e T1.
  - `junction_seal='H4_ONLY'`: operador B, recusa 1628 no selo.
  - `junction_seal_curve_steps=N`: curva cinemática em (p, U₃) com N passos fixos, bem
    condicionada; elimina o quantum nCl²·ε de F₃ na face.
  - `junction_seal_jacobian='IMPLICIT'`: dF*/dW pelo teorema da função implícita (H4 e H7
    separados; status 73/74/75).
  - `junction_t1_curve_steps`: passos da T1 original (8).
  - `momentum_ledger`: balanço de momento por passo.
- **P0.1 PASS.** B ≡ C em H4; RK4 de ordem ≈ 4. Os 273 Pa T1 × seal4 são histórico de Δt
  (Euler implícito), não operador: com o mesmo Δt, ≤ 0,05 Pa.
- **P0.2 PASS.** Implícito ≤ 7,6e-6 contra Richardson da face completa em 9 estados (3 em H7).
  Troca contínua e Lipschitz numérico; J₊ ≠ J₋; semissuavidade NOT_VERIFIED.
- **P0.3/P0.4.**
  - SS1 0→3 s em núcleo isolado: 17,3 contra 862 CPU-s por s simulado (seal5), 0 rejeições,
    mesma solução.
  - **Piso em H7 não resolvido:** células quase líquidas, p(U₁) com quantum nCl²·ε, δR₃ ≈
    (Δt/Δs)π_P δp ≈ 1e-10. Força Δt ≈ 0,085 s.
  - Correção exige trocar incógnitas (δρ ou p) ou o critério de aceitação: fora do mandato.
- **P0.5 PASS.** RH da frente móvel ≤ 8,6e-12 (37 estados); balanço de momento ≤ 5e-15 do bruto.
- **P1.1.** SS1 desde t = 0 com C16 + IMPLICIT: SEAL 53,45 → PEN 67,30 → BLOW 84,93 → SEAL
  91,93 s, em 2073 CPU-s. A réplica concorda a ≤ 0,23 s.
- **P1.2 BLOCKED.** Em 92,2 s a queda de líquido no trecho **inclinado** da catenária é
  contracorrente, e o CHEXAL_1992 recusa por domínio (61 → 1071). Há um único intervalo
  SEAL→SEAL (38,5 s).
- **P1.3.**
  - p_in em H4 (0–50 s) converge com ordem ≈ 1 em Δt e em malha; o erro ainda é O(100 Pa)
    com Δt = 0,0625 s.
  - **O primeiro selo não converge em malha:** 53,2 s (51 nós), 94,4 s (101 nós), 96,6 s
    (201 nós).
  - Intervalo SEAL→SEAL: 38,48 / 39,78 / 40,65 s (Δt 0,5 / 0,25 / 0,125), ordem ≈ 0,6.
  - Δt 0,0625 s falha em 70,45 s (3625, face), e 201 nós falham em 97,97 s (3621):
    modos de falha novos, não investigados.
  - Período e amplitude: NOT_VERIFIED.
- **P2: NOT_VERIFIED.**
- **`ececf68`:** estênceis adicionais do Jacobiano implícito, tentados só depois de todos os
  originais falharem. Corrige o status 73 com α ≈ 2e-14 (Δt 0,125/0,0625 s, ~69 s). Os
  caminhos que já funcionavam são byte-idênticos.
- **Próximo passo:**
  1. Decidir a extensão física para contracorrente inclinada no riser (fechamento),
     necessária para o segundo ciclo.
  2. Reformular as incógnitas de célula líquida (δρ_l ou p) para remover o piso de H7.
  3. Resolver a dependência de malha do início da intermitência (MUSCL de 2ª ordem já
     existe como opção, mas não foi qualificado com a T1 + selo), ou partir de um estado
     de ciclo estabelecido.
  4. Só então o refinamento de período e amplitude e a comparação com Baliño 2010.

## Atualização: limite de selo líquido T1 + Chexal, 22/11/2026 (rodada 5)

Relatório: [PRIMSF_T1_CHEXAL_SEAL_LIMIT_QUALIFICATION.md](PRIMSF_T1_CHEXAL_SEAL_LIMIT_QUALIFICATION.md).
Branch `implementation/chexal-riser-20261121` (`538df1e` → `46e8830` + docs), sem push nem merge;
`main` intacta (`f3717dd`).

- **P0.1 PASS — causa da falha em 53,48 s:** ausência local da fase gasosa na face.
  - Não existe raiz H4 para α_R* > 0; g₀ troca de sinal entre 53,450 e 53,475 s.
  - A raiz da T1 em 53,4753 s era artefato da curva de 8 passos.
  - Não é degeneração do Chexal nem perda de hiperbolicidade; o Newton falha em consequência.
- **P0.2 PASS:** limite Chexal α → 0 regular (C₀ → 0, V_gj → 0,34419 m/s, F_g C¹, λ hiperbólico).
- **Opção nova:** `junction_seal = 'OFF'` (default) | `'LIQUID_BRIDGE'` (experimental; só T1 + fechamentos 1/5).
  `junction_seal_face_tol` 1e-11 ∈ [1e-14, 1e-9].
  - **H7 (ponte líquida):** G_g* = 0 exato, frente de acumulação no oleoduto com s = u_g ≤ 0.
  - **Seleção** pelo sinal de g; diferenças unilaterais na configuração base (Newton semissuave).
  - **Preservação:** OFF byte-idêntico a T2, Bhagwat e T1.
  - **Testes:** `test_junction_seal` com 26 asserções; Fortran 31/31, Python 123 (`PYTHONPATH=scripts`), CLI 8/8.
- **Réplica a partir de 53,4753 s:**
  - A T1 sem extensão não aceita nenhum passo.
  - Com a extensão, 33,9 s: H7 por 14 s → reaparecimento do gás → produção → **início do blowdown**.
  - Parada por COST_STAGNATION; seal4 × seal5 coincidem a ≤ 3 Pa.
- **SS1 desde 0 com extensão: BLOCKED por custo** (TIMEOUT 6 h em 43,4 s). São ≈ 5× mais passos que a
  T1, provavelmente pelo Jacobiano da face por diferenças (~1e-4). Os seis balanços ≤ 5,8e-11·M₀.
- **P2.2 e Baliño 2010: NOT_VERIFIED** (sem ciclo completo).
- **Próximo passo:**
  1. Jacobiano analítico ou diferenciação implícita da face H4/H7, com derivadas laterais
     explícitas na troca, para recuperar o Δt da T1.
  2. Só depois, SS1 completo e refinamento.
  3. Não usar 1e-13 na face (abaixo do piso de ruído).

## Atualização: transmissão T1 implementada e qualificada, 21/11/2026 (rodada 4)

Relatório: [PRIMSF_T1_JUNCTION_QUALIFICATION.md](PRIMSF_T1_JUNCTION_QUALIFICATION.md). Branch
`implementation/chexal-riser-20261121`, sem push nem merge; `main` intacta (`f3717dd`).

- **Opção:** `junction_transmission` = `'T2'` (default, operador original) ou `'T1'`
  (experimental; exige MATCHED, ROE, traços CENTER, sem limitador no riser).
  - Solver de face com camada estacionária: ondas acústicas linearizadas e onda cinemática por
    curva integral em ln α.
  - Estacionário inicial próprio da T1.
  - Contrato, checkpoint e `junction_transmission.csv` registram a opção.
- **P0-A..E: PASS.**
  - Face global = referência local (G_g* ≤ 1,7e-4; 1,1e-3 no bloqueio do SS1).
  - Salto de fluxo zero; identidade de momento ~1e-16.
  - Jacobiano global ≤ 1,6e-8; partição homogênea com segunda ordem para o Roe.
  - T2 idêntica byte a byte (16/16).
- **P0-F replay 52,94 s:** a T2 bloqueia em t = 0 (3061); a T1 atravessa com G_g* > 0 e para em
  3,15 s no limite de selo (1613/1614/1615).
- **P1-A: PASS.** **P1-B, SS1 desde t = 0: BLOCKED** em 53,48 s. G_g* → 0⁺ e α_R* → 4e-4 (formação
  do selo sem inversão de gás); o estado selado G_g* = 0 / α_R* = 0 e a quina do Chexal em j_g = 0
  não estão representados.
- **P1-C e P2: NOT_VERIFIED.**
- **Outros casos com T1:** Stable 300 s COMPLETED; OSC BLOCKED_CONSTITUTIVE_DOMAIN em 163,75 s (T2:
  145,70 s); SS3 BLOCKED_CONSTITUTIVE_DOMAIN em 41,65 s (T2: 41,55 s), depois da correção do critério da face (`20e00ba`; com 1e-11 havia MAX_NEWTON em 10,56 s).
- **Suítes:** Fortran 30/30, Python 123 OK, CLI 8/8; T2 idêntica byte a byte.
- **Guarda:** relógio monotônico. Três veredictos COST_STAGNATION da suspensão foram invalidados
  e refeitos.
- **Próximo passo:** representação fechada e fundamentada do estado selado sob T1 (ramo
  α_R* = 0 da onda cinemática, com o Chexal no limite j_g → 0⁺) antes de qualquer campanha
  de convergência.

## Atualização: domínio físico Chexal e transmissão na junção, 21/11/2026 (rodada 3)

Relatório: [CHEXAL_PHYSICAL_DOMAIN_AND_JUNCTION_QUALIFICATION.md](CHEXAL_PHYSICAL_DOMAIN_AND_JUNCTION_QUALIFICATION.md).

- **P0.1:**
  - contrato executável ar–água no núcleo (`CHEXAL_UNQUALIFIED` = 68 para ρg/ρl > 8,1e-3
    ou D ∉ [0,010; 0,305] m);
  - EPRI 1000 psia decomposto: as linhas 2, 6 e 7 implicam as mesmas propriedades
    (ρg/ρf = 0,0468, grupo de Vgj +2,5 %), com equações verificadas;
  - FAIL mantido para uso generalizado; subconjunto qualificado = ramo C5 < 1 (todo o PRIMS-F).
- **P0.2: recomendação T1.**
  - Fundamentos: Burr (72)–(75) e discretização nodal; balanço integral; dobra sem força
    tangencial; Riemann local com Chexal (8 estados, multistart).
  - No bloqueio do SS1, a T1 tem solução única com G_g* = 2,94e-3; a T2 não tem solução
    (só G_g* ≤ 0).
  - O operador atual ≈ T2. Ainda **não implementado**: próximo passo, T1 opt-in com
    Jacobiano, partição e replay curto do SS1.
- **P1.1:** registro rastreável de 9 fontes em `validation/experimental_airwater/`; nenhum
  ponto primário de α acessível: NOT_VERIFIED.
- **P1.2:**
  - mecanismo B (líquido descendo a 65–76°): BLOCKED (Ousaka et al. 2006 é limite de
    inundação, 16/26 mm, 30–60°);
  - mecanismo A: não exigido sob T1.
- **Regressão:** 29/29 Fortran, Python OK, 7/7 CLI; 16 réplicas idênticas byte a byte à P2,
  contrato 16/16.

## Atualização: qualificação Chexal, rodada 2 (P0/P1/P2), 21/11/2026

Mesma branch e worktree, sem push nem merge. Relatório: Parte II de
[CHEXAL_LELLOUCHE_RISER_QUALIFICATION.md](CHEXAL_LELLOUCHE_RISER_QUALIFICATION.md).

- **P0.1 NP-3989:**
  - linhas 1, 4 e 8 PASS;
  - linha 5 PASS só com as equações de 1986 (revisão descendente demonstrada);
  - linha 3 é referência inconsistente;
  - linhas 2, 6 e 7 (1000 psia) FAIL, com causa não identificada: não é versão nem Re, e propriedades só a explicam com um par incoerente.

  O núcleo ganhou `fluid=CHEXAL_FLUID_STEAM_WATER` (só para verificação; o caminho ar–água é bit a bit).
- **P0.2:** `test_chexal_angles`, 468 verificações, PASS.
- **P0.3:**
  - `closure_contract.txt` (fechamento solicitado, efetivo e despachado por célula), que para o solver se divergirem;
  - checkpoint com os IDs de fechamento;
  - `scripts/verify_closure_contract.py` e `tests/test_closure_contract_cli.py` (CI);
  - `run_campaign.py` verifica cada execução.
- **P0.4:** `boundary_jacobian_probe`:
  - erro ≤ 9e-10 em j_l → 0⁺ no topo;
  - até 2,2e-6 com α → 0;
  - nas quinas, o Jacobiano é a derivada do pedaço do estado; na quina exata, status 53 (`CLOSURE_DERIVATIVE`).
- **P1.1:** NOT_VERIFIED. Não há pontos experimentais. O mapa de domínio dá 0 % validado (D = 52,5 mm, fora dos 25–38 mm de Beggs) e interpolação por Fr.
- **P1.2:** BLOCKED. Nos 11 estados de bloqueio, os candidatos diferem 1,4–3,5× em u_g. Barnea e Ohnuki não estão disponíveis localmente.
- **P1.3:** a junção passa em conservação, Jacobiano e partição (agora também com Chexal). A transmissão T1/T2 está pendente de decisão.
- **P2:**
  - 16 execuções com o binário `prims_f_contract` (`9e54e79f…`): contrato 16/16 PASS e saídas idênticas byte a byte às da Parte I;
  - Stable a Δt 0,125 também decai (Chexal mais devagar).
- **Pendências científicas:** dados de C0/Vgj/CCFL inclinados ar–água com D ≈ 50 mm; decisão T1/T2; dados primários de fração de vazio; PDF de Baliño et al. 2010.

## Atualização: Chexal–Lellouche em todo o riser, 21/11/2026

Worktree `PRIMS-F-chexal-riser-20261121`, branch `implementation/chexal-riser-20261121`
(base `d2c8101`); sem push/merge; `main` intocada. Relatório:
[CHEXAL_LELLOUCHE_RISER_QUALIFICATION.md](CHEXAL_LELLOUCHE_RISER_QUALIFICATION.md).
Resultados: `~/Documentos/PRIMS-F-chexal-riser-results-20261121` (`p1/`, `p1_refine/`,
`regress_bhagwat/`; `p1_INVALID_deck_override_bug/` não é evidência).

- **Default:** `closure_riser=5` (CHEXAL_1992 AUTO) em `main.f90`, `sim_config_t` e
  decks primários. Bhagwat é o ID 3 explícito, com decks arquivados em
  `input/benchmarks/bhagwat/`, e reproduz byte a byte o binário `364b808`.
  ACTIVE_SET, E1 e E2 são recusados com Chexal.
- **Verificação:**
  - Fortran 26/26 (5947 asserções), Python 123 OK, seis CLI PASS e o CLI novo
    `test_chexal_default_cli.py`;
  - núcleo contra transcrição independente em 945 estados (≤ 6,9e-14);
  - NP-3989 Tabela A-1: casos de baixa pressão PASS, 1000 psia não reproduzidos;
  - Jacobiano global contra diferenças finitas em 6 estados aceitos (≤ 4,3e-8);
  - todos os estados aceitos do riser satisfazem o Chexal (≤ 8,3e-14).
- **Física:**
  - Stable completo (BARO/ISO).
  - OSC e SS3 → `BLOCKED_CONSTITUTIVE_DOMAIN`: contracorrente inclinada exigida no topo
    (65–76°), j_l → 0; persiste sob refino.
  - SS1 → `BLOCKED_JUNCTION_TRACE_DOMAIN`: gás precisa inverter no traço horizontal.
  - SS3 com N101/N201 a Δt 0,5 também falha por quina da derivada Chexal no caminho de
    Roe (9323).
  - Sem ciclos com Chexal: validação experimental NOT_VERIFIED; promoção BLOCKED.
- **Próximo passo científico:** dados e forma constitutiva de contracorrente inclinada
  ar–água (§9 do relatório). Não estender Chexal 1992 sem essa fonte.

## Atualização: auditoria avançada P0–P2, 20/11/2026

Mesma branch/worktree; sem push/merge. Relatório:
[QUALIFICATION_P0P2_ADVANCED_20261120.md](QUALIFICATION_P0P2_ADVANCED_20261120.md).
Operador congelado `007359d` (`frozen_007359d/`, `prims_f` `d1184263…`); default byte a
byte = `1d71f00`; 25/25 Fortran, 123 Python, 6/6 CLI.

- **P0.1:** nos estados aceitos terminais, a junção é classe **C** (gás presente e
  subindo, fluxo de face nulo por cancelamento Roe). Com E1/STEADY, o gás no fim do
  oleoduto chega a 1,3–1,6% de |U_d|, perto da estagnação (A). Ferramentas:
  `junction_state_compare.f90` (argumentos: fixture, c_g, fluxo e traço da execução;
  β = 2° agora definido) e `junction_classification.py`.
- **P0.2:** `junction_flux='PHASE_UPWIND'` (E1, opt‑in, experimental, **não promover**).
  Vetor (G_l\*, G_g\*, p\*) por Riemann acústico de Wood mais separação de fluxo
  material por fase. A dinâmica fica igual à do Roe até o bloqueio; todas as execuções
  concluídas terminam em 3021 (traço do riser com j_g = 0). O próximo passo é o E2
  (passagem misto→puro na face).
- **P0.3:** `initial_u_file` (opt‑in), `make_perturbed_ic.py`, `p03_analysis.py`.
  - Estacionário discreto por Euler implícito com Δt grande (`p03/SS_N*`); com ΔP = 0
    fica bit a bit estacionário.
  - Com ΔP = 250 Pa, a semente independe da malha e os níveis refinados falham no
    mesmo vale (173,3–174,2 s).
  - σ ainda não está na região assintótica.
- **P1.1:** `ss3_closure_map.f90`. O ramo Bhagwat termina em u_l = 0⁺, na fronteira do
  domínio. Bendiksen dá um ramo contracorrente contínuo e hiperbólico, mas por
  extrapolação. Literatura primária só no nível bibliográfico.
- **P1.2:** combinado N101/Δt 0,0625 concluído. Amplitude FAIL (19–22% estimado);
  interação espaço–tempo −619 Pa.
- **P2:** NOT_VERIFIED. O PDF de Baliño 2010 não está nesta máquina; valores só via
  `benchmark_sources.json`.

---

## Atualização: continuação 2 da auditoria físico-numérica, 20/11/2026

Mesma branch/worktree; sem push/merge. Relatório:
[QUALIFICATION_P0P1_CONTINUATION2_20261120.md](QUALIFICATION_P0P1_CONTINUATION2_20261120.md).

- P0.1 (`0960246`): face do separador do modo reduzido *well-balanced* com G≠0
  (forma de desvio do equilíbrio discreto da célula; `log1p` estável). Repouso
  exato preservado; refluxo real sem composição continua 934. `test_hydrostatic_outlet`
  (1760 asserções).
- P0.2 (`1dde473`, `9c31dea`): certificados SS1/OSC-ISO/SS3 em
  `validation/diagnostics/p0p1c_20261119/evidence/certificates/`. Todos em proposta de
  Newton a partir de aceitos admissíveis. SS1/OSC: Gg Roe de face cancelado pela
  dissipação com os dois traços a u_g>0 (`NUMERICAL_FLUX_INDUCED_BOUNDARY`). SS3: raiz
  só em u_l=0 no ramo cocorrente.
- P1.1 BLOCKED por limitação documentada (traço exige j_g>0; 21 em j_g=0, 12 em
  j_g<0; `test_junction_vanishing_gas`). Extensão E1 (fluxo de massa por fase
  *upwind*, tipo AUSMV) e E2 (limite α*→0⁺ só como continuação) **propostas, não
  implementadas**.
- P1.2: SS3 sem fechamento qualificado; Chexal 1992 cobre contracorrente só na
  vertical (PDF local, p. 8). `ss3_local_closures.f90` é o solver local assinado.
- P1.3 ISO (`1d71f00`, `1518f5d`; N51–N401, dt 0,125–0,015625): período converge;
  σ assintótico de ordem ≈ 1 (erro 1,2–1,5%); semente O(h^0,8); A*(f) ±2,3%; o
  instante do evento salta por ciclos (FAIL, não declarado).
- P1.3 BARO (`21ad166`): as 4 execuções concluídas acomodam (v2, 14 canais);
  amplitude FAIL (h 22%; dt 28% → 10%, ordem 1,28, erro estimado 6,8%). O combinado
  N101/dt 0,0625 estava em execução em
  `~/Documentos/PRIMS-F-p0p1c-results-20261119/baro_combined/`; analisar com
  `baro_refinement_v2.py` quando houver `run_status.txt`.
- Regressões no `1d71f00`: 24/24 Fortran, 123 Python, 6/6 CLI; binários de campanha
  byte a byte equivalentes ao HEAD.

---

## Atualização: continuação P0/P1, 19–20/11/2026

Branch local `implementation/p0p1-continuation-20261119`, worktree
`~/Documentos/PRIMS-F-p0p1c-20261119` (máquina `leonardo-ubuntu`), base `f3717dd`;
main local intacta, sem push/merge. Relatório:
[QUALIFICATION_P0P1_CONTINUATION_20261120.md](QUALIFICATION_P0P1_CONTINUATION_20261120.md).
Dados brutos: `~/Documentos/PRIMS-F-p0p1c-results-20261119`. `AGENTS.md` não existe
em nenhum ramo; os resultados `/home/leonardoab/...` não estão nesta máquina.

- P0 corrigidos: Jacobiano reduzido no limite de refluxo (`aef3774`), busca
  mássica no ramo subsônico (`5e4882e`), média hidrostática exata para constantes
  (`1c778bf`). 22/22 Fortran, 123 Python, 6 CLI; default byte a byte = `f3717dd`.
- Critérios v2 pré-registrados (`813da75`) e aplicados (`9552bab`): inventários,
  fluxos por fase, holdups e formas de onda entram em `settled`.
- OSC ISOTHERMAL reproduz bit a bit o bloqueio em 223,6445 s: selo líquido na base
  do riser e Gg de junção → 0 → CLOSURE_DOMAIN. Instante não converge em h/dt
  (198,7–249,4 s). BLOCKED.
- SS1 (face 53) e SS3 (célula 69, raiz em u_l=0) mapeados: ausência de estado no
  domínio constitutivo declarado, não falha de busca/globalização. BLOCKED.
- `junction_trace='STEADY'` (`fab19c6`, opt-in): remove erro de 29% do Gg
  estacionário na junção; não desbloqueia SS1 (78,84 s) nem OSC-ISO (223,65 s).
- BLAS/LAPACK desta máquina = Intel MKL via alternativas.

---

## Atualização: correções P0 e qualificação P1,19/11/2026

Branch `audit/p0p1-20261119`, worktree `PRIMS-F-p0p1-20261119`, base remota
`00df4c2`; main local4572f95 e auditoria6019277 preservadas. Operador final
**1603419806f5cc2db62fd2e326877ee232bd8df0**. Commits posteriores são
ferramentas/evidência/documentação, sem mudança de scr/Makefile.

Leia [QUALIFICATION_P0P1.md](QUALIFICATION_P0P1.md) e
[índice de ferramentas](../validation/diagnostics/p0p1_20261119/README.md).
Implementados: partição homogênea, EOS/feed explícitos, IC local-volume,
traço com fontes e modelo puro optativos, inventário inicial declarado,
composição externa no refluxo, guarda de transição932, telemetria aceita.
Defaults preservados;20 programas Fortran debug/release e110 Python PASS,
mais CLI e comparações byte a byte. Último OSC/MASS1603419 reproduz18aa7f7
até2400 s; manter SHA de cada evidência, não reatribuí-las.

Controle2400 s e seis balanços tol_res1e-10 PASS; tol_res1e-8 FAIL, sem
relaxar1e-6/M0. EOS isotérmica passa no controle, mas OSC falha~223,64 s.
SS1 BLOCKED~78,5768 s FACE53; SS3~97,1319 s CELL69. Traço com fontes antecipa
a falha SS1~51,1994 s: não promovê-lo como cura nem atribuir causa única ao BC.

Campanha comum nova congelada18aa7f7: N51/101/201/401 por trecho, três dt e
caso cruzado. Sete histórias concluídas com dez ciclos acomodados; N401 até900 s
da nova IC, não2400 s recalculados por malha. Últimas diferenças de amplitude
4,0189% em h e10,3455% em dt: **FAIL** ao alvo1%; período0,1702%/0,3372%.
42 balanços/M0≤9,442e-9. TIMEOUTs e caudas brutas preservados; composição
de análise auditada sem status fictício. Campos/frentes geométricos não provam
severe slugging; validação física SS1/SS3/OSC NOT_VERIFIED.

Resultados completos: `/home/leonardoab/Documentos/PRIMS-F-p0p1-results-20261119`.
Análise final: `refinement_composite_final_v2`, `refinement_analysis_final_v2`,
`refinement_spatial_final_v2`; índice de77 execuções e hashes em delivery_run_index.
Não misturar05ad799/490936a. Chexal contrafluxo inclinado, comutação BURR15,
transição misto–puro e promoção MUSCL/SDIRK2 continuam bloqueados/não qualificados.

Usuário autorizou publicar MR ao final: abrir **draft para main**, sem merge.
A restrição anterior de não publicar referia-se à etapa histórica abaixo.

---

## Atualização: auditoria P0 dos contornos, 19/11/2026

Branch local `audit/boundary-contract-20261119`, base `2c3e3af`; worktree
`/home/leonardoab/Documentos/PRIMS-F-boundary-audit-20261119`.
Escopo vigente: inspeção/instrumentação/testes/protótipos; **não alterar solver,
física ou defaults sem aprovação**. Nenhum push/merge nesta etapa; main intacta.

Leia primeiro [BOUNDARY_CONTRACT_AUDIT_20261119.md](BOUNDARY_CONTRACT_AUDIT_20261119.md)
e seus detalhes. Produção e Makefile não mudaram; binário SHA256
02ce51462ec3c954cec9364b17444b7279be72ec150f87e307f1b5fc8dd0a4c3.
Protocolo:08cd4a5; instrumentos:4ffe7b4; controles/manifestos:957eaa4.

Demonstrados: massa líquida fixa difere do contrato Ql com EOS compressível;
controle hidrostático não preservado pela pressão central usada na face;
MATCHED horizontal desnecessário quebra invariância da partição no momento.
Protótipos volume/partition corrigem apenas seus controles; permanecem externos.
Jacobiano completo de contorno passou; contornos externos são admissíveis nas
propostas dos replays que falham em FACE53(SS1) ou CELL69(SS3). Não inferir causa
histórica/global dos contornos a partir dessa localização.

Dados: `/home/leonardoab/Documentos/PRIMS-F-boundary-results-20261119`.
Onze execuções com manifestos; janelas OSC120s v1/v2, checkpoints atômicos,
983 estados exatos de extremidade por variante; seis balanços<=1,28e-8.
Semi-excursão muda−0,01059% no protótipo Q; só quatro intervalos entre picos.
Não atribuir essa evidência a dez ciclos, convergência ou validação física.
SS1/SS3 continuam BLOCKED; OSC não ganhou qualificação experimental.
Reversão de reservatório, NSCBC/Riemann não linear com fontes e evolução
exatamente monofásica continuam abertos. Não extrapolar Chexal à catenária.

Relatórios/campanhas anteriores abaixo são preservados com seus próprios SHAs.

---

# Estado para continuação no Codex


## Atualização da qualificação — 19/11/2026

- Continuação local: `audit/qualification2-20261119`, worktree
  `/home/leonardoab/Documentos/PRIMS-F-qualification2-20261119`.
- Leia [QUALIFICATION2_RESULTS_20261119.md](QUALIFICATION2_RESULTS_20261119.md)
  e o índice `validation/diagnostics/qualification2_20261119/delivery/index.json`.
- Operador novo `a179e51`: globalização ACTIVE_SET opt-in, experimental;
  LINE_SEARCH segue padrão. Release/debug, 15 programas Fortran, 103 testes
  Python dos analisadores, 21 checks CLI e 5 de telemetria aprovados.
- Controle estável novo 2400 s reproduz byte a byte os campos e seis balanços
  do 69813ee/tol 1e-10. SS1/SS3 seguem BLOCKED: com tol 1e-10 a conservação
  passa nas trajetórias registradas, mas SS1 sofre TIMEOUT perto 78,578 s e
  SS3 para perto 97,132 s. Replays específicos não qualificam os regimes.
- OSC usa freeze separado 69813ee: N51/101/201/401 e dt.125/.0625/.03125
  completaram 3600 s, dez intervalos acomodados e balanços PASS. Amplitude
  ainda muda 4,013% com h e10,318% com dt: convergência 1% FAIL.
- Seis sensibilidades estáticas + duas extensões 7200 preservadas. jg+
  com tol 1e-8 falha inventário; estudo separado tol 1e-10 passa (3,383e-8),
  sem período qualificado. AUTO_BURR15 continua apenas diagnóstico.
- Nenhum regime foi validado experimentalmente. Convergência, frentes
  materiais/observação experimental e continuação de domínio seguem abertas.
  Não extrapolar Chexal vertical; não escolher parâmetros para forçar ciclos.
- Todos os solvers/campanhas desta continuação terminaram; dados externos
  em `/home/leonardoab/Documentos/PRIMS-F-qualification2-results-20261119`.
- PR#2 foi incorporado externamente às 15:38:32UTC, merge e4c6aeb, árvore
  igual a ee 5810e. Não houve push/merge por esta execução; main local 4572f95
  foi preservada. O PR fechado não pode continuar draft.

O estado histórico abaixo permanece preservado.


## Onde continuar e o que foi preservado

Repositório `alegrettiLeonardo/PRIMS-F`; PR #1 incorporado em `4572f95`.
Base desta continuação: `origin/audit/chexal-continuation-20261118`, `05ad799`.
O checkout `/home/leonardoab/Documentos/PRIMS-F` permaneceu limpo em `main`.
As alterações estão no worktree `/home/leonardoab/Documentos/PRIMS-F-chexal`,
branch `audit/chexal-implementation-20261118`. Confira status/refs antes de agir;
não faça reset nem descarte alterações locais.

No Windows, o endereço é `\\wsl.localhost\weg-linux\home\leonardoab\Documentos`.
Comandos usados: `wsl -d weg-linux --user leonardoab --exec sh -c ...`.
O perfil de login `sh -lc` não foi necessário; a distribuição Ubuntu-24.04
não contém este projeto. O fetch WSL falhou na rede; a referência foi trazida
de clone GitHub verificado no Windows, sem alterar `main`.

## Correções e implementação já realizadas

- `47433f8`: alpha-tail integrado **antes** de mudar física. O0/O3: 55 guards,
  398 checks estacionários por versão, 101 registros antigos idênticos; revisão
  O2: 129 contratos. Erro relativo máximo nas raízes novas `3,263e-13`.
  Não amplia o domínio de Bhagwat. Evidência em
  `validation/diagnostics/alpha_tail_integration_20261118`.
- `db8d47c`: `prior_evidence.json` recuperado do ZIP local com SHA original
  `f88afc885178f1c3456ed0d03c9177566939b7ab90edf77ce77f411ae169af89`.
  A ausência inicial da branch permanece registrada como lacuna resolvida.
- `ee4b7c6`: Roe interpola `(U,theta)` no caminho; MATCHED continua no ângulo
  do oleoduto. 315 checks específicos; snapshot SS3 antigo status14 passa0.
  A identidade inclui `integral(F_theta*dtheta)`; não se alega propriedade Roe
  exata para a integral de `F_U` isolada. Evidência em `roe_geometry_20261118`.
- `3096c3b`: núcleo Chexal1992 em SI, ar–água, Reynolds assinados, CCFL e ramos,
  referências independentes mpmath60. Núcleo:139 checks diagnósticos.
- `40a7d44`: integração de residual, primitivas, derivadas/Jacobianos,
  estacionário, contorno e junção; `868eeb9`: fixture adicional do ramo baixo.
  `closure_riser=5` é CHEXAL_1992, `6` HIGH, `7` LOW; Bhagwat permanece3.
- Análise: seleção explícita de coortes OSC e bloqueio de mistura de fontes,
  fechamento/EOS/parâmetros. NumPy1/2 suportados no integrador trapezoidal.

- `b0d33cb`: derivada Chexal em velocidade positiva minúscula, com stencil
  unilateral na mesma peça e guarda bilateral adaptativa. Referência independente
  mpmath60, 87 checks de cauda/guarda e 21 de referência; replays antes/depois
  distinguem erro numérico da proposta fora de domínio.
- `490936a`: singularidade/erro numérico propagados na busca de velocidades;
  CCFL exige interioridade, resíduo e máximo local. Busca mal resolvida retorna
  NUMERIC, sem produzir uma dobra espúria nem fallback cocorrente na singularidade.

Última checagem integrada: **3447 verificações Fortran em 12 programas e 19 testes
Python aprovados**, mais build release. `make test FC=gfortran LIBS='-llapack -lblas'`
e `python3 -m unittest discover -s tests -p 'test_validation_evidence.py' -v`.
Compiler WSL: GNU Fortran 13.3.0. Evidência final de código em
`validation/diagnostics/chexal_ccfl_status_20261118`; a evidência anterior
3331/10 permanece em `chexal_integration_20261118`. CI do commit 490936a:
SUCCESS, run 44390781711. Verificação numérica **não é validação experimental**.
O PR #2 permanece draft; a branch remota continua `audit/chexal-continuation-20261118`.

## Contratos físicos e limites que não podem desaparecer

Leia `CHEXAL_1992_IMPLEMENTATION.md` (fontes/equações),
`CHEXAL_1992_INTEGRATION.md` (operadores/unidades/status) e
`CHEXAL_REMAINING_LIMITS.md` (continuação local, busca finita e CCFL mal resolvida).

Chexal1992 p. 262 admite contracorrente **vertical**, gás ascendente e líquido
descendente. P.264 restringe horizontal a cocorrente. P.268 distingue C3 HIGH
e LOW e exige informação de seleção. Não usar variantes1997 ou autorizar
contracorrente inclinada: a catenária D não tem seção vertical.

O residual é `alpha*(C0*(jl+jg)+Vgj)-jg`, sem divisão pelo fluxo total.
AUTO detecta alternativas CC verticais; IDs 6/7 declaram ramo, e a recuperação
revalida a raiz contra o ramo alfa. Enumeração finita não prova inexistência de
pares de raízes/tangências não amostrados. CCFL retorna status de dobra ou limite
excedido; erros numéricos não são convertidos em NO_ROOT.

Derivadas preservam a assinatura constitutiva e recusam quinas. Os testes
exercitam j=0, orientação invertida, escala, U–primitivas, derivadas no mesmo
ramo, conservação e espectros reais; nenhum espectro foi reparado. Inventário
ausente tem recuperação e fluxo exatos. Fluxo nulo isolado exige informação
de inventário para selecionar alfa0/1; o Jacobiano bifásico completo no endpoint
de fase ausente é recusado, sem modo artificial.

**MATCHED/Roe com gás negativo continua sendo um impedimento separado.**
Replay de cinco propostas Newton preserva as 48 células admissíveis, mas falha
na junção; 15 replays dos três seletores Chexal recusam o traço horizontal.
Não foi aplicada barreira/projeção de gás nem ampliação de domínio. Consulte
`validation/diagnostics/chexal_junction_20261118` e os diagnósticos históricos.

SS3: dissertação Tabela 6.7 p. 136 informa 26 s; Baliño 2010 Tabela 3 p. 653, caso 11,
informa 76 s. A divergência permanece explícita, sem ajuste de parâmetros.
OSC/SS3 podem manter penetração gasosa: bloqueio completo não é requisito
universal, e oscilações isoladas de pressão não estabelecem slugging validado.

## Campanhas por versão

A campanha histórica de 05ad799 permanece preservada. As duas repetições antes
interrompidas completaram 2400 s no worktree `PRIMS-F-baseline-20261118`, sem
alpha-tail/Chexal: N201+201/dtmax 0,125 e N51+51/dtmax 0,03125, zero passos
rejeitados. Períodos 23,345470 e 23,344185 s. Dez intervalos finais acomodados
nos 13 canais; convergência das amplitudes ainda não demonstrada: +9,725% no último refino h e
+11,505% no último refino dt. `validation/baseline_repeat_20261118` guarda
métricas, hashes e manifesto do ZIP local. Históricos usam compilador 14.2;
repetições 13.3, diferença explicitada. Não há restart por checkpoint validado.

A primeira comparação usa o freeze `7321e67` em `PRIMS-F-comparison-20261118`:
13 tentativas, 6 COMPLETED e 7 FAILED, nenhum timeout. Inclui ambos os controles
estáveis até 2400, OSC Bhagwat até 2400 com refinos h/dt e extensão grossa até 3600.
Na extensão, dez ciclos finais: T=23,108641 s; semi-amplitude 9909,563 Pa;
variação 0,006414%. Há dependência importante de malha e passo. Falhas Chexal
SS3/OSC nessa versão incluíam piso numérico da derivada, documentado e corrigido
em b0d33cb; não atribuir esses dados ao código corrigido. Relatório e ZIP:
`validation/comparisons/frozen7321e67_20261118`.

A comparação homogênea final foi concluída no worktree separado
`PRIMS-F-comparison-final-20261118`, detached `490936a`: 13 execuções, seis completas,
sete falhas, nenhum timeout. Ambos os controles estáveis chegam a 2400 s;
OSC Bhagwat conclui 2400 com refinos separados e 3600 na extensão. Nos dez ciclos
finais da extensão, T=23,108641 s, semi-amplitude=9909,563 Pa;
todos os 13 canais passam o critério 1%, mas a convergência da amplitude com h/dt não foi demonstrada.
SS1 falha no traço gasoso negativo MATCHED. SS3 Bhagwat retorna NO_ROOT local;
Chexal SS3/OSC/refinos recusam propostas fora do domínio inclinado, já sem o
piso artificial de derivada. Não interpretar propostas recusadas como reversão
física aceita. Fontes e parâmetros permaneceram congelados; consulte
`validation/comparisons/frozen490936a_20261118` e o relatório consolidado
`docs/PRIMSF_CONTINUATION_VALIDATION_20261118.md`.

## Limites e trabalho científico restante

As análises separadas de malha/passo, dez intervalos, 13 canais e balanços estão
arquivadas. A convergência de amplitude e a validação experimental continuam
abertas. Raízes/CCFL usam busca finita; continuação local não define transição
física através da dobra, e o Jacobiano bifásico em fase ausente permanece recusado.
Falhas de domínio na catenária não autorizam estender Chexal vertical nem
ajustar entradas para forçar slugging. Manter PR draft até qualificação física.

Os PDFs e imagens de páginas permanecem fora do Git. Fontes conferidas, hashes,
páginas e a desambiguação pontual de C10 pelo manual primário RELAP 1995 estão
na nota de implementação. O candidato alpha-tail histórico pode ser reproduzido
no worktree `PRIMS-F-roe-review-20261118`/commit47433f8; seu runner exige o hash
exato anterior/candidato e não deve ser aplicado à árvore já modificada por Chexal.

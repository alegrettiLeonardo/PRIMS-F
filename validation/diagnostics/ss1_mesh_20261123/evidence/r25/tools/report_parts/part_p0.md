## 2. P0 — Consolidação da R24

### 2.1 R24_SS1_BASELINE (P0.1) — PASS

`baselines/R24_SS1_BASELINE.json` (gerado por `tools/p01_r24_baseline.py`, sem corrida nova): commits `9046dd2`,
`39c461a`, `ce88f12` e `main` intocada; SHA256 completo de todos os binários `prims_f_r24*`; toolchain (gfortran 13.3,
OpenBLAS/LAPACK); sete grupos com 38 corridas de referência, todas com manifesto (SHA256 do manifesto, run_uid, git
sha, binário e seu SHA256, SHA256 do deck e do corpo do deck, deck base, parâmetros efetivos lidos pelo solver,
opções, estado inicial/restart, término e tempo alcançado):

| Grupo | Corridas | Observação |
|---|---|---|
| 1 EOS histórica | R4w_DEFAULT, R4w_SUB17, R4w_LIM18, R4w_BEN_T30 | regressão final R24 (R18/R22 robusto) |
| 2 Burr, contornos constantes | BCREF_E_N51, T2_F_dt0.0625, T4_E/F_dt0.015625, S3_F/H_N201, P04_9621_EXT | estado de 414 s e convergência |
| 3 contornos tabelados R23 | DOE_C1…C4 | Fig. 10 digitalizada |
| 4 equipamentos genéricos R24 | S_SEP_*, S_FEED_*, SM_* | sensibilidade sintética |
| 5 DOE D1–D4 | D1_CONST, D2_SEP, D3_FEED, D4_BOTH | |
| 6 FLUX/GAS | P11W_FLUX_GAS, P11W_EXT, P11X_FG, P11X_FW, G1_BCREF_GAS | |
| 7 casos BBN adicionais | IND_T4C8 (+_R), IND_T4C11 | **Tabela 4 do BBN 2010, casos 8 e 11** (catenária de Wordsworth) |

### 2.2 EQUIPv01 e o novo registro CRANv001 (P0.2) — PASS

O restart dos equipamentos guarda os estados n e n−1 (histórico BDF2), as pressões aceitas, os acumuladores do balanço
acoplado e os coeficientes (recusa arquivo de outro modelo ou parâmetros diferentes). O modelo novo acrescenta o
registro `CRANv001` (estados n e n−1 de M_g104, M_l104, M_g101, integral e filtro do PID de nível, posição da V126,
integral do PI de pressão, posição da válvula de vent, p_S101 aceita; coeficientes K_v, C_g, C_v, p_sp, V_s, z₀),
gravado depois do `EQUIPv01` e exigido quando `separator_model='CRANFIELD'` (um arquivo `DYNAMIC` é recusado pela
diferença de coeficiente; um arquivo `CRANFIELD` lido por outro modelo é recusado pela marca de fim). Verificação com
o binário r25b (`analysis/q25_summary.txt`):

| Caso | Retomada | Resultado |
|---|---|---|
| Euler, 414 → 444 s | do 3º arquivo de restart (passo 6805) | monitor, equipment, **cranfield**, conservation, fields, boundary, junction, checkpoint **bit a bit** |
| BDF2 + RESTART, 414 → 444 s | idem | idem **bit a bit** (inclui histórico BDF2 dos controladores) |
| ciclo completo com blowdown e remapeamento de saída | de vários arquivos da corrida E6 | ver § 4.5 |

### 2.3 Acoplamento conservativo (P0.3) — PASS

Balanço acoplado (sistema = oleoduto–riser + S104 + S101; entradas: alimentação; saídas: vent e V126) com o esquema do
passo: máx. |erro| 6,8·10⁻¹³ kg (líquido) e 1,4·10⁻¹³ kg (gás) em Euler; 2,6·10⁻¹² / 5,4·10⁻¹⁴ kg em BDF2 (30 s com
golfada). Fluxo da face de saída = entrada do S104 (mesmo número, condensação estática); linha S104 → S101 e
S101 → vent com sinais opostos nos dois vasos; teste unitário: inventário = Σ(entrada − saída) discreto a 3·10⁻¹⁶
(Euler) e 7·10⁻¹⁶ (BDF2) relativos. Jacobiano por DF do resíduo completo a 436 s (306 colunas, nenhuma falha): máx.
relativo 1,24·10⁻⁶ (erro da própria referência 3,3·10⁻⁵), células de contorno 4,1·10⁻¹⁰ — mesma ordem da R24
(8,3·10⁻⁷ com o separador genérico, 1,4·10⁻⁶ com contorno constante). O momento distribuído não é alterado: os
equipamentos atuam só na pressão de saída e nos fluxos de massa da face (o remapeamento de saída transfere massa
para o S104, contabilizada).

### 2.4 Opção GAS (P0.4) — mecanismo documentado; correção da R24

1. **Correção da R24.** Na falha 3625 da fixture P11V (66,5668 s) a primeira célula do riser tem U2 = 4,5·10⁻²⁹³ e
   α ≈ 1,2·10⁻²⁸⁹: são números binary64 **normais** (mínimo normal 2,2·10⁻³⁰⁸); a R24 os chamou de "denormal" e
   atribuiu a falha ao "underflow" do estado — impreciso. O estado é representável; o que perde representabilidade
   são grandezas derivadas, proporcionais a α vezes outras grandezas pequenas.
2. **Experimento de armadilha (novo).** Variante de diagnóstico (cópia dos fontes; a worktree não foi tocada) com
   `ieee_set_halting_mode(ieee_underflow, .true.)` ativado só no início do laço temporal (uma armadilha global dispara
   no `exp(−x²)` benigno da perturbação inicial, `main.f90:768`):

   | Corrida (P11V desde t = 0, EOS histórica, FLUX + 4 correções da R23) | Primeiro underflow do laço | Resultado |
   |---|---|---|
   | limite `WAVE` (padrão) | **55,94 s**, `module_jacobian.f90:53` (`DFduj` ← `point_state` ← `t1_eig` ← solver da junção T1 com líquido à esquerda): produto m_g·rhs_f com m_g = αρ_g | (a falha 3625/9625 ocorre 10,6 s depois) |
   | limite `GAS` | **nenhum até 70 s** | completa 70 s |

   O underflow é a assinatura da drenagem numérica do limite acústico: com `GAS` nenhuma operação de ponto
   flutuante do laço sai da faixa normal em 70 s; com `WAVE` os produtos das grandezas do gás da junção começam a
   cair abaixo de 2,2·10⁻³⁰⁸ ainda durante a vedação e a avaliação da face falha (1625) quando a própria massa de gás
   está a ≈ 15 ordens dos subnormais.
3. **Retomada do estado aceito da falha** (`restart.dat` da P11V em 66,5668 s) com a mesma armadilha: o **primeiro
   underflow é α²** na derivada do fechamento de Bendiksen, `module_closure_law.f90:491` (dF/du_g = −α + α²C0),
   chamado por `DFduj` (`module_jacobian.f90:64`) ← `point_state` ← face do riser ← `prepare_dissipation`
   (`module_simulate_pipe_riser.f90:229`), isto é, exatamente na etapa em que a corrida morre com 9625 = 8000 + 1625.
   Com α ≈ 1,2·10⁻²⁸⁹, α² ≈ 10⁻⁵⁷⁸ não é representável; em valor o termo é desprezível (α C0 ≈ 10⁻²⁸⁹ relativo), de modo
   que **a perda de representabilidade começa pelos termos de 2ª ordem em α do Jacobiano e da estrutura característica**.
   A operação que de fato produz a recusa 1625 está a jusante na mesma cadeia (montagem do Jacobiano de face /
   decomposição característica com entradas entre 10⁻²⁸⁹ e 10³) e **não foi isolada** pelo método da primeira armadilha
   (exigiria continuar após armadilhas benignas): NOT_VERIFIED para esse sub-item.
4. **Drenagem por passo** (derivação, § 5.1): numa célula sem entrada de gás e com o limite ativo numa face,
   U2ⁿ⁺¹ = U2ⁿ/(1 + βΔt/Δx); com β = WAVE ≈ 380 Δx/Δt o gás cai 10²¹ a cada 0,5 s (R24) — 1/380 por passo é uma
   velocidade de esvaziamento ~ acústica sem significado físico; com β = GAS a mesma razão usa a velocidade do gás.
5. Deck e discretização da corrida T = 72,79 s (R24, `P11W_FLUX_GAS`): EOS **histórica** (barotrópica, C_g = 343 m/s),
   Euler, N51, Δt_max 0,0625 s, Roe, SUBCELL + HEAD, as quatro correções da R23 — não é a referência isotérmica de Burr
   (A/B isotérmico: 78,46 contra 77,19 s, R24 G1). `GAS` permanece experimental (§ 5.1).

# R27.8 — Distinção física OSC × SS3 (P3.8)

BBN (2010, seção 8) não distingue SS3 de OSC. A distinção é uma extensão do PRIMS-F e precisa ser demonstrada. A
inércia da mistura, sozinha, não é prova. O classificador congelado (`49f92667…`, blowdown de 30 % do inventário
máximo) não foi alterado. Sua sensibilidade está em [CLASSIFIER_SENSITIVITY](CLASSIFIER_SENSITIVITY.md).

## 1. Nível linear: modos dominantes do estacionário (J_FULL, controle C5, N51, mesmo operador nos quatro casos)

Fonte: [GLOBAL_EIGENVALUE_ANALYSIS.csv](GLOBAL_EIGENVALUE_ANALYSIS.csv) e `r278/linmap/L8S_*_N51.JFULL.sens.json`
(`r278_modal_sens.py`).

| caso (regime exp.) | σ (1/s) | T (s) | σT (crescimento por ciclo) | e^{σT} | energia no oleoduto | U1/U3 do autovetor | participação da junção na sensibilidade | κ |
|---|---|---|---|---|---|---|---|---|
| T4C20 (STABLE) | −0,0041 | 24,5 | −0,10 | 0,90 | 1,6e-4 | 0,20/0,80 | 9,0 % | 3535 |
| T3C17 (OSC) | +0,0117 | 23,9 | +0,28 | 1,32 | 2,1e-4 | 0,19/0,81 | 10,3 % | 3749 |
| T3C02 (SS1) | +0,0698 | 41,1 | +2,87 | 17,6 | 1e-4 | — | — | — |
| T3C11 (SS3) | +0,0742 | 49,1 | +3,65 | 38,4 | 2,4e-5 | 0,16/0,84 | 12,9 % | 4016 |

Leitura:

1. **Dois ramos distintos.** STABLE e OSC estão no mesmo ramo modal: T ≈ 24 s, fracamente amortecido ou
   amplificado, com σ próximo de zero (σ_∞ de T4C20 ≈ 0, GLOBAL_STABILITY_DERIVATION §5). SS1 e SS3 têm um modo
   dominante de período ~2× maior (41–49 s) e taxa ~6× maior. A amplificação por ciclo é 18–38 vezes, contra 1,3 no
   OSC. A instabilidade de golfada severa é forte, e a do OSC é uma bifurcação fraca perto da margem neutra.
2. Nos dois ramos o modo está localizado no riser (energia no oleoduto ≤ 2e-4), com a mesma composição do autovetor
   (U3 = fluxo de quantidade de movimento ≈ 0,8). A diferença entre os ramos não é de localização. Ela está no
   período, que segue o tempo de enchimento do riser, e na taxa.
3. O critério linear que separa OSC de SS3 neste conjunto é |σT| ≲ 0,3 (OSC) contra σT ≳ 2,9 (SS1/SS3). **Isso é uma
   observação em quatro casos, não um critério qualificado.** Não foi feita continuação paramétrica, e o limite não é
   usado em nenhuma classificação.
4. A distinção linear não garante a distinção não linear: o OSC simulado (T3C17) cresce até formar um selo e satura
   em SS2 (OSC_T3C17_ROOT_CAUSE §1). No ciclo limite simulado, OSC e SS3 **não** se distinguem pelo mecanismo de
   bloqueio. O que os distingue é a fração bloqueada e o inventário expulso (§2).

## 2. Nível não linear: ciclo limite com a configuração final K_R

As corridas KE_* da q17 (K_E) foram substituídas pela correção causal: K_E → K_F → K_R. O nível não linear é lido das
corridas K_R da q21/q22 (`prims_f_r278_k`).

- Descritores: classificador congelado e
  [CLS_SENS_KR.json](../../validation/diagnostics/ss1_mesh_20261123/evidence/r278/classifier/CLS_SENS_KR.json)
  (L_s, fração do líquido do riser expulsa no blowdown, tempo bloqueado).
- Amplitude: p-p de P_b em `monitor.csv`, em janelas de 2T contadas a partir do fim. A razão é entre a última janela
  e a anterior.
- Período: [FIVE_REGIME_VALIDATION_MATRIX.csv](FIVE_REGIME_VALIDATION_MATRIX.csv).

| caso (exp.) | corrida | término | rótulo congelado | gás na base | blowdown | L_s/s_t | T sim / exp (s) | P_b médio (bar) | p-p últimos 2T (bar) | razão p-p |
|---|---|---|---|---|---|---|---|---|---|---|
| T3C17 (OSC) | KR_T3C17_N51 | FAIL 284,33 s | pre:INDETERMINATE (4 ciclos) | **contínuo** (0 s bloqueado; ṁ_g,base ≥ 5,3e-4 kg/s) | 6,5 % | 0 | 23,84 / 21,8 | 2,936 | 0,100 | **1,63** |
| T3C17 (OSC) | KR_T3C17_N101 | FAIL 260,45 s | pre:INDETERMINATE | contínuo | 8,3 % | 0 | — | 2,938 | 0,123 | **1,77** |
| T3C17 (OSC) | KR_T3C17_N51_DT2 | FAIL 260,58 s | pre:INDETERMINATE | contínuo | 7,2 % | 0 | — | 2,936 | 0,103 | **1,71** |
| T4C18 (OSC) | KR_T4C18_N51 | COMPLETED 600 s | **SS2** (14 ciclos) | bloqueado em todo ciclo (188 s) | 25 % | 0,507 | 29,90 / 28,5 | 3,602 | 0,258 | 1,00 |
| T3C11 (SS3) | KR_T3C11 | FAIL 97,02 s | pre:INDETERMINATE (0 ciclos) | bloqueado 35,9 s | — | — | — / 76 | 2,785 | 0,644 (até 97 s) | — |
| T3C12 (SS3) | KR_T3C12_N51 | COMPLETED 600 s | INDETERMINATE (2 ciclos) | bloqueado em todo ciclo (479 s) | 69 % | 1,590 | 118,16 / 94,6 | 2,797 | 0,708 | 1,00 |

Leitura:

1. **OSC, T3C17.** O transiente tem a assinatura física de OSC: gás passa continuamente pela base, sem bloqueio; o
   blowdown é fraco (6–8 % do líquido do riser); o período fica 9 % acima do experimental. A amplitude, porém,
   **cresce** (×1,6–1,8 a cada ~48 s, nos três níveis) e não satura antes de o fechamento estratificado sair do
   domínio, com p-p ~0,1 bar (CRITICAL_FAILURES §3.9). O crescimento é da mesma ordem que o previsto pela análise linear
   (σ_∞ = 0,0153 ± 0,0012 1/s, [OSC_T3C17_ROOT_CAUSE](OSC_T3C17_ROOT_CAUSE.md) frente E: e^(σ·2T) ≈ 2,1). O ciclo limite de OSC **não é atingido**. Não se sabe se a saturação
   ocorreria com o fechamento estendido: é a decisão de modelagem.
2. **OSC, T4C18.** O modelo produz um ciclo limite estacionário (razão p-p 1,00), mas **com bloqueio da base em todo
   ciclo** e golfada curta (L_s/s_t = 0,51). É SS2, e não OSC. O período concorda (29,9 contra 28,5 s), e o que diverge
   é a penetração de gás. Erro de regime **de modelo** na configuração K_R; a convergência em malha deste caso não foi
   demonstrada.
3. **SS3, T3C11.** A corrida para em 97 s, antes do primeiro ciclo completo, por MODEL_DOMAIN_LIMIT na reabertura
   da base. Não há nível não linear a comparar.
4. **SS3, T3C12.** Ciclo limite estacionário de grande amplitude (0,71 bar p-p), com bloqueio em todo ciclo, golfada
   mais longa que o riser (L_s/s_t = 1,59) e blowdown vigoroso (69 %). O período fica 25 % acima do experimental. O
   rótulo é INDETERMINATE só porque cabem 2 ciclos de 118 s na janela de 600 s fixada antes. *Inferência não
   verificada:* os descritores são os de SS1, e não os de SS3. Mesmo com horizonte maior, o acerto de SS3 não é
   esperado.

**Distinção OSC × SS3 no nível não linear: NOT_DEMONSTRATED com K_R.**

- Nenhum dos dois OSC reproduz um ciclo de OSC sustentado: T3C17 sai do domínio com a amplitude crescendo, e T4C18
  dá SS2.
- Nenhum dos dois SS3 dá SS3: T3C11 sai do domínio, e T3C12 tem assinatura de golfada bloqueante longa.
- A distinção linear (§1: dois ramos modais) continua válida. A diferença física medida no transiente é qualitativa:
  gás contínuo e blowdown fraco no OSC (T3C17), contra bloqueio e blowdown forte nos SS3 (T3C11 antes da parada,
  T3C12). O modelo não transforma essa diferença em rótulos corretos.

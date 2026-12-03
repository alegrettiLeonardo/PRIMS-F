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

## 2. Nível não linear: ciclo limite com a configuração final K_E

(completado com KE_T3C17_N51, KE_T3C11 e KE_T3C12_N51 da q17: penetração contínua de gás, inventário líquido,
expulsão, intensidade do blowdown, modulação, frequência, amplitude, transporte de gás e velocidade da frente,
extraídos dos ciclos do classificador congelado e de `monitor.csv`/`front.csv`)

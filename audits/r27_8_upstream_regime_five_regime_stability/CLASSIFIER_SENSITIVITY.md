# R27.8 — Sensibilidade do classificador (P5.8)

## 1. Classificador congelado

`validation/diagnostics/ss1_mesh_20261123/evidence/r277/tools/r277_classify5.py`, critérios `R277_FIVE_REGIME_V1`, hash
`49f92667…`. Nenhuma corrida da R27.8 altera esse arquivo. Toda classificação oficial (matriz de validação, matriz de
confusão) usa só ele. Esta auditoria roda o mesmo código com cópias perturbadas dos critérios, dentro de um processo
separado (`evidence/r278/tools/r278_cls_sens.py`), e nunca substitui o rótulo congelado.

## 2. Estudo pré-registrado

**Definido e versionado antes de inspecionar qualquer corrida das filas q11/q12** (K8_T3C17_*, K8_T4C07_*,
K8_T4C20_*, K8_T3C12, K8_T4C18, K8_T4C03). O commit que introduz este arquivo precede os resultados.

### 2.1 Perturbações (uma de cada vez, em torno do valor congelado)

| id | família | critério | congelado | perturbado |
|---|---|---|---|---|
| S1a / S1b | limiar | bloqueio: vazão de gás na base ≤ ε · média de entrada | ε = 1e-4 | 1e-5 / 1e-3 |
| S2a / S2b | limiar | duração mínima do bloqueio por ciclo | max(1 % T, 1 s) | max(0,5 % T, 0,5 s) / max(2 % T, 2 s) |
| S3a / S3b | limiar | STABLE: p-p de P_b no último quarto | 0,005 bar | 0,0025 / 0,010 bar |
| S4a / S4b | limiar | blowdown vigoroso (OSC × SS3) | 30 % do líquido do riser | 20 % / 40 % |
| S5a / S5b | limiar | ciclos sustentados com a mesma assinatura | 5 | 4 / 6 |
| S6a / S6b | limiar | oscilação não decaindo: p-p último / penúltimo quarto | ≥ 0,5 | ≥ 0,3 / ≥ 0,7 |
| S7a | janela | início da janela | max(25 % t_fim, 150 s) | max(50 % t_fim, 300 s) |
| S7b | janela | duração da janela | até t_fim | descarta o último quarto da janela |
| S8a / S8b | medição | resolução temporal da saída | todas as linhas do `monitor.csv` | 1 em 2 / 1 em 4 |
| S9 | medição | sinal da vazão de gás | unilateral (g ≤ ε ḡ_in: refluxo conta como bloqueio) | bilateral (\|g\| ≤ ε ḡ_in) |
| S10 | medição | ruído | nenhum | p_b + N(0; 1e-4 bar), ṁ_g,base · (1 + N(0; 1e-3)), semente 20261203 |

O limiar físico L_s/s_t = 1 (SS1 × SS2) **não** é perturbado: é a definição do regime. A robustez dessa fronteira é
tratada como incerteza numérica de r = L_s/s_t em [SS1_SS2_BOUNDARY_UNCERTAINTY](SS1_SS2_BOUNDARY_UNCERTAINTY.md),
com métricas fixadas no §2.4.

Robustez à malha, à variação de ciclo e a eventos de bloqueio é avaliada aplicando o classificador congelado às
corridas N51/N101/N201 e Δt, Δt/2, Δt/4 já previstas em q11 (sem perturbação do classificador).

### 2.2 Conjunto de corridas (fixado agora)

Todas as corridas que entram em `FIVE_REGIME_VALIDATION_MATRIX.csv` (candidata K e controles), mais os controles
C5_* e V5_* da R27.7 e J0/J3 de T3C02. Corridas que pararam (FAIL) entram só com o comportamento antes da parada
(`pre:`), separado das completas.

### 2.3 Regra de veredito (fixada agora)

Contagem sobre os pares (corrida COMPLETED, perturbação):

- **PASS**: nenhuma perturbação da família *medição* (S1a, S1b, S8a, S8b, S9, S10) muda um rótulo, e pelo menos 90 %
  dos pares das famílias *limiar*/*janela* mantêm o rótulo;
- **PARTIAL**: alguma mudança de rótulo, mas todas em corridas cujo descritor decisivo está a menos de 10 % do
  limiar congelado (margem documentada por corrida), ou mudanças só para/de INDETERMINATE;
- **FAIL**: mudança de rótulo entre dois regimes físicos sob perturbação de *medição*, ou abaixo de 90 % nas famílias
  *limiar*/*janela* com margens maiores que 10 %.

Uma mudança de rótulo não autoriza alterar o classificador: o rótulo oficial continua o congelado, e a mudança é
relatada como fragilidade.

### 2.4 Métricas pré-registradas para r = L_s/s_t (P4.4)

Para T4C07 (K8_T4C07_J3_N51, _N101, _N201, _N51_DT2, _N51_DT4): r médio dos 5 últimos ciclos e desvio padrão entre
ciclos. Richardson/GCI só se as três malhas mostrarem convergência monótona com razão de convergência
0 < R = (r₂ − r₁)/(r₃ − r₂) < 1 (Celik et al. 2008). Caso contrário: faixa = [mín, máx] de r entre todos os níveis
(malha e Δt) ± 2 desvios-padrão entre ciclos. Se a faixa contiver 1, então `SS1_SS2_BOUNDARY_RESOLUTION = INCONCLUSIVE`.

## 3. Auditoria do sinal (P5.8: "não interpretar fluxo gasoso negativo como bloqueio")

O código congelado usa `blocked = mdot_g_base <= 1e-4 · média(mdot_g_in)`, uma desigualdade unilateral. Um refluxo de
gás na base (ṁ_g < 0) conta como bloqueio. `r278_cls_sens.py` reporta, por corrida, o tempo bloqueado, o tempo com
ṁ_g,base < 0 e o tempo com ṁ_g,base < −ε ḡ_in (refluxo que o teste bilateral S9 deixaria de contar). Fato já verificado
na R27.8, antes deste estudo: em C5/V5X_T3C17 a vazão de gás na base nunca fica negativa
([OSC_T3C17_ROOT_CAUSE](OSC_T3C17_ROOT_CAUSE.md) §1).

## 4. Resultados

**Execução.** `r278_cls_sens.py` foi rodado em 2026-12-06 sobre o conjunto final K_R (`prims_f_r278_k`): as 14
corridas K_R da matriz, 9 completas e 5 que pararam (`pre:`). As corridas K_E/K8 da q11/q12 foram substituídas pela
correção causal (frente F: não combinar configurações). O classificador congelado foi importado sem alteração
(`49f92667…`).

- Saída: [CLS_SENS_KR.json](../../validation/diagnostics/ss1_mesh_20261123/evidence/r278/classifier/CLS_SENS_KR.json).
- Contagem pela regra do §2.3:
  [CLS_SENS_KR_verdict.txt](../../validation/diagnostics/ss1_mesh_20261123/evidence/r278/classifier/CLS_SENS_KR_verdict.txt).
- O script rodou com `nice 19`, em 45 s, durante o perfilamento PFR_ da q22. Em 4 núcleos, sem efeito no rótulo. O
  efeito no tempo de parede do perfilamento está no H4_OPTIMIZATION_N401.

### 4.1 Rótulos congelados e mudanças sob perturbação

| corrida | rótulo congelado | ciclos | perturbações que mudam o rótulo (→ rótulo) |
|---|---|---|---|
| KR_T4C20_N51 | STABLE | 7 | nenhuma |
| KR_T3C02 | SS1 | 8 | nenhuma |
| KR_T4C03_N51 | SS2 | 10 | nenhuma |
| KR_T4C07_N51 / N101 / N201 / N51_DT2 | SS1 | 7 | S7a (janela começa em 300 s) → INDETERMINATE (4 ciclos < 5) |
| KR_T4C18_N51 | SS2 | 14 | nenhuma |
| KR_T3C12_N51 | INDETERMINATE | 2 | nenhuma |
| KR_T4C07_N51_DT4 (parou em 674 s) | pre:SS1 | 5 | S5b (6 ciclos), S7a, S7b → pre:INDETERMINATE |
| KR_T3C11 (parou em 97 s) | pre:INDETERMINATE | 0 | nenhuma |
| KR_T3C17_N51 (parou em 284 s) | pre:INDETERMINATE | 4 | S5a (4 ciclos) → **pre:OSC** |
| KR_T3C17_N101 / N51_DT2 (pararam) | pre:INDETERMINATE | 3 | nenhuma |

### 4.2 Contagem (pares corrida COMPLETED × perturbação)

| família | mantêm o rótulo |
|---|---|
| medição (S1a, S1b, S8a, S8b, S9, S10) | **36/36** |
| limiar | 108/108 |
| janela | 14/18 |
| limiar + janela | 122/126 = **96,8 %** (≥ 90 %) |

Todas as quatro mudanças são SS1 → INDETERMINATE em T4C07, por perda de ciclos na janela tardia. Nenhuma é troca
entre dois regimes físicos.

**`CLASSIFIER_SENSITIVITY = PASS`** pela regra pré-registrada.

### 4.3 Fragilidades relatadas (sem mudar o classificador)

- **T4C07, janela S7a.** Com 900 s e início em 300 s, sobram 4 ciclos de ~83 s, menos que os 5 exigidos. O rótulo
  SS1 depende do horizonte de 900 s fixado antes. O descritor decisivo, L_s/s_t ≈ 1,08–1,09, não muda com a
  perturbação: 13,52 m contra 13,53 m em N51.
- **T3C17 N51 antes da parada.** Com o critério de 4 ciclos (S5a), os 4 ciclos crescentes antes de 284 s já seriam
  OSC. O rótulo oficial continua pre:INDETERMINATE, e a corrida é FAIL por MODEL_DOMAIN_LIMIT
  (CRITICAL_FAILURES §3.9). Isto não conta como acerto de OSC.

### 4.4 Auditoria do sinal (§3) com K_R

Em todas as 14 corridas, o tempo com ṁ_g,base < 0 é **0,00 s**, e o tempo com ṁ_g,base < −ε ḡ_in também é 0,00 s. O
mínimo de ṁ_g,base é 0 nas corridas com bloqueio e positivo nas demais (T4C20, T3C17), sem refluxo de gás na base. Todo bloqueio contado é vazão nula, e não refluxo. O teste
bilateral S9 não muda nenhum rótulo, o que confirma isso.

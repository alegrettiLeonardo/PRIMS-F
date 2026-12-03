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

(preenchido depois de q12, com `r278_cls_sens.py` sobre o conjunto do §2.2)

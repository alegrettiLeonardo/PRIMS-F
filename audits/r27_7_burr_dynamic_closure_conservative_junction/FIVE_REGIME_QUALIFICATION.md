# R27.7 — Adendo: qualificação física dos cinco regimes (STABLE, OSC, SS1, SS2, SS3)

Objetivo do adendo: um drift-flux com inércia capaz de prever autonomamente os cinco regimes de Baliño, Burr &
Nemoto (2010), sem calibração por caso. Esta rodada **não** executa a campanha completa: executa um caso
representativo por regime, desde t = 0, e mede a distância até esse objetivo.

Regime local (constitutivo: estratificado ou deriva, por célula e no traço da junção) ≠ regime global (STABLE, OSC,
SS1, SS2 ou SS3 do sistema). O primeiro é decidido pelo critério de Burr a cada passo. O segundo é *resultado* da
simulação e é atribuído só pelo classificador congelado ([FIVE_REGIME_CLASSIFIER](FIVE_REGIME_CLASSIFIER.md)).

## 1. Baseline dos cinco regimes (FIVE_REGIME_BASELINE)

54 casos BBN (Tabelas 3–5): 7 STABLE, 20 OSC, 9 SS1, 5 SS2, 13 SS3
([R276_BASELINE_MANIFEST](R276_BASELINE_MANIFEST.md) §P0.3). Configuração histórica R26 (fechamento fixo, N51, BE),
reclassificada com os critérios congelados: completos 17/54, regime correto 9/17 (STABLE 5/5, SS1 3/3, SS2 1/1,
**OSC 0/8**, SS3 nenhum completo). Matriz por caso:
`evidence/r277/classifier/hist/FIVE_REGIME_VALIDATION_MATRIX.csv`.

## 2. Estado estacionário e estabilidade global (STABLE_STEADY_STATE_QUALIFICATION, GLOBAL_STABILITY_ANALYSIS)

- O estado inicial de cada deck é o estacionário do modelo (perfil por marcha). O mapa linear da R26
  (`PRIMS_LINEARIZATION_OUT` + `linear_spectrum.py`, autovalores do Jacobiano do sistema semidiscreto em torno do
  estacionário) concorda com o experimento em estável/instável em **40/41 casos (N51) e 41/41 (N101)**
  (`docs/PRIMSF_R26_CATENARY_CONSTITUTIVE_NUMERICAL_STABILITY_QUALIFICATION.md` §6.3). Esse é o resultado de
  estabilidade global disponível. Ele separa STABLE de "instável", mas não distingue os quatro regimes instáveis.
- A linearização não foi refeita com a variante R27.7. No estacionário estratificado-estável, a variante não muda
  nenhum fechamento (o critério de Burr é satisfeito e o traço da junção não é selado), portanto a linearização é a
  mesma. Isso é inferência: falta uma verificação numérica direta.

## 3. Execuções desta rodada (fila `q5`, binário final)

Conjunto de opções qualificado R27.4 (`Z`: GAS_RESERVOIR, Bendiksen B1984, SHI_PROFILE, BRACKET, ACOUSTIC,
FACTORED, ACTIVE_SET, BOUND, MIRROR_H7R), desde t = 0, decks R26 (vazões e P_s da tabela BBN). Variante
`V = DYNAMIC_BURR(TAITEL_DUKLER, Bendiksen) + SUBCELL + BURR_TD`. Controles `C5_` com `Z` apenas. Nenhum parâmetro é
ajustado por caso.

¹ T3C17 avança cerca de 1 s de parede por passo em Δt_max (na R26, 1170 s de parede para 25,8 s simulados); o horizonte foi
reduzido para 300 s (cerca de 14 períodos experimentais) **antes** de qualquer resultado da execução. O critério do
classificador não mudou (janela [150, 300] s). A execução de 900 s abortada aos 38 s foi preservada como
`ABORTED_V5_T3C17_OSC_900`.

| Caso | Experimento | t_f (s) | V5 (variante) | C5 (controle) |
|---|---|---:|---|---|
| T4C20 (BF) | STABLE | 600 | **STABLE** (p-p 0,001 bar; 0 passos de traço em deriva; nenhuma mudança de regime) | **STABLE**; `monitor.csv` e `conservation.csv` **idênticos bit a bit** a V5_T4C20: a variante inativa não perturba a trajetória |
| T3C17 | OSC (ΔP 0,60 bar, T 21,8 s) | 300¹ | INDETERMINATE: 4 ciclos (< 5) na janela [150, 300] s. Indicadores de OSC: base nunca bloqueada, oscilação sustentada e crescente (p-p 0,084 → 0,126 bar), T_FFT 25 s (exp. 21,8 s; +15 %), blowdown 8 %/ciclo. **Variante inativa**: 0 mudanças de regime, traço sempre estratificado. Extensão a 600 s por reinício exato (`V5X_T3C17_OSC_600`): **SS2** ✗: ciclo-limite convergido, T 25,000 s (σ 6e-14 s), A 0,252 bar, base bloqueada 9,75 s por ciclo, L_s 5,98 m < s_t; o padrão OSC → SS2 é o mesmo da baseline legada | INDETERMINATE em 300 s; **idêntico bit a bit** a V5_T3C17 (a variante nunca atua em T3C17), logo a extensão SS2 vale também para o controle |
| T4C07 | SS2 (ΔP 0,83 bar, T 76,1 s) | 900 | **SS1** no limite: bloqueio em todos os ciclos, L_s 13,02 m contra s_t 12,55 m; T 75,58 s (−0,7 %), A 0,48 bar (−42 %); o traço alterna estratificado ↔ deriva | **SS1** no limite (L_s 13,53 m; T 82,5 s, +8 %; A 0,49 bar) |
| T3C11 | SS3 (ΔP 0,86 bar, T 76 s) | 600 | **completa desde t = 0** (inédito); INDETERMINATE (oscilação decaindo: p-p 0,0205 → 0,0074 bar; T_FFT 75 s); um ciclo com bloqueio (49,8–85,7 s) e depois penetração contínua, com traço em deriva desde 100,7 s | **FAIL** 9624 em 102,16 s, na primeira reabertura da base (onde a variante passa o traço a deriva, em 100,7 s) |
| T3C02 | SS1 (ΔP 0,51 bar, T 85,6 s) | 900 | **STABLE** ✗: um único bloqueio (44,1–64,3 s); traço em deriva desde 64,91 s, sem retorno; estacionário com penetração contínua | referência R27.6: SS1, 79,48 s (preservada bit a bit no legado) |

## 4. Requisitos do adendo para a variante (P2)

| Requisito | Evidência | Estado |
|---|---|---|
| Não criar oscilação artificial em STABLE | V5_T4C20 | **PASS**: STABLE, sem nenhuma mudança de regime |
| Não amortecer OSC nem transformá-lo em SS1 | V5_T3C17 + extensão V5X | **FAIL físico, sem culpa da variante**: a variante não atua (0 mudanças de regime) e não amortece, mas a oscilação cresce até selar a base (SS2 em ciclo-limite, T 25,0 s contra 21,8 s). O legado e o modelo de BBN também preveem bloqueio nesses casos |
| Permitir selos SS1 | V5_T3C02 | **FAIL**: T3C02 → STABLE (traço em deriva permanente após o primeiro *blowout*) |
| Penetração intermitente (SS2) | V5_T4C07 | **FAIL**: T4C07 → SS1 no limite (L_s/s_t = 1,04) |
| Penetração contínua (SS3) | V5_T3C11; janela JC_T3C11_330: penetração contínua sem bloqueio, oscilação decaindo | **FAIL** |

## 4a. Matrizes

[FIVE_REGIME_VALIDATION_MATRIX.csv](FIVE_REGIME_VALIDATION_MATRIX.csv) (54 casos × 3 configurações) e
[FIVE_REGIME_CONFUSION_MATRIX.csv](FIVE_REGIME_CONFUSION_MATRIX.csv). Os casos sem execução aparecem como `NOT_RUN`,
sem regime.

| Configuração | Completos | Regime correto | STABLE | OSC | SS1 | SS2 | SS3 |
|---|---:|---:|---|---|---|---|---|
| R26 legado (M26) | 17/54 | 9/17 | 5/5 | 0/8 | 3/3 | 1/1 | 0/0 (9 FAIL) |
| R27.7 controle (Z) | 3/54 | 1/3 | 1/1 | 0/1 (INDET.) | — | 0/1 (→SS1) | FAIL 9624 |
| R27.7 variante | 5/54 | 1/5 | 1/1 | 0/1 (→SS2) | 0/1 (→STABLE) | 0/1 (→SS1) | 0/1 (INDET., decaindo) |

## 5. Fronteiras de regime (REGIME_BOUNDARY_ANALYSIS)

Não executado nesta rodada (exige varrer vazões, o que é parte da campanha proibida). O que se sabe: a fronteira
estável/instável é reproduzida pela linearização (§2). As fronteiras entre regimes instáveis dependem do
fechamento do traço da junção, que esta rodada mostrou ser decisivo: a mesma janela de T3C11 é SS1 com o traço
estratificado e deixa de bloquear com o traço em deriva.

## 6. Prontidão (FIVE_REGIME_READINESS)

**NOT_READY.** O mecanismo comum a T3C02, T3C11 e T4C07 é o mesmo: o critério de Burr avaliado no **estado do traço** passa o
traço a deriva na reabertura da base (64,91 s em T3C02; 100,7 s em T3C11), e o traço não volta ao estratificado. O
candidato estratificado do traço carrega a aceleração do gás que entra no riser e permanece instável no sentido de
Kelvin–Helmholtz. Com o traço em deriva, o gás penetra continuamente o líquido na base, e o *blowout* seguinte não se
forma: o sistema vai a um estado estacionário (T3C02) ou a uma oscilação amortecida (T3C11). Onde o traço alterna
(T4C07), os ciclos persistem. Em STABLE e em T3C17 a variante não atua.

Leitura física: a regra "traço sempre estratificado" (legado) superestima o bloqueio (SS1 onde o experimento é
SS3 ou OSC). A regra "Burr no estado do traço" (variante) suprime o bloqueio onde ele existe (SS1). O regime do traço
precisa refletir o padrão de escoamento do oleoduto **a montante** (célula adjacente ou nível de líquido na
tubulação inclinada a −2°, onde o gás não penetra a dobra cheia de líquido), não o estado de aceleração na
junção. Essa é a recomendação para a próxima rodada, a testar nos mesmos cinco casos com o classificador congelado.
A campanha global permanece não iniciada, e Catenary V1 permanece NO_GO.

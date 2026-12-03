# R27.8 — MUSCL, BE/BDF2 e restart da variante final K_E

Configuração final da rodada: K_E = J3 (`junction_trace_regime='ADJACENT_CELL'`, `burr_probe_basis='FLOW_RATES'`) +
`junction_t1_acoustic_curve='INTEGRAL'` + `junction_t1_curve_events='FROZEN'` (M = 2). Binário `prims_f_r278_e`
(sha256 `364ee6b2…`, fontes do commit `9437da1`). Todos os resultados abaixo são dessa configuração, salvo indicação
explícita.

## 1. Restart (P6.3)

### 1.1 Estado persistente da variante

A localização de eventos FROZEN não cria estado persistente. As peças congeladas (`strat_piece_freeze`,
`ffan_piece_force`), a componente de partida `kon`/`son` e a banda τ são locais a `t1s_curve_int_frozen` e são
recalculadas em cada avaliação da curva. Os contadores `curve_int_*` são apenas diagnósticos (`run_status.txt`) e
não entram em nenhuma decisão. O formato do restart não muda. A opção `junction_t1_curve_events` entra no registro de
fechamento do arquivo: um restart de outra configuração exige `restart_closure_change='REPLAY'`, e isso só descarta a
partida a quente.

### 1.2 Teste bit a bit (método `baselines/check_restart.sh`)

| teste | janela | eventos FROZEN na janela | saídas após o passo de restart + checkpoint final | restart.dat |
|---|---|---|---|---|
| RS_KE_C → RS_KE_R (`r278/logs/do_rst.sh`) | contínua 572,15 → 620 s (restart de K8_T3C11, REPLAY); reinício no passo 10839 (t = 605,424 s) → 620 s | **nenhum** depois de 600 s (contadores param em 96113/59226) | **idênticos** (9 arquivos + checkpoint.dat) | 5 bytes diferem (§1.3) |
| KE_T3C11 → KE_T3C11_RST (`rst8.sh`, q18) | contínua 0 → 600 s com restart a cada 5 s; reinício no primeiro arquivo com t ≥ 580 s | sim (572–600 s é a janela dos eventos) | na q18 | na q18 |

O primeiro teste **não exerce** a variante: entre 605 e 620 s a curva INTEGRAL não é avaliada. Ele qualifica apenas o
restart da configuração com FROZEN ativo fora dos eventos. O segundo teste foi incluído para cobrir a janela dos
eventos. Para isso a q17 foi recriada antes de iniciar, com `restart_write='ALL' checkpoint_interval_s=5.0` em
KE_T3C11 (somente E/S).

Na primeira tentativa (`RS_KE_*_try1`) o reinício caiu em t = 600 s, o último passo, porque o restart de K8 herda
`next_checkpoint_s = 600 s` do arquivo. O teste foi refeito e a tentativa ficou preservada.

### 1.3 Diferença do restart.dat: agendamento de checkpoint (pré-existente, R20)

Os 5 bytes diferentes são um double do controlador e o hash final do arquivo. O double é `next_checkpoint_s`:
620,5111 s na corrida contínua e 620,5736 s na reiniciada, um passo de diferença. Causa, em
`module_simulate_pipe_riser.f90` linhas 5879–5881: `write_checkpoint()` grava o restart **antes** de
`next_checkpoint_s` avançar. A corrida reiniciada lê um `next_checkpoint_s` já vencido, grava um checkpoint no seu
primeiro passo e desloca o agendamento seguinte em um passo. Isso afeta apenas **quando** os checkpoints são gravados.
O estado da solução, as saídas e o checkpoint.dat final são idênticos bit a bit. O comportamento existe desde a R20,
e `check_restart.sh` não compara restart.dat.

Decisão: **não corrigido nesta rodada**. A correção mudaria os bytes do restart.dat de toda corrida com
`restart_write` ativo e quebraria a regressão bit a bit histórica (`qreg276.sh` compara restart.dat). Ela pode ser
feita como opt-in. Fica registrado como defeito de E/S conhecido, sem efeito físico.

### 1.4 Cobertura exigida pela P6.3

| situação | evidência | estado |
|---|---|---|
| BE, conjunto ativo/eventos FROZEN | KE_T3C11_RST (q18) | pendente |
| BE, fora dos eventos | RS_KE_R | **PASS** |
| antes da transição / formação do selo / após blowout / reestratificação | o ciclo SS3 de T3C11 entre 580 e 600 s contém selo e blowout. A reestratificação pela regra J3 nunca agiu ([RESTRATIFICATION_QUALIFICATION](RESTRATIFICATION_QUALIFICATION.md)), então não há o que testar | parcial |
| BDF2 | não executado com K_E nesta rodada | NOT_RUN |
| frente SUBCELL | o deck de T3C11 usa `junction_front='SUBCELL'`, coberto pelos testes acima | coberto por RS_KE_R |
| rollback após passo rejeitado | não há estado persistente de FROZEN a desfazer (§1.1). A cobertura de passos rejeitados dentro da janela dos eventos será lida de KE_T3C11 (q18) | parcial |

## 2. BE/BDF2 (P6.2)

(completado com as janelas KEW_* da q17)

## 3. Positividade MUSCL (P6.1)

(completado ao final)

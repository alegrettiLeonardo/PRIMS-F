# R27.8 — MUSCL, BE/BDF2 e restart (K_E na §1; configuração final K_R na §2)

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
| BE, conjunto ativo/eventos FROZEN | KE_T3C11_RST (q18) não rodou: KE_T3C11 parou em 47,1 s (6000, K_E, antes da correção NATURAL). Com K_R: KR_T3C02_RST (§1.5) | **PASS** (K_R) |
| BE, fora dos eventos | RS_KE_R | **PASS** |
| antes da transição / formação do selo / após blowout / reestratificação | o ciclo SS3 de T3C11 entre 580 e 600 s contém selo e blowout. A reestratificação pela regra J3 nunca agiu ([RESTRATIFICATION_QUALIFICATION](RESTRATIFICATION_QUALIFICATION.md)), então não há o que testar | parcial |
| BDF2 | com K_R, a janela T3C05_H2M para no mesmo ponto que BE (§2) | FAIL (janela), sem defeito próprio do BDF2 |
| frente SUBCELL | o deck de T3C11 usa `junction_front='SUBCELL'`, coberto pelos testes acima | coberto por RS_KE_R |
| rollback após passo rejeitado | não há estado persistente de FROZEN a desfazer (§1.1). KR_T3C02_RST passa por passos rejeitados dentro da janela dos eventos, e as saídas são idênticas (§1.5) | **PASS** (K_R) |

### 1.5 Restart da configuração final K_R (q22)

`rst8.sh KR_T3C02 580` (binário `prims_f_r278_k`). A corrida contínua KR_T3C02 (0 → 900 s, `restart_write='ALL'`) foi
reiniciada do primeiro `restart_step` com t ≥ 580 s: passo 9388, t = 582,184 s.

| grandeza na janela 582,18 → 900 s (corrida reiniciada) | valor |
|---|---|
| passos aceitos na janela | 5 127 (o total, 14 514, e as rejeições acumuladas, 73, terminam iguais aos da contínua) |
| curvas INTEGRAL / eventos FROZEN localizados | 1 224 577 / 705 986 |
| contrações do passo (com evento / partes) | 87 / 4 |
| REFINE (elevações / passos / resoluções / M máx.) | 4 / 4 / 4 / 2 |
| NATURAL (tentativas / aceitas / recusadas) | 69 642 / 0 / 69 642 |

Resultado: **PASS**.

- Saídas depois do passo de restart (front, riser_front, gas_flux_limiter, conservation, boundary_conditions,
  momentum_ledger, monitor, fields, junction_transmission) e o checkpoint.dat final idênticos bit a bit.
- O restart.dat difere em 5 bytes: o `next_checkpoint_s` de §1.3.

O teste cobre o que §1.4 deixava pendente com K_E:

- conjunto ativo/eventos FROZEN;
- contração;
- REFINE;
- NATURAL;
- ciclos SS1 completos com formação do selo, blowout e recuperação (T3C02 é SS1, com ~4 ciclos na janela).

A reestratificação continua sem cobertura: nenhuma célula sai do estratificado em K_R (TAITEL_DUKLER §6).

`RESTART_QUALIFICATION = PASS` para BE com K_R. Para BDF2 e MUSCL, não executado.

## 2. BE/BDF2 (P6.2), janelas críticas com a configuração final K_R

As janelas KEW_* da q17 (K_E) não foram executadas: a q17 foi interrompida pela correção causal (K_E → K_F → K_R).
As mesmas três janelas da R27.7 foram refeitas com K_R na q22 (`KRW_*`, binário `prims_f_r278_k`, `e9a54648…`).
O restart e o horizonte são os das corridas `JC_*_B2` da R27.7, e só a configuração da junção muda (J3 ADJACENT_CELL +
FLOW_RATES + FROZEN + NATURAL + REFINE no lugar de BURR_TD). A curva INTEGRAL e o esquema de tempo vêm de cada janela.

| janela | esquema | partida | R27.7 (`JC_*_B2`, BURR_TD) | K_R (`KRW_*`) | parede K_R |
|---|---|---|---|---|---|
| T3C05_IM | BE | restart 34,83 s (REPLAY) | COMPLETED 64,70 s | **9623** PREPARE_DISSIPATION em 38,20 s | 485 s |
| T3C05_H2M | BDF2 (`bdf2_remap_history='RESTART'`) | restart 34,83 s (REPLAY) | COMPLETED 64,70 s | **6000** NEWTON_GLOBALIZATION_FAILURE em 38,00 s | 9 195 s |
| T3C11_330 | BE | restart 102,165 s (parada da R27.4) | COMPLETED 330 s | **9623** no primeiro passo (102,165 s) | 17 s |

Conservação: |ΔM| ≤ 5,5e-12 kg (líquido) e ≤ 1,4e-12 kg (gás) nas três.

Leitura:

- **T3C05, BE e BDF2 param no mesmo intervalo** (38,0–38,2 s, ~3,3 s depois do restart). A parada não depende do
  esquema de tempo. Em BE, o diagnóstico `prims_f_r278_sdiag` (CRITICAL_FAILURES §4.1) mostra 14 951 entradas
  no bloco de contração do passo inteiro, com código 13 (fora do domínio do fechamento) e nenhum cruzamento antes da
  fração avaliável. O REFINE sobe até M = 32 e não resolve. Em BDF2, o passo cai para BE 8 vezes
  (`bdf2_dissipation_fallbacks = bdf2_failure_restarts = 8`), e o Newton falha (6000) na mesma vizinhança, depois de
  1,54 milhão de contrações de passo da curva. Por isso a parede é 19 vezes a de BE. A correção CONTRACT (§3.10) não
  se aplica: há 0 contrações de localização, porque o código 13 aparece no passo inteiro, e não na localização do
  evento. A família é, provavelmente, a do limite de domínio do fechamento estratificado na junção (§3.6/§3.9, sem a extrapolação da raiz H4 para este estado), não um defeito do
  esquema de tempo.
- **T3C11_330** parte do estado em que a R27.4 parou (102,165 s, comutação C0 de Reynolds). Com K_R, a corrida de
  T3C11 desde t = 0 já sai do domínio em 97,10 s (MODEL_DOMAIN_LIMIT), e este estado está fora do domínio K_R logo no
  primeiro passo. A janela não acrescenta informação além do MODEL_DOMAIN_LIMIT.
- As três janelas completavam com BURR_TD porque o estado absorvente de deriva daquela variante evitava o fechamento
  estratificado na junção ([BURR_TD_FEEDBACK_ROOT_CAUSE](BURR_TD_FEEDBACK_ROOT_CAUSE.md)). Com J3, a junção volta ao
  estratificado e encontra o limite. **Isto não é regressão numérica**: é a troca de uma continuação artificial por uma
  parada no limite do modelo. Ainda assim, em termos operacionais, as janelas críticas da R27.7 **não completam** com K_R.

Veredito P6.2: `BDF2_QUALIFICATION = FAIL` nas janelas críticas, porque não completa. BDF2 e BE param no mesmo ponto,
então não há evidência de defeito próprio do BDF2. Nos casos de ciclo completo, BDF2 não foi executado com K_R.
`BE_CRITICAL_WINDOWS = 0/3 completas` (MODEL_DOMAIN_LIMIT).

## 3. Positividade MUSCL (P6.1)

**NOT_RUN.** Nenhum dos 229 decks da R27.8 usa `use_muscl=.true.`. Todas as corridas K_E/K_R são de primeira ordem
no espaço (`use_muscl=.false.`, herdado do deck de referência).
A positividade foi verificada só no esquema de primeira ordem (fluxo de gás LIMITED, líquido BOUND:
QUALIFIED_DOMAIN, linha "positividade"). Qualificar MUSCL com K_R exigiria primeiro repetir os representativos, e a
frente F proíbe combinar configurações. Isso fica para depois da decisão de modelagem do limite de domínio
(CAMPAIGN_READINESS §4).

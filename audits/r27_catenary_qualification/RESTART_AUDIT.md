# Auditoria do restart (P−1.5 / P0.2)

## Contrato (fixado antes das execuções)

`validation/diagnostics/ss1_mesh_20261123/baselines/check_restart_determinism.sh OUT BE|BDF2`: baseline congelado
`R20_SS1_BASELINE` sobre `BEN_N51_dt0.125` + `U_BEN_N51_dp250`, 30 s, restart a cada 2 s. Todos os critérios são
**bit a bit** (colunas medidas de CPU/parede excluídas; `run_status.txt` sem as linhas de tempo):

| ID | Comparação |
|---|---|
| D1 | duas execuções independentes com entradas idênticas: todas as saídas e **todos** os arquivos de restart, inclusive `restart_step0.dat` |
| D2 | reinício a partir de `restart_step0.dat` × corrida contínua (saídas após o passo 0 e checkpoint final) |
| D3 | reinício intermediário (t ≥ 10 s) × contínua |
| D4 | três reinícios consecutivos (t ≥ 6 s → 14 s → 22 s → 30 s), saídas costuradas × contínua |
| D5 | builds que diferem **só** no preenchimento das variáveis locais não inicializadas (`-finit-real=snan -finit-integer=-999 -finit-logical=true` × `zero/0/false`): `restart_step0.dat` e todas as saídas idênticos ⇒ nenhuma variável não inicializada chega a um arquivo |
| D6 | build de depuração (`-O0 -g3 -fcheck=all -ffpe-trap=invalid,zero,overflow -finit-real=snan`) × release: deve completar sem verificação de execução nem armadilha; diferenças de arredondamento são **relatadas**, sem tolerância (o nível de otimização pode reordenar operações) |

## Defeitos encontrados (todos PROVEN, todos corrigidos)

1. **Variáveis não inicializadas no restart do passo 0.** `write_checkpoint()` era chamado (linha 3768 da R26) antes da
   inicialização da memória do esquema temporal (linhas 3781–3782). Mapeamento por um binário diagnóstico que grava a
   posição de cada variável na escrita (acesso stream ⇒ mesmo layout): os 29 bytes que diferiam entre corridas
   idênticas pertencem a `inc_out`, `inc_base` (reais) e `have_hist`, `have_cfg`, `retry_be` (lógicos); em BDF2 também
   `bdf_reason` (texto). Um reinício do passo 0 restaurava esses valores.
2. **Restart do passo 0 ilegível pela própria corrida.** Gravado antes de alocar as palavras baixas de U₁
   (`u1_storage='DELTA'`), o histórico BDF2, a frente inicial e os equipamentos; a corrida DELTA recusava o próprio
   arquivo ("DELTA storage differs from this run"). É por isso que D2 falhava com o binário R26 em todas as saídas.
3. **Registro com memória não definida em `junction_transmission.csv`.** Quando a reavaliação diagnóstica da face da
   junção falha (ex.: 1623), `baseplus` ficava indefinido e sua componente F₃ era escrita (ex.: 1,947·10⁻³⁰⁷,
   diferente entre corridas BDF2 idênticas), quebrando D1, D3 e D4 em BDF2.

Correções (commit P0, `scr/module_simulate_pipe_riser.f90`): inicialização antes do checkpoint do passo 0 (mesmos valores
que a corrida dá depois; `bdf_reason='START'`, que é o que o primeiro passo recebe de qualquer forma); checkpoint do passo
0 gravado depois de existir todo o estado do esquema temporal; registro de falha = NaN. Saídas finais de uma corrida:
**byte-idênticas** (o `checkpoint.dat` e o `restart.dat` do passo 0 são sobrescritos depois; `restart_step0.dat` só
existe com `restart_write='ALL'`).

## Resultados

| Teste | R26 (`prims_f_r26_final`), BE | R26, BDF2 | R27 (`prims_f_r27p0b`), BE | R27, BDF2 |
|---|---|---|---|---|
| D1 independentes | **FAIL** (`restart_step0.dat`) | **FAIL** (`restart_step0.dat`, `junction_transmission.csv`) | ver nota | ver nota |
| D2 do passo 0 | **FAIL** (recusado: DELTA) | **FAIL** | ver nota | ver nota |
| D3 intermediário | PASS | **FAIL** (`junction_transmission.csv`) | ver nota | ver nota |
| D4 três reinícios | PASS | **FAIL** (`junction_transmission.csv`) | ver nota | ver nota |
| D5 padrões de preenchimento | **FAIL** (`restart_step0.dat`, 29 bytes) | **FAIL** (+ `junction_transmission.csv`) | ver nota | ver nota |
| D6 depuração × release | — | — | ver nota | ver nota |

Nota — passagem intermediária (binário `prims_f_r27p0`, sem a inicialização de `bdf_reason`): BE **D1–D5 PASS**, D6
completou sem nenhuma verificação/armadilha, diferenças de arredondamento ≤ ~10⁻¹⁰ relativas nas grandezas físicas
(as colunas de balanço, que são ~0, diferem relativamente em O(1)); BDF2 D1 FAIL só em `restart_step0.dat`
(`bdf_reason`), D2 PASS. A passagem final com `prims_f_r27p0b` (inclui `bdf_reason`) está registrada em `STATUS.md`.

## Contrato de determinismo declarado

- **Execuções independentes**: bit a bit, todas as saídas e todos os restarts (D1).
- **Restart em qualquer passo aceito, inclusive o passo 0, e cadeias de restarts**: continuação bit a bit (D2–D4),
  porque o arquivo contém o estado completo do passo aceito (U, palavras DELTA, histórico BDF2, frentes, equipamentos,
  aquecimentos do Newton) e as quantidades derivadas são reconstruídas.
- **Debug × release**: não bit a bit (otimização reordena operações de ponto flutuante); concordância ~10⁻¹⁰ relativa em
  30 s; nenhuma verificação de limites, inicialização ou exceção de ponto flutuante disparada no build de depuração.
- **Fora do contrato**: o último passo de um segmento é encurtado para cair em `time_dim`; um reinício a partir desse
  arquivo não reproduz uma corrida contínua (o passo encurtado não existe nela) — por isso D4 reinicia de checkpoints.

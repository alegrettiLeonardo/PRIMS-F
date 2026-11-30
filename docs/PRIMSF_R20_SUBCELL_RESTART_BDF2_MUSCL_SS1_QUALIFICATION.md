# PRIMS-F — Rodada 20: robustez SUBCELL, restart, frentes do riser, balanços e convergência SS1

Data: 25/11/2026. Worktree `PRIMS-F-ss1-mesh-20261123`, branch
`implementation/ss1-mesh-muscl-countercurrent-20261123`. Commits locais; nada foi enviado (`push`),
mesclado ou alterado em `main` (`f3717dd`) e no PR #5.

Premissa de Burr preservada: domínio conservativo único oleoduto–riser, massas das fases, momento da
mistura com inércia, drift-flux, volumes finitos, SUBCELL/ALE só nas frentes rastreadas. Nenhuma
EOS, geometria, condição de contorno, tolerância (`tol_res = 1e-10`) ou padrão foi alterado; toda
opção nova é opt-in. Nenhum parâmetro foi ajustado a dados experimentais. Nenhum recorte, piso ou
remoção de massa.

## 0. Resultado em uma página

1. **Restart nativo com as duas frentes (P0.2): PASS.** Doze reinícios em pontos críticos (antes e
   depois do selo, frente avançando e recuando no oleoduto, cruzamentos, penetração, frente do riser
   perto do topo, blowdown, 2º selo, 0,4 s antes da falha 6200) reproduzem a corrida contínua **bit a
   bit** em 10 saídas e no checkpoint final, inclusive o status 6200 no passo 606. Arquivos
   truncados, corrompidos, de outra malha ou de outro conjunto de opções são recusados com mensagem.
2. **Frente de gás retida na última célula (P0.3): causa demonstrada e corrigida (opt-in).** O
   contorno de saída usava a média da célula da frente (quase toda mistura) e drenava a parte líquida
   devagar; com `riser_head_outlet='TRACE'` ele vê o traço líquido, como toda face interna de uma
   célula rastreada. Permanência na última célula: 10–14 s → 0,16–0,22 s (≈ largura da célula /
   velocidade da frente). **Período, amplitude, α máx. e Fr máx. não mudam** (≤ 0,02 s; ≤ 0,001 bar):
   a retenção não explica o blowdown brando.
3. **Falha 6200 (P0.4): causa demonstrada e resolvida (opt-in).** Uma frente fraca (α_B = 0,0028)
   entra em células que já têm gás deixado pelo transiente inicial: após o cruzamento conservativo a
   fração líquida da célula é ≤ 0, isto é, **não há estado líquido à frente e o salto (α_B | líquido)
   não existe ali**. `riser_head_dissolve='NO_LIQUID'` deixa de rastrear a frente nesse caso sem
   alterar U (critério matemático, sem limiar de α). A corrida N51/Δt 0,0625 completa 500 s.
4. **Palpite da junção (P0.5): substituído por raiz de ponto fixo (opt-in).** `riser_head_start=
   'FIXED_POINT'` resolve α_R*(a) = a por varredura logarítmica + bisseção, registrando todas as
   raízes; na falha da R18 (N401, 245,52 s) a raiz única é 0,3154 e a corrida segue.
5. **Balanço global independente (P0.6): PASS.** Por passo: inventários antes/convergido/depois da
   contabilidade das frentes, fluxos de contorno integrados, gravidade e atrito célula a célula, salto
   na junção. Resíduo por passo ≤ 1,6·10⁻¹³ kg (líquido), ≤ 4·10⁻¹⁵ kg (gás), ≤ 1,2·10⁻¹⁰ kg m/s
   (momento, 3·10⁻¹² relativo); remapeamentos, mudanças de topologia e saídas da frente alteram os
   inventários em ≤ 2,4·10⁻¹⁴ kg e ≤ 2,6·10⁻¹⁴ kg m/s.
6. **Jacobianos (P0.7): 2286 de 2289 colunas consistentes** com diferenças centrais extrapoladas por
   Richardson em 5 estados de fixtures. As colunas de gás evanescente (U2 ≈ 10⁻²¹ kg/m³) **não são
   verificáveis em dupla precisão** (a própria referência tem erro da ordem da entrada).
7. **Fluxo gasoso (P1.1) e resíduo gasoso (P1.2): EXPLORATORY.** `LIMITED_UP` dá G_g = U2·u_g nas
   faces limitadas, com a mesma demonstração de positividade, e reproduz o ciclo. `gas_residual_scale=
   'FLUX'` resolve o balanço gasoso local a ≤ 2,5·10⁻¹⁰ relativo, mas o Newton falha em 61,23 s: o
   limite é o piso de arredondamento (~3·10⁻²⁰) do fluxo gasoso de Roe, agora quantificado.
8. **Convergência espaço–tempo (P2.5): incerteza delimitada, não convergência.** Ordem temporal ≈ 1
   (N51 com `TRACE`: 1,00; N101: 0,93). Ajuste conjunto com Δt efetivo: T∞ ∈ **[72,9; 74,1] s**; a
   ordem espacial não é identificável com estes níveis. Experimento: 85,6 s; modelo publicado: 80,4 s.
9. **Nemoto (P1.4): `JF` é lido sem definição** (aviso do gfortran; resultado depende do modelo de
   memória). A referência determinística que reproduz as figuras é `JF = 0`; a corrigida não, para
   qualquer pressão (1–5 bar) e tensão superficial (0,060–0,080 N/m) testadas.
10. **Não implementados:** BDF2 + SUBCELL, restart BDF2, MUSCL, mapas de estabilidade, casos
    independentes. Recessão da frente do riser **BLOQUEADA** pelo contrato do contorno de saída.

### Matriz de estado

| Gate | Estado | Evidência principal |
|---|---|---|
| P0.1 Baseline R19 congelado | **PASS** | `baselines/R19_SS1_BASELINE.json` (opções, binários, compilador, decks, ICs, tolerâncias, eventos, hashes); falhas 6200 e 9623 reproduzidas bit a bit com o binário R20 |
| P0.2 Checkpoint completo SUBCELL | **PASS** (Euler) | 12 reinícios bit a bit; 5 recusas; `baselines/check_restart.sh` PASS |
| P0.2 BDF2 no restart | **NOT_IMPLEMENTED** (recusado por contrato) | — |
| P0.3 Saída da frente no riser | **PASS** (opt-in `TRACE`) | retenção 10–14 s → 0,16–0,22 s; conservação ≤ 10⁻¹³; efeito no ciclo quantificado |
| P0.4 Falha 6200 | **PASS** (opt-in `NO_LIQUID`) | causa demonstrada; fixture e corrida de 500 s completas |
| P0.5 Busca de raízes da junção | **PASS parcial** | raiz de ponto fixo única nos estados testados; raízes tangentes não detectáveis pela varredura (**NOT_VERIFIED**) |
| P0.5 `junction_h4_start='EXPAND'` | mantida desligada | 0 acionamentos (R19); não removida |
| P0.6 Balanço global independente | **PASS** | `global_balance.csv`; três componentes, incluindo operações pós-Newton |
| P0.7 Jacobianos | **PASS** nas colunas resolúveis; evanescentes **NOT_VERIFIED**; complex-step **não aplicável** | 5 auditorias, 2289 colunas |
| P0.7 Redundância de `PRESSURE` além de N51/N101 | **NOT_VERIFIED** | — |
| P1.1 Fluxo assintótico | **EXPLORATORY** | `LIMITED_UP`: assintótico nas faces limitadas; Roe ainda não O(U2) entre 2·10⁻²³ e ~10⁻²⁰ kg/m³ |
| P1.2 Escala do resíduo gasoso | **EXPLORATORY**; limite quantificado | `FLUX` resolve o balanço, mas o Newton falha no piso de Roe |
| P1.3 Recessão da frente do riser | **BLOCKED** | nenhuma recessão natural; provocada via pressão do separador → `BC_DATA_REQUIRED` (refluxo na saída) |
| P1.4 Auditoria `JF` | **PASS** (ambiguidade delimitada) | 9 modelos de memória; aviso do compilador; sensibilidade a p e σ; origem EPRI-PCLV **NOT_VERIFIED** |
| P1.5 Contracorrente inclinada | **BLOCKED** (sem trabalho novo; fontes novas não consultadas) | R19 |
| P2.1–P2.4 BDF2/SUBCELL, restart BDF2, ordem temporal BDF2, MUSCL | **NOT_IMPLEMENTED** | — |
| P2.5 Convergência conjunta | **EXPLORATORY** (envelope delimitado) | `joint_convergence.json` |
| P3.1 Ciclos com as correções | **EXPLORATORY** | 4 ciclos estabelecidos em 500 s (critério ≥ 5 não atingido por duração) |
| P3.2 Blowdown brando | **EXPLORATORY** | saída da frente, Δt e malha excluídos como causa dominante |
| P3.3–P3.5 | **NOT_IMPLEMENTED** | — |
| Regressões | **PASS** | linha de base de 130 s idêntica com os 7 binários; restart PASS |

## 1. Proveniência

| Binário | sha256 (16) | Fonte | Uso |
|---|---|---|---|
| `prims_f_r20a` | `139771afc34ee77a` | `fc62d70` | restart; reinícios RST*, fixtures F6200/F9623 |
| `prims_f_r20b` | `5f70402792d3af77` | — | **defeito** (E/S recursiva no checksum do restart): não usado; corrida `GB_N51` interrompida (`STOP_NOTE.txt`) |
| `prims_f_r20c` | `f6334b7c44f867a4` | `ba87e19` | TRACE, balanço global; `GBC_N51`, `TRC_*` |
| `prims_f_r20d` | `83b5887497be65f3` | — | fixtures D* (restart com o formato antigo: ver §2.2) |
| `prims_f_r20e` | `922d743682e46d2c` | `da2ea78` | dissolução, ponto fixo, corridas longas `TRE_*`, `E_*` |
| `prims_f_r20f` | `2e117636dee4a778` | — | formato inválido na auditoria (corrigido em r20g) |
| `prims_f_r20g` | `658e9a2b3507adb1` | `10b4a48` | auditorias de Jacobiano, `LIMITED_UP`, `FLUX`, recessão, regressões finais |

Commits da rodada: `9e90fc6` (P0.1), `fc62d70` (P0.2), `ba87e19` (P0.3/P0.6), `da2ea78`
(P0.4/P0.5), `4ed2005` e `405e982` (regressão do restart), `10b4a48` (P0.7/P1.1/P1.2), `8bbeac2`
(P1.4), seguidos das ferramentas, evidências e documentos. Todas as corridas foram lançadas por
`run_preflight.sh` (manifesto, hash do binário, diretório exclusivo); manifestos em
`evidence/r20/manifests/`. Cada comparação usa um único binário, salvo onde a tabela indica o
contrário (corridas de base da R19 com r19b contra corridas com `TRACE` em r20e: as opções diferem
justamente no que se compara, e a linha de base é idêntica bit a bit nos dois binários).

## 2. P0 — Robustez

### 2.1 P0.1 — Baseline R19

`baselines/R19_SS1_BASELINE.json` registra: o conjunto de opções (idêntico ao de
`R18_SS1_BASELINE`; a R19 só acrescentou diagnósticos e a lista de candidatos do palpite),
`R19_SS1_BASELINE.overrides`, os binários r18g/r19b/r19c com hash, compilador e bibliotecas, as
tolerâncias efetivas do deck N51, decks e estados iniciais de N51/N101/N201/N401 (copiados para
`baselines/fixtures` com sha256), 7 corridas de referência com seus eventos (selos, penetrações,
saídas da frente) e hashes, e as duas falhas. As corridas N401 da R18 (r18g, **sem** salto de RH) e
da R19 (r19b, com RH) estão registradas como campanhas diferentes.

Reprodução seletiva com o binário R20: `F6200_CONT` (r20a) tem `front.csv` idêntico ao de
`B19_N51_dt0.0625` (r19b), parando em 6200 no mesmo passo; `F9623_CONT` (r20a) é idêntico à
`N401_HEAD` da R18 nas 6921 linhas até a parada. A regressão de 130 s da linha de base passa com
todos os binários da rodada (r20a, b, c, d, e, f, g).

### 2.2 P0.2 — Restart nativo

Formato (`restart_write='LAST'|'ALL'`, `restart_file='...'`):

- fluxo não formatado (bits exatos), gravado em `restart.next` e renomeado (atômico); com `ALL`,
  também `restart_step<passo>.dat`;
- cabeçalho: marca, **versão** (1 e 2), malha (células, fantasmas, células do oleoduto), fechamentos,
  escalas, `tol_res` e 15 opções (esquema temporal, frentes, salto de momento, fluxo gasoso,
  atualização de Newton, Jacobianos, DELTA, dissipação, junção, selo, EOS, globalização);
- geometria (larguras e inclinações) — conferida bit a bit na leitura;
- estado: U com fantasmas, palavras baixas DELTA, tempo, próximo Δt, passos, rejeições, as duas
  frentes (célula, α_S/α_B, deslocamentos, pressões de referência), memória da junção, arrays de
  partida quente, dissipação defasada, fechamentos dinâmicos, razões de massa, relógios de saída e
  contadores de diagnóstico;
- checksum do **arquivo inteiro** (versão 2; a versão 1, escrita pelo r20a, tinha checksum só do
  estado e continua legível).

Não são serializados dados derivados reconstruíveis (estados de face, decomposições). O histórico
BDF2 não é gravado: restart com BDF2 é **recusado**.

| Verificação | Resultado |
|---|---|
| Gravar restart muda a solução? | não: corridas com `restart_write='ALL'` a cada 2 s têm as 9 saídas idênticas à linha de base congelada (r20a e r20c) |
| Reinícios N51 (r20a) em 41,1; 53,1; 61,2; 63,3; 81,5; 97,6; 99,6; 107,6; 111,6; 117,7 s | **10/10 idênticos** em front, riser_front, limitador, conservation, boundary_conditions, momentum_ledger, steps, monitor, fields, junction_transmission e checkpoint final |
| Reinícios na fixture 6200 (30,0 e 36,0 s) | idênticos, inclusive o status 6200 no passo 606 |
| Reinícios com r20c (61,2 e 107,6 s) e r20e lendo arquivo v1 | idênticos |
| Arquivo truncado / byte alterado / outra opção / outra malha / com `initial_u_file` | recusados: "truncated …", "integrity check failed (checksum)", "option set differs (option 4: RANKINE_HUGONIOT ≠ NONE)", "number of cells … differ (106 ≠ 206)", "mutually exclusive" |
| `baselines/check_restart.sh` (r20g) | PASS: 2 reinícios bit a bit (60,5 e 100,9 s) e 2 recusas |

Defeito encontrado e corrigido durante a rodada: no r20b o checksum era calculado por uma função
que faz E/S dentro da lista de E/S do `write` (E/S recursiva): a corrida travou na primeira
gravação. Corrigido no r20c; a corrida travada foi interrompida e anotada.

### 2.3 P0.3 — Saída da frente de gás pelo topo do riser

**Diagnóstico.** Nas corridas de passo constante (N51 e N101, Δt máx. 0,03125 s) a frente chega à
última célula em ≈ 10 s, como nas demais, e fica nela por 10,4–13,9 s com fração líquida de 0,4 a
2 %. Mecanismo: toda face interna de uma célula rastreada usa o estado reconstruído adjacente (o
traço), mas o contorno de saída usava a **média** da célula. Com a parte líquida no topo da célula,
a saída enxergava uma mistura com α ≈ α_B e retirava líquido só na proporção da média; a parte
líquida drenava assintoticamente e a fração não chegava a zero antes do selo seguinte.

**Correção** (`riser_head_outlet='TRACE'`, opt-in): enquanto a frente está na última célula, o
contorno de saída recebe a parte líquida da reconstrução, através do contorno de saída monofásico
de líquido, com a **mesma** pressão prescrita (nenhum dado novo de contorno). A frente atravessa a
saída quando a fração líquida da célula chega a zero, evento já existente (5), sem remover massa:
a célula passa a ser uma célula regular do riser com o mesmo U.

| Corrida | Permanência na última célula | Período (s) | Δp entrada (bar) | Δp base (bar) | x máx. (m) | Penetração / blowdown (s) | α máx. riser | Fr máx. |
|---|---|---|---|---|---|---|---|---|
| N51, Δt 0,125, média (R19) | 1,0 s | 70,997 | 0,257 | 0,259 | 3,242 | 11,03 / 7,43 | 0,322 | 1,40 |
| N51, Δt 0,125, TRACE | 0,12 s | 70,997 | 0,257 | 0,260 | 3,242 | 10,19 / 8,25 | 0,322 | 1,40 |
| N51, Δt 0,03125, média (R19) | 10,4–13,9 s | 72,031 | 0,262 | 0,265 | 3,353 | indefinida | 0,327 | 1,41 |
| N51, Δt 0,03125, TRACE | 0,16–0,22 s | 72,031 | 0,262 | 0,265 | 3,354 | 10,25 / 8,28 | 0,328 | 1,41 |
| N101, Δt 0,03125, média (R19) | ≈ 10 s | 72,451 | 0,263 | 0,268 | 3,441 | indefinida | 0,331 | 1,41 |
| N101, Δt 0,03125, TRACE | < 0,3 s | 72,469 | 0,263 | 0,268 | 3,443 | 10,28 / 8,38 | 0,331 | 1,41 |

A vazão mássica de gás na saída é a mesma nos dois tratamentos, com pico de 1,23 g/s
(`fig/head_exit.png`); só o instante da primeira chegada de gás ao topo se desloca de uma fração de
segundo. Balanço global com `TRACE` (r20c/r20e): resíduo por passo ≤ 1,6·10⁻¹³ kg (líquido),
≤ 4,1·10⁻¹⁵ kg (gás), ≤ 1,1·10⁻¹⁰ kg m/s (momento).

Conclusão: a retenção era um artefato do contorno, sem efeito mensurável sobre o ciclo. A
decomposição em estágios passa a ser definida em todos os níveis.

### 2.4 P0.4 — Falha 6200

Fixture: restart 0,44 s antes da falha (`F6200_CONT/restart_step596.dat`). Perfis de vazio no riser
antes da falha (células 38–51): 0,0010 → 0,0142 em 35,0 s; na chegada da frente (α_B = 0,0028), as
células 47–51 contêm vazio de 0,0023 a 0,0061 deixado pelo transiente inicial. Nos passos 603–606
a fração líquida da célula da frente passa de 0,238 a −0,262, −0,689 e −1,172, cruzando uma célula
por passo com Δt de 2·10⁻³ a 9·10⁻⁵ s.

Derivação. Depois de um cruzamento conservativo para cima, com fração −1 < φ < 0 na célula h, a
célula h+1 recebe o excesso, e a sua fração líquida, para um estado à frente **líquido**, é
φ' = 1 − |φ|·w_h/w_{h+1} > 0. Um valor φ' ≤ 0 calculado com a mesma referência (α_B, pressão) só é
possível se a célula h+1 já tinha vazio ≥ α_B: o estado à frente não é líquido e o salto
(α_B | líquido) que a reconstrução supõe não existe naquela célula. Não é falta de raiz nem de
condicionamento: é a hipótese estrutural da frente que deixa de valer.

Tratamento (`riser_head_dissolve='NO_LIQUID'`, opt-in): nesse caso a frente deixa de ser rastreada
(evento 6). **Nenhum estado é alterado**: o cruzamento já foi o rerotulamento conservativo; a célula
passa a ser regular, com o mesmo U. Critério matemático (existência do salto), sem limiar de α.

| Corrida | Resultado |
|---|---|
| `E6200_rst` (restart em 36,03 s, até 130 s) | completa; frente dissolvida no passo 604 (36,46 s); 2ª penetração em 98,58 s, frente rastreada normalmente e saída pelo topo (evento 5) em 118,70 s; resíduos do balanço global ≤ 1,4·10⁻¹³ kg, 2,7·10⁻¹⁶ kg, 1,8·10⁻¹² kg m/s |
| `E_N51_dt0.0625_T500` (TRACE + dissolução, desde t = 0) | completa 500 s, 8034 passos, 6 rejeições; 7 ciclos, período 71,687 s |

### 2.5 P0.5 — Referência inicial da frente do riser

O problema não é um palpite de Newton: α_B de referência é um dado da reconstrução da célula da base
do riser no primeiro passo de penetração. A escolha consistente é o α que a própria solução da junção
dá ao lado do riser: **α_R*(a) = a**. `riser_head_start='FIXED_POINT'` (opt-in) faz varredura
logarítmica em [10⁻⁴; 0,6] (49 pontos), bisseção em cada troca de sinal entre dois pontos
solúveis, aceita só raízes com |g| ≤ 10⁻⁸ (uma troca de sinal sem zero é salto do mapa, não raiz) e
escolhe a mais próxima do valor da penetração anterior (continuação do ramo); sem anterior, a menor.
Tudo é registrado em `riser_head_roots.csv`.

| Estado | Pontos solúveis | Raízes | Selecionada | Resultado |
|---|---|---|---|---|
| N51, penetração em 96,87 s | — | 1 | 0,05283 | eventos idênticos aos da linha de base (selos 51,53 e 115,37 s) |
| N401 da R18, 245,52 s (0,1 falha com 1623) | 44 de 49 (falham α ∈ [0,0015; 0,0031]) | 1 | 0,31542 (\|g\| = 1,5·10⁻¹¹) | `E9623_rst` completa até 262 s, 4 selos |

Limites: raízes tangentes (sem troca de sinal) não são detectadas pela varredura (**NOT_VERIFIED**);
a admissibilidade de cada raiz é a da solução da junção (que já verifica a estrutura de ondas H4); a
hiperbolicidade do estado reconstruído não é verificada de forma independente. O padrão (`LIST`)
continua o da R19. `junction_h4_start='EXPAND'` continua desligada, com a evidência da R19 (0
acionamentos); não foi removida.

### 2.6 P0.6 — Balanço global independente

`global_balance=.true.` (opt-in, só escrita) grava por passo aceito, com P = ∫ A U₃ ds e as massas
análogas: inventário antes do passo, no estado convergido e depois da contabilidade das frentes;
fluxos de entrada e saída integrados no passo; gravidade e atrito avaliados célula a célula com o
mesmo despacho de fechamentos da montagem (célula da frente incluída); salto de fluxo na face de
junção; resíduo do passo, resíduo acumulado e a variação introduzida por remapeamento, mudança de
topologia ou saída da frente. Nada vem do vetor resíduo do Newton e nada é recalculado com outra
topologia.

| Corrida | Resíduo máx. por passo: líquido / gás / momento | Acumulado no fim | Contabilidade das frentes (máx.) |
|---|---|---|---|
| `GBC_N51` (linha de base, 130 s) | 1,2·10⁻¹³ kg / 2,7·10⁻¹⁶ kg / 1,7·10⁻¹² kg m/s | 5·10⁻¹⁴ / 6·10⁻¹⁶ / 1,5·10⁻¹² | 2,4·10⁻¹⁴ / 2,4·10⁻¹⁷ / 1,3·10⁻¹⁴ |
| `GB_N51_dt0.03125` (130 s) | 1,4·10⁻¹³ / 3,8·10⁻¹⁵ / 1,2·10⁻¹⁰ | 8·10⁻¹⁴ / 2,8·10⁻¹³ / 7,6·10⁻¹⁰ | 2,4·10⁻¹⁴ / 2,4·10⁻¹⁷ / 2,6·10⁻¹⁴ |
| `TRC_N51_dt0.03125` (TRACE) | 1,6·10⁻¹³ / 4,1·10⁻¹⁵ / 1,1·10⁻¹⁰ | 3·10⁻¹⁴ / 2,8·10⁻¹³ / 7,1·10⁻¹⁰ | idem |

Inventários: 85 kg de líquido, 0,168 kg de gás, 79 kg m/s de momento. O resíduo relativo máximo de
momento por passo é 3·10⁻¹². A conservação das três componentes, incluindo as operações posteriores
ao Newton, está verificada no nível do arredondamento. `momentum_ledger.csv` continua sendo escrito
(compatibilidade bit a bit), mas `global_balance.csv` passa a ser a medida de conservação.

### 2.7 P0.7 — Jacobianos

`PRIMS_JAC_AUDIT_OUT` compara, na primeira iteração do primeiro passo de uma corrida (normalmente
reiniciada de uma fixture), cada coluna do Jacobiano montado com diferenças centrais do **mesmo**
resíduo (mesma dissipação defasada e mesmo estado das frentes) em dois passos, extrapoladas por
Richardson; a diferença entre os dois passos estima o erro da própria referência. Uma coluna é
consistente quando a diferença relativa é ≤ 10⁻⁶ ou não excede 10 vezes o erro da referência.

| Estado | Colunas | Consistentes | Observações |
|---|---|---|---|
| N51, 41,2 s (oleoduto estratificado, antes do selo) | 306 | 305 | regulares ≤ 6·10⁻¹⁰; U1/U3 do oleoduto com diferença igual ao erro da referência (rigidez acústica); 1 coluna fora: U3 da célula vizinha da junção, 2,3·10⁻⁶ relativo (mapa implícito H4/H7) |
| N51, 61,35 s (frente líquida no oleoduto) | 305 + 1 sem incógnita gasosa | 305 | célula da frente ≤ 5·10⁻⁷; célula líquida a jusante ≤ 8·10⁻⁸; U2 da célula vizinha da junção com U2 evanescente: referência inutilizável (erro 3·10⁸) |
| N51, 99,74 s (frente de gás no riser) | 306 | 304 | célula da frente ≤ 4·10⁻⁷; **2 colunas U2 acima da frente, U2 = 2·10⁻²² e 1,4·10⁻²¹ kg/m³** |
| N51, 107,74 s (frente perto do topo) | 306 | 306 | célula da frente ≤ 10⁻⁹; contorno ≤ 8·10⁻¹⁰ |
| N401, 241,57 s (antes da falha da R18) | 1066 | 1066 | ≤ 2,3·10⁻¹⁰ |

Leitura:

- Fluxos de Roe/SPLIT, fontes, contorno (`FORWARD` só atua com U2 < 10⁻¹² na célula de contorno;
  nos estados auditados a célula de contorno tinha gás regular), célula da frente com pressões
  distintas (salto de RH) e reconstrução ALE: consistentes.
- Colunas de gás evanescente (U2 ≈ 10⁻²¹): entradas da ordem de 10⁸–10⁹ (em unidades adimensionais,
  por unidade de U2) contra erro da referência da mesma ordem. Nenhuma diferença finita em dupla
  precisão resolve essas colunas: **NOT_VERIFIED**. É o mesmo piso de arredondamento do fluxo
  gasoso de Roe (§3.2).
- Complex-step **não foi usado**: o resíduo contém operações não analíticas (máximos e mínimos do
  limitador, valores absolutos da dissipação, ramos dos fechamentos, soluções iterativas da junção e
  da EOS da frente). Aplicá-lo exigiria reescrever essas operações; fica registrado como não
  aplicável, em vez de usado indevidamente.
- `EXPONENTIAL` é uma regra de atualização do Newton, não um Jacobiano: não entra na auditoria.
- Redundância de `PRESSURE` em N201/N401: não auditada (**NOT_VERIFIED**).

## 3. P1 — Consistência

### 3.1 P1.1 — Fluxo gasoso na fase evanescente

Por que a cota atual dá β ≈ c_l: o limitador mantém o **maior** peso de Roe admissível; quando o fluxo
de Roe sai da cota doadora, o fluxo limitado é a própria cota, β·U2_doador, e β é a maior velocidade
de onda da face (a acústica do líquido).

`gas_flux_positivity='LIMITED_UP'` (opt-in): fora da cota usa-se o fluxo upwind (ψ = 0),
G_g = max(F2(U_L), 0) + min(F2(U_R), 0) = U2·u_g do doador. A demonstração de positividade da R19
continua válida, com |u_g| ≤ β no lugar de β (ν menor). A linha gasosa do Jacobiano é exatamente a
derivada do upwind (ψ = 0 constante na face).

| Corrida (130 s, N51) | Selos / penetração (s) | Passos aceitos / rejeitados | Massa pelas faces limitadas |
|---|---|---|---|
| `LIMITED` (linha de base) | 51,532; 115,366 / 96,866 | 1081 / 10 | 1,2·10⁻¹⁸ kg |
| `LIMITED_UP` | 51,532; 115,380 / 96,942 | 1086 / 6 | 1,1·10⁻¹⁸ kg |

Limites:

- O fluxo passa a ser descontínuo em U na fronteira da cota (Roe de um lado, upwind do outro). Não
  prejudicou o Newton nesta corrida, mas isso não está demonstrado em geral.
- Entre U2 ≈ 2·10⁻²³ e ~10⁻²⁰ kg/m³ o fluxo de Roe pode ficar dentro da cota com erro de
  arredondamento comparável a U2·u_g: a consistência assintótica só vale onde o limitador atua.
- Estado: **EXPLORATORY**; a linha de base continua `LIMITED`.

### 3.2 P1.2 — Escala do resíduo gasoso

`gas_residual_scale='FLUX'` (opt-in): o resíduo gasoso de cada célula é medido contra
max(|U2ⁿ|, |U2|, Δt Σ|G_g|/Δs) da própria célula, sem piso de 10⁻⁷; uma célula sem gás e sem fluxo de
gás tem balanço identicamente nulo e não entra na norma (sem divisão).

| Corrida | Resíduo gasoso relativo máx. por faixa de U2 | Resultado |
|---|---|---|
| linha de base (`FLOOR`), 130 s | ≤ 7·10⁻¹⁰ (≥ 10⁻⁷); 3·10⁻³ (10⁻¹³–10⁻¹⁰); 2·10⁻² (10⁻¹⁶–10⁻¹³); 760 (10⁻²⁰–10⁻¹⁶); 10¹⁵ (< 10⁻³⁰) | completa |
| `FLUX` | ≤ 2,5·10⁻¹⁰ em todas as faixas até 61,2 s | **6000 em 61,23 s** |
| `FLUX` + `LIMITED_UP` | ≤ 1,4·10⁻¹⁰ em todas as faixas até 61,2 s | **6000 em 61,23 s** (U2 mín. 6·10⁻¹⁹ kg/m³) |

O Newton para no instante da falha de Roe da R18 (célula da base do riser drenando): a busca em
linha reduz λ até 7,6·10⁻⁶ sem baixar a norma de 2,8·10⁻⁴. Interpretação quantitativa: o fluxo gasoso
de Roe carrega um erro absoluto de arredondamento de ≈ 3·10⁻²⁰ (adimensional) que não escala com U2
(medido na R19). Com U2 ≈ 6·10⁻¹⁹ e |u_g| Δt/Δs ≈ 1, o resíduo relativo atingível é da ordem de 5 %,
muito acima de 10⁻¹⁰. O critério `FLOOR` da linha de base aceita esse resíduo porque escala por 10⁻⁷.
Conclusão: o balanço gasoso local abaixo de ~10⁻¹³ kg/m³ **não é resolúvel em dupla precisão com o
fluxo de Roe**; o erro absoluto aceito é ≤ 5·10⁻¹⁹ kg por célula e passo (R19). Resolver exigiria um
fluxo gasoso cujo arredondamento escale com U2 (por exemplo, a parte gasosa calculada em variáveis
relativas), e isso não foi implementado. `FLOOR` continua o padrão.

### 3.3 P1.3 — Recessão da frente do riser

Em nenhuma corrida de SS1 a frente do riser recua (0 cruzamentos para baixo em todas). Para provocar
recessão, a corrida `GBC_N51` foi reiniciada com a frente no riser (99,6 s) e uma pressão de
separador maior (2,3; 2,6 e 3,0 bar contra 2,08; fixture apenas). A frente desacelera de 0,9 para
0,12 m/s, mas **antes de recuar** a saída inverte o escoamento e o contorno recusa com
`BC_DATA_REQUIRED` (3132): o contorno de saída não tem dados de reservatório para refluxo de líquido.
Os resíduos do balanço global ficam ≤ 10⁻¹³ até a parada.

Estado: **BLOCKED** pelo contrato do contorno de saída. Recessão, desaparecimento por recuo e
interação com a junção continuam cobertos só pelo teste unitário da reconstrução
(`test_front_subcell`, seção 8). A comparação com Evje & Flåtten (2007), Eq. (104), é a da R19
(`void_wave_ef104.f90`; autovetores normalizados com dα = 1; estados e hipóteses no relatório da
R19), sem alteração nesta rodada.

### 3.4 P1.4 — `JF` em Nemoto (2008), Apêndice C

Leitura do listing (pp. 54–56, transcrição preservada em `validation/reference/nemoto2008/`): `JF`
não é argumento, não está em COMMON, DATA nem SAVE; o código calcula `JL=JT-JG` e lê `JF` em
`XJF=JF`, `R1=RF*JF*DH/MF` e `FJJ=JF+JG`. Não há outra definição no impresso.

`tests/jf_audit.sh` (gfortran 13.3.0):

- o compilador avisa: "‘jf’ is used uninitialized" na linha `XJF=JF`;
- com `-O0`, `-O2`, `-finit-real=zero`, `-finit-local-zero`, `-fno-automatic` (estático) e
  `-O2 -fno-automatic`, o resultado é **idêntico bit a bit** à variante determinística `JF = 0`;
- com `-finit-real=snan` e `-finit-real=inf` muda (até 0,79 m/s em j_g);
- com `-ffpe-trap=invalid` o programa para.

Referências executáveis mantidas separadas:

| Nome | Definição | Uso |
|---|---|---|
| `NEMOTO_PRINTED` | como impresso (`JF` indefinido) | **não é referência**: depende do modelo de memória |
| `PRINTED_ZERO` | `JF = 0` explícito (`JFMODE=1`) | reproduz as Figuras 6–11 |
| `NEMOTO_INITIALIZED` | `JF = JT − JG` (`JFMODE=0`) | correlação no par correto |
| `CHEXAL_PUBLISHED` | `module_chexal_1992` do PRIMS-F (Chexal et al., 1992) | igual a `NEMOTO_INITIALIZED` nos 2495 pares da R19 (módulo inalterado desde então; evidência reutilizada) |

Sensibilidade às hipóteses (15 pares de pressão 1–5 bar e σ 0,060–0,080 N/m): rms contra os 23
pontos digitalizados de Chexal de 0,17 a 0,89 m/s com `PRINTED_ZERO` (melhor: 3 bar, 0,080 N/m) e de
2,35 a 2,44 m/s com `NEMOTO_INITIALIZED`. A conclusão da R19 não depende das hipóteses. Significado
físico: `JF` é a velocidade superficial do líquido (j_f na notação de Chexal–Lellouche). Origem no
EPRI-PCLV: **NOT_VERIFIED** (fonte indisponível).

### 3.5 P1.5 — Contracorrente inclinada

Sem trabalho novo nesta rodada. Swananda/Ghajar, Ozaki & Hibiki (2015) e Kinoshita et al. (2019)
não foram consultados nesta rodada (**NOT_VERIFIED**). Estado: **BLOCKED**, como na R19. Chexal e a guarda
1071 foram preservados.

## 4. P2 — Ordem superior e convergência

**P2.1–P2.4 (BDF2 + SUBCELL, restart BDF2, ordem temporal BDF2, MUSCL): NOT_IMPLEMENTED.** A rodada
priorizou os portões P0 e o restart de Euler, que é pré-requisito do P2.2. A recusa contratual de
BDF2 com SUBCELL foi mantida.

### 4.1 P2.5 — Convergência conjunta espaço–tempo do período

Temporal, com o Δt efetivo:

| Malha | Δt máx. → Δt efetivo (s) | Período (s) | Ordem observada |
|---|---|---|---|
| N51 (TRACE; 0,0625 com dissolução) | 0,125→0,1205; 0,0625→0,0622; 0,03125→0,0311 | 70,997; 71,687; 72,031 | **1,00** (diferenças 0,690; 0,344) |
| N101 (R19; 0,03125 com TRACE) | 0,125→0,0923; 0,0625→0,0602; 0,03125→0,0312 | 71,403; 72,090; 72,469 | 0,93 (razões dos Δt efetivos ≠ 2) |
| N201 (R19) | 0,125→0,0583; 0,0625→0,0476; 0,03125→0,0300 | 72,265; 72,368; 72,692 | não monótono em Δt máx.; monótono em Δt efetivo |

Ajuste conjunto T = T∞ + C_h h^p + C_t Δt_ef (10 níveis, h = 1/N; `r20_joint_convergence.py`):
melhor p = 1,79, T∞ = 72,99 s, C_t = −13,5 s/s, rms 0,11 s (dispersão entre ciclos estabelecidos:
até 0,155 s). Mas p entre 0,30 e 2,50 dá rms dentro de 2× o mínimo, e retirar um ponto move T∞
entre 72,92 e 74,07 s (o ponto N401 é o mais influente). Os coeficientes temporais separados de N51
(≈ −11 s/s) e N101 (≈ −11,5 s/s) são próximos: a interação espaço–tempo é pequena.

**Envelope delimitado: T∞ ∈ [72,9; 74,1] s.** A ordem espacial não é identificável com N51–N401
nestes passos; não há convergência demonstrada, e a extrapolação de 73,0 s com ordem 0,81 da R19 é
um ponto dentro desse envelope, não uma estimativa com erro conhecido
(`fig/joint_convergence.png`).

## 5. P3 — Física

### 5.1 P3.1 — Ciclos com as correções

| Corrida (500 s) | Ciclos | Estabelecidos no fim | Retorno de Poincaré dos últimos |
|---|---|---|---|
| N51, Δt 0,125, TRACE | 6 | 4 | 5·10⁻⁴–1,2·10⁻³ |
| N51, Δt 0,0625, TRACE + dissolução | 7 | 4 | 4·10⁻⁵–7·10⁻⁴ |
| N51, Δt 0,03125, TRACE | 7 | 4 | 6·10⁻⁵–3·10⁻⁴ |
| N101, Δt 0,03125, TRACE | 7 | 4 | 8·10⁻⁸–1·10⁻⁴ (contração geométrica) |

Pelo critério a priori da R19 (≥ 5 consecutivos) nenhuma qualifica, **por duração** (500 s); os
mesmos níveis sem a correção qualificaram com 800 s na R19, e a correção não altera o período.
Estado: **EXPLORATORY**.

### 5.2 P3.2 — Blowdown brando

| Causa candidata | Evidência | Classificação |
|---|---|---|
| Retenção da frente na saída | período, amplitude, α máx., Fr máx. inalterados (§2.3) | **excluída** |
| Passo de tempo | período +1,0 s de Δt 0,12 a 0,03 (N51); α máx. 0,322 → 0,328 | contribui pouco; não muda o regime |
| Malha | α máx. 0,327 (N51) → 0,333 (N201/N401); Fr máx. 1,41 em todas | contribui pouco |
| Limitador gasoso | massa pelas faces limitadas ≤ 10⁻¹⁸ kg; `LIMITED_UP` dá os mesmos eventos | **excluída** |
| Remapeamento | contabilidade das frentes ≤ 2,4·10⁻¹⁴ kg | **excluída** |
| Dissipação de Roe, MUSCL/BDF2 | não testadas (P2 não implementado) | **NOT_VERIFIED** |
| Drift-flux (Bendiksen), compressibilidade, atrito, contornos | não discriminadas por campanhas nesta rodada | **NOT_VERIFIED** |

A solução fica no ramo de baixo Froude de Bendiksen (Fr ≤ 1,41 < 3,5) com vazio máximo de 0,33 no
riser: não atinge regime agitado nem anular. Com os fatores numéricos testados excluídos ou
pequenos, a discrepância com o experimento (período −15 %, amplitude ≈ metade) **continua sem
causa demonstrada**; as candidatas restantes são a dissipação numérica de primeira ordem e as
hipóteses constitutivas e de contorno.

### 5.3 P3.3–P3.5

Comparação experimental com incerteza numérica: o envelope do período [72,9; 74,1] s fica entre
11,5 e 12,7 s abaixo do experimento (85,6 s) e entre 6,3 e 7,5 s abaixo do modelo publicado
(80,4 s). Vazões, sensores, pressões absolutas e incertezas experimentais não foram reconferidos
diretamente nas fontes nesta rodada (**NOT_VERIFIED**). Casos independentes (Baliño, Nemoto,
Malekzadeh) e mapas de estabilidade: **NOT_IMPLEMENTED**.

## 6. Regressões

| Verificação | Resultado |
|---|---|
| Linha de base congelada (130 s, 9 saídas) com r20a, r20b, r20c, r20d, r20e, r20f, r20g | idêntica bit a bit em todos |
| Corridas com `restart_write='ALL'` e `global_balance=.true.` | 9 saídas idênticas à linha de base (as opções só escrevem) |
| Restart (`check_restart.sh`, r20g) | PASS (2 reinícios bit a bit, 2 recusas) |
| Padrões | nenhuma opção nova ativa por omissão; `closure_contract.txt` registra só as opções ligadas |
| Suíte completa (unitários, CLI, opções R10–R18, DYNAMIC_BURR, SUBCELL R17) | **não reexecutada** nesta rodada (**NOT_VERIFIED**); a regressão dirigida acima cobre o caminho padrão e a linha de base |

## 7. Pendências (em ordem)

1. BDF2 + SUBCELL e restart BDF2 (o formato de restart já tem versão; o histórico precisa ser
   acrescentado).
2. MUSCL nas células regulares, para discriminar a dissipação numérica como causa do blowdown brando.
3. Contorno de saída com refluxo (dados de reservatório) para qualificar a recessão da frente do
   riser.
4. Fluxo gasoso com arredondamento proporcional a U2 (destrava `FLUX` e a verificação das colunas
   evanescentes do Jacobiano).
5. N401 em mais níveis de Δt, para tornar a ordem espacial identificável.
6. Suíte completa de regressão com o binário final.
7. Fontes experimentais e constitutivas (P1.5, P3.3) a obter.

## 8. Reprodução

```
# linha de base e restart
BIN=… validation/diagnostics/ss1_mesh_20261123/baselines/check_r18_baseline.sh OUT
BIN=… validation/diagnostics/ss1_mesh_20261123/baselines/check_restart.sh OUT
# opções da rodada (todas opt-in)
restart_write='ALL' checkpoint_interval_s=… | restart_file='…/restart_stepK.dat' initial_u_file=''
riser_head_outlet='TRACE'  riser_head_dissolve='NO_LIQUID'  riser_head_start='FIXED_POINT'
global_balance=.true.  gas_flux_positivity='LIMITED_UP'  gas_residual_scale='FLUX'
PRIMS_JAC_AUDIT_OUT=jac.csv  (auditoria do Jacobiano na primeira iteração)
# análise
python3 validation/diagnostics/ss1_mesh_20261123/r20_jacobian_audit.py OUT.json jac*.csv
python3 validation/diagnostics/ss1_mesh_20261123/r20_joint_convergence.py OUT.json LABEL=cq.json:RUN:N …
python3 validation/diagnostics/ss1_mesh_20261123/r20_figures.py FIG RUNS_R19 RUNS_R20 joint.json
bash validation/reference/nemoto2008/tests/jf_audit.sh
```

Evidências: `validation/diagnostics/ss1_mesh_20261123/evidence/r20/` (manifestos e decks, `run_status`
e eventos de todas as corridas, `global_balance.csv` comprimidos, auditorias de Jacobiano, raízes da
frente, JSON de análise, figuras, `SHA256SUMS`).

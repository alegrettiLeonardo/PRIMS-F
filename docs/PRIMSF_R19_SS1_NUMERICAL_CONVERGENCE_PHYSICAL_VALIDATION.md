# PRIMS-F — Rodada 19: qualificação numérica e validação científica do SS1

Data: 25/11/2026. Worktree `PRIMS-F-ss1-mesh-20261123`, branch
`implementation/ss1-mesh-muscl-countercurrent-20261123`. Commits locais; nada foi enviado (`push`),
mesclado ou alterado em `main` (`f3717dd`) e no PR #5.

Caso: SS1 = caso 2 da Tabela 3 de Baliño, Burr & Nemoto (2010). Modelo: domínio único
oleoduto + riser em volumes finitos conservativos, massa por fase, momento da mistura com inércia,
drift-flux (premissa de Burr preservada). Nenhum parâmetro foi ajustado para reproduzir o
experimento; EOS, geometria, condições de contorno, `tol_res = 1e-10` e padrões não foram alterados.

Todas as tabelas numéricas deste relatório são geradas por `r19_report_tables.py` a partir dos JSON
de análise (nenhum número de tabela foi digitado à mão).

## 0. Resultado em uma página

1. **A corrida N401 da Rodada 18 parou por uma causa agora demonstrada e corrigida.** A repetição com
   o binário R19 é idêntica bit a bit à da R18 até a parada (6921 passos); no passo da 4ª reabertura
   (245,52 s) o palpite fixo α_B = 0,1 da frente de gás do riser não resolve a face de junção
   (status 1623 → o 9623 da R18); o candidato seguinte (α_B = 0,089, último valor aceito) resolve e a
   corrida segue. A corrida da R18 tinha **zero** ciclos estabelecidos (três intervalos selo a selo,
   dois deles transitórios).
2. **A linha de base `R18_SS1_BASELINE` está congelada, reproduzida bit a bit e protegida** por uma
   regressão de 130 s com hashes.
3. **`run_status.txt` passou a escrever os diagnósticos das opções R17/R18 com qualquer integrador**,
   sem alterar a solução (saídas idênticas byte a byte).
4. **A positividade do fluxo gasoso limitado está demonstrada num domínio delimitado, não
   incondicionalmente** (§2.4). Dois limites foram medidos e não atenuados: o limite assintótico
   G_g = U2·u_g0 **não** é satisfeito quando a cota doadora está ativa (o gás sai a β ≈ c_l, não a
   u_g); e o balanço local de gás **não é resolvido** em células com U2 < 10⁻¹³ kg/m³ (resíduo
   relativo de ordem 1 ou maior), embora o erro absoluto seja ≤ 5·10⁻¹⁹ kg por célula e passo.
5. **Das três correções de gás evanescente, duas são necessárias e uma é redundante na linha de
   base atual**: sem o Jacobiano de contorno unilateral a corrida falha (3090 em 91,16 s); sem a
   atualização exponencial o passo colapsa (Δt médio 0,005 s, 25 vezes mais passos); sem o Jacobiano
   de junção `PRESSURE` o ciclo é o mesmo dentro da dispersão entre ciclos (N51 e N101, 500 s).
6. **Rankine–Hugoniot, remapeamento e momento estão fechados no nível de arredondamento ou da
   tolerância do solver** (§2.6). A frente de penetração é um salto espacial de uma célula que viaja
   a u_g; o campo de vazio **não** é exatamente linearmente degenerado com líquido compressível: o
   desvio medido no sistema real coincide com a Eq. (104) de Evje & Flåtten (2007) dentro de 0,7 %.
7. **Refinamento.** O período cresce com o refinamento temporal e espacial e não fecha a distância ao
   experimento: ≈ 71,0 s (N51, Δt 0,125) → 72,7 s (N201, Δt 0,03125); extrapolação de Richardson
   espacial em Δt = 0,03125: ordem observada 0,81, ≈ 73,0 s (GCI 0,56 %). Referências: experimento
   85,6 s; modelo publicado 80,4 s. **A convergência conjunta espaço–tempo não está demonstrada**
   (§3.1–3.2); a corrida N51 com Δt máx. 0,0625 **falhou** (status 6200).
8. **Ciclo-limite** qualificado pelo critério fixado a priori (≥ 5 ciclos estabelecidos
   consecutivos) em N51, N101 e N201 com Δt máx. 0,03125 s (8 ciclos cada, corridas de 800 s) e em
   N101 com Δt máx. 0,125 s (11 ciclos). N51 com Δt máx. 0,125 s **não** qualifica (dispersão de
   ±0,1 s por quantização dos eventos); N401 tem só 2 ciclos estabelecidos (NOT_VERIFIED).
9. **Nemoto (2008).** Referência executável independente criada. As curvas de Chexal das Figuras
   6–11 da tese só são reproduzidas com a rotina *como impressa*, em que `JF` nunca é atribuído
   (velocidade superficial de líquido nula na correlação). O `module_chexal_1992` do PRIMS-F
   coincide com a rotina da tese em 2495 pares de escoamento (|ΔC0| ≤ 2,9·10⁻⁶).
10. **Não implementado nesta rodada:** BDF2 com `SUBCELL` (recusado por contrato), MUSCL, validação
    experimental com casos independentes e mapas de estabilidade.

### Matriz de estado

| Item | Estado | Evidência principal |
|---|---|---|
| P0.1 N401: resultado completo ou causa da interrupção | **PASS** | `P01_N401_HEAD_noRH` (prefixo idêntico à R18, `riser_head_guess.csv`); `B19_N401_dt0.125` completa 400 s |
| P0.2 Linha de base `R18_SS1_BASELINE` reproduzível | **PASS** | reprodução bit a bit de `N51_HEAD` e `N51_HEAD_RH`; `baselines/check_r18_baseline.sh` |
| P0.2 Reinício a partir de checkpoint com frentes | **NOT_IMPLEMENTED** | o estado das frentes não é gravado no checkpoint (ver P2.1) |
| P0.3 `run_status.txt` e auditoria de `junction_h4_start='EXPAND'` | **PASS** (contadores); EXPAND: nenhum acionamento nas duas corridas auditadas, mantida desligada e não removida | confronto com CSV; `H4X_N51_RH`, `H4X_N401_HEAD_noRH` |
| P0.4 Positividade do limitador: demonstração e domínio | **PASS no domínio delimitado**; limite assintótico **FAIL** onde a cota atua; contornos e face de junção **NOT_VERIFIED** | §2.4; `tests/test_gas_flux_limiter.f90` (11 924 verificações) |
| P0.5 Três correções de gás evanescente, isoladas | **PASS** (isolamento) / Jacobianos em alta precisão **NOT_VERIFIED** / balanço local de gás em U2 < 10⁻¹³ kg/m³ **FAIL** (relativo) | corridas `L1O_*`; faixas de resíduo do binário r19c |
| P0.6 RH, remapeamento, GCL nas duas frentes | **PASS** (frente do oleoduto, remapeamento, momento, frente de penetração como salto espacial); recessão da frente do riser e resíduo RH da frente do riser em corrida **NOT_VERIFIED**; N51 Δt 0,0625 **FAIL** (6200) | §2.6 |
| P1.1 Refinamento temporal | **EXPLORATORY** (N101: ordem ≈ 0,9; N201 não monótono; N51 com um nível falho) | §3.1 |
| P1.2 Refinamento espacial | **EXPLORATORY** (ordem 0,81 em Δt 0,03125; convergência conjunta não demonstrada) | §3.2 |
| P1.3 Ciclo-limite | **PASS** em N51, N101, N201 (Δt 0,03125) e N101 (Δt 0,125); N51/Δt 0,125 **não qualificado**; N401 **NOT_VERIFIED** (2 ciclos) | critério a priori, §3.3 |
| P1.4 Decomposição do ciclo e discrepâncias | **EXPLORATORY** | §3.4 |
| P1.5 Auditoria executável de Nemoto (2008) | **PASS** (reprodução parcial declarada) | `validation/reference/nemoto2008/` |
| P1.6 Chexal e contracorrente inclinada | **BLOCKED** (evidência reforçada; nenhum fechamento candidato com base suficiente) | §3.6 |
| P2.1 BDF2 + SUBCELL + fluxo limitado | **NOT_IMPLEMENTED** (recusa por contrato) | §4 |
| P2.2 MUSCL | **NOT_IMPLEMENTED** | §4 |
| P3 Validação experimental e mapas de estabilidade | **BLOCKED** (portões numéricos P1.1–P1.2 abertos); comparação com o caso 2 apenas reportada | §4 |
| Regressões e padrões byte a byte | ver §6 | `r19/env_final/summary.txt` |

## 1. Proveniência

| Item | Valor |
|---|---|
| Commits da rodada (locais) | `712e3ba` (linha de base + diagnósticos, fonte do binário r19b), `adfcf68` e `b1c40c8` (teste do limitador + diagnósticos r19c), `629569e` (referência Nemoto), `9911bc5` (regressão da linha de base), seguidos dos commits de ferramentas, evidências e documentos |
| Binário da campanha | `prims_f_r19b`, sha256 `e0e1ac1ebf2c2679aeb7d308af291e7769ccf05377b4a0d299c2d87724ce2560` (fonte = `712e3ba`) |
| Binário de diagnóstico e final | `prims_f_r19c` = `prims_f_r19_final`, sha256 `5d7cefbd5ff529b659655e87d2c3c19f299b2c55e11542ed06862393e9e26946` (fonte = `adfcf68`; recompilado da árvore confirmada com o mesmo hash) |
| Diferença r19b → r19c | somente escrita de diagnósticos; o fixture `DIAG19C_N51_RH` (130 s) é prefixo, linha a linha, da corrida r19b |
| Lançamento | todas as corridas por `run_preflight.sh` (manifesto, hash do binário, diretório exclusivo); manifestos em `evidence/r19/manifests/` |
| Não misturar binários | as campanhas de refinamento e de ciclo usam só r19b; isolamento P0.5, auditoria EXPAND e diagnósticos usam só r19c, identificados em cada tabela |
| Ambiente | WSL `weg-linux`, gfortran 13.3.0, 4 núcleos; até 9 processos simultâneos (os tempos de parede não são medida de custo) |

Os manifestos das corridas da campanha registram `git sha 3711d4a` + árvore suja e o hash do
`git diff` das fontes; esse estado de fonte é o do commit `712e3ba` (r19b) e `adfcf68` (r19c).

## 2. Portões P0

### 2.1 P0.1 — N401

Corrida da Rodada 18 (`r18/runs/N401_HEAD`, binário r18g `ec1049bf…`, manifesto PASS, opções da
linha de base **sem** `front_momentum_jump='RANKINE_HUGONIOT'`): parou em 245,520 s com
`status=9623`, `termination_reason=PREPARE_DISSIPATION`, 6921 passos aceitos e 1332 rejeitados,
2816 s de parede. Eventos: selos em 24,46; 52,02; 119,49 e 191,82 s; penetrações em 28,47; 100,82;
173,08 e 245,52 s. Intervalos selo a selo: 27,56; 67,47 e 72,32 s. Pelo critério de §3.3 nenhum é
"estabelecido" (o primeiro é o transitório da condição inicial, o segundo ainda é transitório e o
terceiro não tem antecessor comparável). **Três selos e reaberturas não eram três ciclos.**

Causa (demonstrada, não inferida): `r19/runs/P01_N401_HEAD_noRH` usa o mesmo deck e as mesmas opções
com o binário r19b. `front.csv` é **idêntico bit a bit** ao da R18 nas 6921 linhas. No passo 6921
(245,520 s), `riser_head_guess.csv` registra:

```
6921, 2.4552017306324709E+02, candidato 1, alpha_B = 1.0000000000000001E-01, junction_status 1623
6921, 2.4552017306324709E+02, candidato 2, alpha_B = 8.9246443909811596E-02, junction_status 0
```

1623 é "sem passo amortecido admissível" na solução interna da junção (H4); somado a 8000 em
`PREPARE_DISSIPATION` dá o 9623 da R18. O palpite inicial fixo de α_B na criação da frente de gás não
tinha solução da face de junção naquele estado; o último α_B aceito tem. Com o recurso, a corrida
completa 300 s (5º selo em 264,17 s). Nas outras 3 criações da mesma corrida e em todas as criações
das demais corridas da campanha o candidato 0,1 funciona (coluna "palpites alternativos" de §2.5),
de modo que as corridas da R18 que não falharam são reproduzidas bit a bit.

Corrida N401 da linha de base completa (`B19_N401_dt0.125`, com Rankine–Hugoniot, 400 s): ver as
tabelas de §3. Ela tem 5 intervalos selo a selo e **2 ciclos estabelecidos**; não qualifica um
ciclo-limite em N401 (faltam ciclos, não há falha).

### 2.2 P0.2 — Linha de base congelada

`validation/diagnostics/ss1_mesh_20261123/baselines/`:

- `R18_SS1_BASELINE.overrides`: `junction_front='SUBCELL'`, `front_momentum_jump='RANKINE_HUGONIOT'`,
  `gas_flux_positivity='LIMITED'`, `newton_gas_update='EXPONENTIAL'`,
  `boundary_jacobian_u2='FORWARD'`, `junction_seal_ijac_u2='PRESSURE'`, `riser_front='HEAD'`,
  sobre o deck Bendiksen (`closure_riser=2`, `u1_storage='DELTA'`, `newton_jacobian='ASSEMBLED'`,
  dissipação `LAGGED`, `MEMO`). Roe continua sendo o fluxo de referência; a cauda de gás do riser
  permanece distribuída (não é rastreada).
- `run_r18_baseline.sh`: lança um deck com esse conjunto por `run_preflight.sh`.
- `check_r18_baseline.sh` + `R18_SS1_BASELINE_N51_130s.sha256` + `fixtures/`: regressão de 130 s
  (primeiro selo, frente com cruzamentos nos dois sentidos, penetração com a frente do riser,
  segundo selo), 9 saídas comparadas por sha256.

| Verificação | Resultado |
|---|---|
| `REP_N51_HEAD_RH` (r19b, 500 s) × `r18/N51_HEAD_RH` (r18g) | idênticos: `monitor.csv`, `checkpoint.dat`, `front.csv`, `riser_front.csv`, `gas_flux_limiter.csv`, `conservation.csv`, `fields.csv`, `momentum_ledger.csv`, `junction_transmission.csv`, `boundary_conditions.csv`, `rejected_proposals.csv`; `steps.csv` difere só nas 3 colunas de tempo de CPU |
| `REP_N51_HEAD` (r19b) × `r18/N51_HEAD` | idem |
| Determinismo com o mesmo binário | `check_r18_baseline.sh` executado duas vezes com r19c: hashes iguais |
| r19c × r19b | fixture de 130 s é prefixo linha a linha da corrida de 500 s |

Limite: o checkpoint não contém o estado das frentes (célula, α_S, deslocamento, palavras DELTA da
frente, α_B, referência de pressão). **Reiniciar uma corrida com frente ativa não é possível**
(NOT_IMPLEMENTED; requisito de P2.1).

### 2.3 P0.3 — `run_status.txt` e `junction_h4_start='EXPAND'`

Os contadores das opções R17/R18 estavam dentro do bloco `if(bdf2_on)`. Agora são escritos para
qualquer integrador, apenas para as opções ligadas: esquema e passos, balanço de massa máximo,
eventos de selo e intervalo selo a selo, frentes criadas/extintas, cruzamentos, remapeamentos
(máximo, soma transferida e — r19c — defeito de conservação), resíduos de Rankine–Hugoniot (três),
atividade do limitador (passos, avaliações de face, menor peso de Roe, massa limitada),
atualizações exponenciais, Jacobianos de contorno unilaterais, palpites alternativos da frente do
riser, massa gasosa mínima e resíduo gasoso em células evanescentes; com r19c, também o resíduo de
momento do passo convergido e o resíduo gasoso por faixa de U2.

Confronto com os CSV (`REP_N51_HEAD_RH`): `seal_events` 7 = 7 linhas com evento 1 em `front.csv`;
`front_vanished` 6 = 6 eventos 4; cruzamentos 14/13 = eventos 2/3; `gas_flux_limited_steps` 568 =
568 linhas com faces limitadas em `gas_flux_limiter.csv`; `riser_head_created` 6 = 6 inícios de
frente em `riser_front.csv`; `backward_euler_steps` = `accepted_steps`. A leitura dos CSV precisa
aceitar expoentes de três dígitos escritos pelo Fortran sem a letra (`6.88-112`); as ferramentas
desta rodada fazem isso.

A solução não muda: saídas idênticas byte a byte (§2.2) e padrões inalterados (§6).

`junction_h4_start='EXPAND'` (expansão do ponto de partida da busca H4; desligada na linha de base):

| Corrida (binário r19c) | Término | t final (s) | Soluções H4 com partida expandida | Comparação |
|---|---|---|---|---|
| `H4X_N51_RH` (linha de base + EXPAND, 130 s) | COMPLETED | 130,00 | 0 | monitor, front, riser_front, conservation e checkpoint **idênticos** à linha de base |
| `H4X_N401_HEAD_noRH` (corrida da R18 + EXPAND) | COMPLETED (0) | 250,00 | 0 | primeiras 6921 linhas de `front.csv` idênticas às da corrida sem EXPAND; palpites no passo 6921: candidato 1 → status 1623; candidato 2 → status 0 |

Nas duas corridas a partida expandida **não é acionada nenhuma vez** e a trajetória é idêntica à da
corrida sem a opção. Em particular, ela não atua na falha de 245,52 s da corrida N401 da R18 (o
candidato 0,1 continua falhando com 1623; quem resolve é o segundo candidato de α_B). Somando à
evidência da R18 (não resolveu as falhas de N101/N201 só com positividade), a opção não mostrou
efeito em nenhum caso examinado. É candidata a remoção; **não foi removida nesta rodada** porque
"sem efeito nos casos examinados" não é prova de redundância em geral, e a evidência fica guardada.

### 2.4 P0.4 — Positividade do fluxo gasoso limitado

Fluxo implementado nas faces internas com pelo menos um lado bifásico (não nas faces de junção T1 nem
nas faces líquido|líquido):

- F_up = max(F2(U_L), 0) + min(F2(U_R), 0), com F2(U) = U2·u_g (fluxo físico de gás);
- β = max(a_face, |u_g,L|, |u_g,R|), a_face = maior velocidade de onda da face (≈ c_l);
- Ĝ = F_up + ψ (F_Roe − F_up), ψ ∈ [0, 1] o **maior** peso de Roe com −β U2_R ≤ Ĝ ≤ β U2_L.

**Propriedade 1 (cota doadora, exata).** Para U2_L, U2_R ≥ 0, F_up está dentro das cotas
(F_up ≤ |u_g,L| U2_L ≤ β U2_L e F_up ≥ −|u_g,R| U2_R ≥ −β U2_R); se F_Roe as viola, ψ =
(cota − F_up)/(F_Roe − F_up) ∈ [0, 1) e Ĝ = cota. Logo −β U2_R ≤ Ĝ ≤ β U2_L sempre.

**Propriedade 2 (cota a priori de Euler implícito).** Numa célula i cujas duas faces obedecem à
Propriedade 1, toda solução do passo implícito com resíduo local r_i satisfaz

m_i^{n+1} = m_i^n + r_i − (Δt/Δs_i)(Ĝ_{i+1/2} − Ĝ_{i−1/2}) ≥ m_i^n + r_i − ν_i m_i^{n+1},
ν_i = (β_{i+1/2} + β_{i−1/2}) Δt/Δs_i,

isto é, **m_i^{n+1} ≥ (m_i^n + r_i)/(1 + ν_i)**. Usa o pior caso nas duas faces ao mesmo tempo
(saída simultânea), os β da própria solução (dependência não linear, sem linearização), qualquer Δt
e qualquer fluxo incidente (entradas só aumentam m). Com malha não uniforme ou área variável, ν_i =
(A_{i+1/2} β_{i+1/2} + A_{i−1/2} β_{i−1/2}) Δt/V_i.

**Forma de M-matriz.** Escrevendo Ĝ_{i+1/2} = c⁺ m_i − c⁻ m_{i+1} com 0 ≤ c^± ≤ β (possível pela
Propriedade 1), o sistema do gás é (I + ΔtL(m)) m^{n+1} = m^n com diagonal positiva, extradiagonais
não positivas e soma de coluna 1 no interior: uma M-matriz dependente da solução, com inversa não
negativa. É o argumento de forma incremental; vale para qualquer solução e é conservativo (um fluxo
por face).

**O que não está demonstrado (domínio da garantia).**

| Aspecto | Situação |
|---|---|
| Existência da solução e convergência de Newton | não demonstradas; observadas nas corridas |
| Resíduo não nulo | a garantia é m ≥ (m^n + r)/(1+ν). A norma de convergência escala o resíduo do gás por max(U2, 10⁻⁷); em células evanescentes \|r\| pode exceder m^n (medido: §2.5). Nelas a positividade do estado aceito vem da atualização multiplicativa (`EXPONENTIAL`), não do limitador |
| Face de junção T1 | não limitada: H7 e "líquido à esquerda" dão fluxo gasoso nulo, H4 dá entrada ≥ 0; refluxo de gás pela junção não é coberto — **NOT_VERIFIED** |
| Contornos | entrada com vazão imposta ≥ 0; a saída não passa pelo limitador (a cota doadora não é imposta ao fluxo de contorno) — **NOT_VERIFIED**; nenhuma falha observada |
| Célula da frente (SUBCELL/HEAD) | a média pode ter U2 ≤ 0 dentro do passo (φ > 1) por construção; o objeto admissível é a reconstrução (α_S, φ ∈ (−1, 2)), não a média. Fora do alcance da Propriedade 2 |
| Fase exatamente ausente (U2 = 0) | só existe em células de fechamento líquido (acima da frente do riser, a jusante da frente do oleoduto); o fechamento do riser não é avaliável em U2 = 0 |
| Remapeamento ALE | relabeling entre duas células, conservativo (defeito ≤ 2·10⁻¹⁵, §2.6); a positividade depende de φ ∈ (−1, 2), verificado a cada passo (status 6200 quando violado, sem recorte) |
| Admissibilidade completa | **não** demonstrada: α < 1, hiperbolicidade e domínio do fechamento não decorrem da positividade do gás |

**Consistência de alterar somente G_g.** Conservativo (um fluxo por face) e consistente
(F(U,U) = F(U): o limitador nunca atua num par uniforme). Os fluxos de líquido e de momento são os de
Roe, bit a bit. Em faces limitadas o fluxo deixa de ser o de Roe do sistema; nenhuma propriedade de
entropia ou de resolução exata de contatos é reivindicada ali.

**Limite assintótico — resultado negativo.** Pede-se G_g = U2·u_g0 + o(U2). O extremo ψ = 0 (upwind)
satisfaz. O limitador implementado escolhe o maior peso de Roe admissível, e quando a cota atua o
fluxo é a própria cota: Ĝ = ±β U2_doador, O(U2) mas com coeficiente β ≈ 1500 m/s em vez de u_g0 ≈
1 m/s (medido: |Ĝ/F_up| de 1,5·10³ a 1,9·10³ nas faces com doador não nulo). O limite pedido **não é
satisfeito** nas faces com cota ativa. Usar β = max|u_g| o satisfaria, mas limitaria o fluxo de Roe
também em regiões regulares (sempre que o termo central excede o transporte material do doador),
contrariando "manter Roe onde admissível"; fica como alternativa opt-in não implementada.

**Piso de arredondamento do fluxo de Roe.** No teste de gás evanescente (face 2,00|1,98 bar,
u_l 1,0|1,2 m/s, mesmo U2 dos dois lados), F_Roe/U2 = 1,72 m/s para U2 ≥ 10⁻²⁰ kg/m³, mas
−296 m/s em 10⁻²² e −3·10¹⁰ m/s em 10⁻³⁰: abaixo de ≈ 10⁻²² kg/m³ o fluxo gasoso de Roe é um valor
absoluto de ordem 3·10⁻²⁰ (arredondamento das ondas acústicas) que **não escala com U2**. É o
mecanismo da falha de 61,29 s da R18 (F_Roe = 8,3·10⁻¹⁶ saindo de uma célula com 2,1·10⁻²³).

**Linha gasosa do Jacobiano.** Com Roe mantido (U2 ≥ 10⁻¹²), a linha analítica concorda com
diferenças do mesmo fluxo dentro de 0,9 % (a diferença numérica é a ruidosa). Em faces limitadas a
linha é ψ·Roe + (1−ψ)·upwind **sem** dψ/dU: a coluna do doador vale ≈ 0 quando a derivada verdadeira
é −β (−1499 m/s no teste). Newton é inexato nessas faces; o resíduo usa o fluxo limitado correto.

**Teste adversarial** (`tests/test_gas_flux_limiter.f90`, 11 924 verificações, 0 falhas): 1701
faces de riser (9 × 9 níveis de U2 de 10⁻³⁰ a 0,5 kg/m³, 7 pares de velocidade incluindo sinais
opostos e divergentes, 3 pares de pressão), cada uma avaliada com o limitador desligado, em `PROBE`
e em `LIMITED`. Roe viola a cota doadora em 363 faces; 370 são limitadas. Verificado: só o fluxo de
gás muda; um fluxo por face; cota com β recalculado de forma independente; Roe bit a bit onde ψ = 1;
fluxo limitado entre upwind e Roe; consistência; e a Propriedade 2 numa célula drenada pelas duas
faces (estado da falha da R18: 2,1·10⁻²³ kg/m³ entre vizinhos com 1,5·10⁻¹³): com o fluxo limitado o
balanço de gás tem uma raiz positiva e nenhuma abaixo de m^n/(1+ν) = 1,4·10⁻²⁶ kg/m³ (ν = 1496);
**com Roe o balanço não tem raiz positiva** em nenhum dos 2801 valores testados.

**Atividade nas corridas** (face de menor ψ por passo; `r19_front_limiter_audit.py`):

| Corrida | Passos | Passos limitados | No trecho selado / na penetração / no blowdown | Doador com U2 = 0 exato | ψ < 10⁻³ | Massa pelas faces limitadas (kg) | ∑\|F_Roe − F_lim\| A Δt (kg) | Gás injetado (kg) |
|---|---|---|---|---|---|---|---|---|
| `REP_N51_HEAD_RH` | 4165 | 568 | 87 / 481 / 0 | 481 | 559 | 1,0·10^-19 | 6,3·10^-18 | 0,1436 |
| `B19_N101_dt0.125` | 5415 | 785 | 3 / 782 / 0 | 782 | 785 | 3,8·10^-37 | 9,0·10^-7 | 0,1436 |
| `B19_N201_dt0.03125` | 16666 | 2331 | 0 / 2331 / 0 | 2331 | 2331 | 0 | 2,8·10^-11 | 0,1436 |
| `B19_N401_dt0.125` | 11943 | 2469 | 1 / 2468 / 0 | 2468 | 2469 | 1,6·10^-49 | 6,7·10^-12 | 0,1149 |
| `L1O_noPRS_N101_T500` | 5579 | 778 | 1 / 777 / 0 | 777 | 778 | 2,1·10^-49 | 9,0·10^-7 | 0,1436 |

A maior parte dos passos limitados ocorre durante a penetração, na face entre a célula da frente do
riser e a célula líquida acima (doador com U2 = 0 exato: o limitador zera um fluxo de Roe que
retiraria gás de uma célula sem gás). No trecho selado atua na primeira face do riser (a face da
falha da R18). A massa que atravessa faces limitadas é desprezível; a coluna ∑|F_Roe − F_lim|AΔt
mede quanto fluxo de Roe foi suprimido (até 9·10⁻⁷ kg em N101, 6·10⁻⁶ do gás injetado).

### 2.5 P0.5 — As três correções de gás evanescente, isoladas

Corridas "retire uma" sobre a linha de base (N51, binário r19c):

| Corrida | Opção retirada | Resultado |
|---|---|---|
| `DIAG19C_N51_RH` | nenhuma | completa 130 s: 1081 passos, 10 rejeições |
| `L1O_noEXP_N51` | `newton_gas_update='EXPONENTIAL'` | **colapso de Δt** depois de 61,3 s: 1679 passos entre 61,3 e 70,1 s (Δt médio 0,0053 s, mínimo 0,0011 s) contra 66 passos da linha de base entre 61,3 e 69,0 s; interrompida pelo operador (regra de governança); diretório mantido com `STOP_NOTE.txt` |
| `L1O_noFWD_N51` | `boundary_jacobian_u2='FORWARD'` | **falha**: `status=3090` (Jacobiano de contorno) em 91,16 s, 767 passos |
| `L1O_noPRS_N51` | `junction_seal_ijac_u2='PRESSURE'` | completa 130 s (1084 passos, 9 rejeições); trajetória diferente da linha de base a partir do primeiro selo (caminho de Newton), mesma física |

A terceira opção foi então auditada por 500 s em duas malhas:

| Corrida | T (s) | Δp entrada (bar) | x máx. (m) | Passos aceitos / rejeitados |
|---|---|---|---|---|
| `REP_N51_HEAD_RH` (N51_base) | 70,997 (70,969–71,044; n = 3) | 0,2571 | 3,242 | 4165 / 69 |
| `L1O_noPRS_N51_T500` (N51_noPRS) | 70,910 (70,856–70,956; n = 4) | 0,2569 | 3,236 | 4176 / 62 |
| `B19_N101_dt0.125` (N101_base) | 71,403 (71,334–71,489; n = 4) | 0,2587 | 3,332 | 5415 / 505 |
| `L1O_noPRS_N101_T500` (N101_noPRS) | 71,430 (71,358–71,545; n = 4) | 0,2588 | 3,338 | 5579 / 563 |

As diferenças de período (≤ 0,09 s) e de amplitude estão dentro da dispersão entre ciclos da
própria linha de base em Δt = 0,125 s (±0,1 s). Na R18 a opção era necessária na 1ª reabertura
(fixtures `FXP_A`/`FXP_B`) **antes** de existir a frente rastreada do riser; com a frente, deixou de
ser. **Conclusão: `PRESSURE` é redundante na linha de base atual em N51 e N101; não foi retirada**
(a linha de base está congelada e N201/N401 não foram auditadas — NOT_VERIFIED).

Resíduo gasoso por nível de U2 (r19c; resíduo do passo que cumpriu `tol_res`, relativo ao conteúdo
de gás da própria célula e em massa absoluta):

| U2 da célula (kg/m³) | `DIAG19C_N51_RH`: células·passo; resíduo relativo máx.; resíduo absoluto máx. (kg) | `L1O_noPRS_N51_T500`: células·passo; resíduo relativo máx.; resíduo absoluto máx. (kg) | `L1O_noPRS_N101_T500`: células·passo; resíduo relativo máx.; resíduo absoluto máx. (kg) |
|---|---|---|---|
| ≥ 10⁻⁴ | 92410; 7,4·10^-11; 3,2·10^-15 | 304069; 9,7·10^-11; 1,7·10^-13 | 810282; 1,1·10^-10; 1,4·10^-13 |
| 10⁻⁷ – 10⁻⁴ | 2262; 2,1·10^-10; 6,8·10^-19 | 11324; 6,7·10^-10; 4,4·10^-17 | 24783; 4,3·10^-10; 6,2·10^-19 |
| 10⁻¹⁰ – 10⁻⁷ | 1709; 9,0·10^-8; 5,6·10^-20 | 9550; 9,7·10^-8; 7,4·10^-20 | 19301; 1,7·10^-7; 2,5·10^-20 |
| 10⁻¹³ – 10⁻¹⁰ | 1432; 3,2·10^-3; 3,4·10^-19 | 8549; 3,3·10^-3; 5,1·10^-19 | 16609; 2,0·10^-4; 2,9·10^-20 |
| 10⁻¹⁶ – 10⁻¹³ | 1234; 2,1·10^-2; 2,6·10^-20 | 7884; 4,1·10^0; 4,1·10^-19 | 15574; 1,6·10^0; 7,4·10^-20 |
| 10⁻²⁰ – 10⁻¹⁶ | 10479; 7,6·10^2; 3,4·10^-19 | 79596; 7,6·10^2; 5,1·10^-19 | 246373; 5,6·10^1; 4,3·10^-20 |
| 10⁻³⁰ – 10⁻²⁰ | 287; 7,6·10^2; 1,8·10^-23 | 2034; 1,9·10^12; 1,7·10^-19 | 7661; 2,5·10^2; 1,6·10^-22 |
| < 10⁻³⁰ | 16; 1,2·10^15; 4,3·10^-20 | 17; 7,0·10^25; 5,6·10^-21 | 4; 1,2·10^26; 5,4·10^-26 |

Leitura, sem mascarar: o balanço local de gás é satisfeito a ≤ 7·10⁻¹⁰ relativo para U2 ≥ 10⁻⁷
kg/m³, a ≤ 2·10⁻⁷ até 10⁻¹⁰, a ≤ 0,3 % até 10⁻¹³; **abaixo de 10⁻¹³ kg/m³ o resíduo relativo chega a
ordem 1 e, abaixo de 10⁻¹⁶, a centenas ou mais**: o conteúdo de gás dessas células não é determinado
pelas equações (é um número positivo arbitrário mantido pela atualização multiplicativa). O erro
absoluto por célula e passo é ≤ 5·10⁻¹⁹ kg em todas as faixas evanescentes.

Demais indicadores por corrida da campanha:

| Corrida | Massa gasosa mínima numa célula (kg/m³) | Resíduo gasoso absoluto em células evanescentes: máx. por passo / soma (kg) | Atualizações exponenciais | Jacobianos de contorno unilaterais | Palpites alternativos da frente |
|---|---|---|---|---|---|
| `REP_N51_HEAD_RH` | 6,9·10^-112 | 5,6·10^-18 / 1,3·10^-16 | 2166831 | 5352 | 0 |
| `B19_N51_dt0.0625` | 6,9·10^-7 | 1,3·10^-19 / 3,2·10^-19 | 149436 | 0 | 0 |
| `B19_N51_dt0.03125` | 2,0·10^-150 | 4,7·10^-18 / 1,0·10^-15 | 2699912 | 16062 | 0 |
| `B19_N101_dt0.125` | 3,0·10^-88 | 2,7·10^-18 / 1,7·10^-16 | 8014572 | 10029 | 0 |
| `B19_N101_dt0.0625` | 8,3·10^-68 | 3,3·10^-18 / 3,9·10^-16 | 6523625 | 12328 | 0 |
| `B19_N101_dt0.03125` | 2,4·10^-82 | 1,0·10^-17 / 2,0·10^-15 | 6160167 | 19187 | 0 |
| `B19_N201_dt0.125` | 2,3·10^-83 | 2,6·10^-18 / 2,5·10^-16 | 29262974 | 21114 | 0 |
| `B19_N201_dt0.0625` | 1,1·10^-73 | 8,2·10^-18 / 2,8·10^-16 | 26973195 | 22435 | 0 |
| `B19_N201_dt0.03125` | 8,7·10^-50 | 3,0·10^-18 / 3,2·10^-16 | 22133714 | 26885 | 0 |
| `B19_N401_dt0.125` | 2,6·10^-48 | 3,6·10^-18 / 3,0·10^-16 | 80458164 | 34351 | 0 |

A massa gasosa mínima chega a 10⁻¹⁵⁰ kg/m³: o decaimento geométrico permitido pela Propriedade 2
(fator 1/(1+ν) por passo) não tem piso. Não houve subfluxo a zero nas corridas, mas **o risco de
subfluxo em corridas mais longas ou malhas mais finas não está excluído** (NOT_VERIFIED).

Jacobianos analítico × numérico × alta precisão nos fixtures de 61,29 s e U2 ≈ 10⁻²⁶: **NOT_VERIFIED**.
O verificador existente (`PRIMS_JACOBIAN_CHECK_OUT`) parte de um arquivo de estado, e os estados
desses fixtures têm frente ativa, cujo estado não é reiniciável (§2.2). O que foi feito no nível de
face está em §2.4 (linha gasosa do fluxo limitado). O Jacobiano de contorno `FORWARD` é ele próprio
um estêncil de diferenças unilateral, usado só para U2 < 10⁻¹²; para U2 maior o código é o mesmo da
opção `CENTERED`.

### 2.6 P0.6 — Rankine–Hugoniot, remapeamento e GCL

**Frente do oleoduto (acumulação).** Três resíduos de salto medidos de forma independente em todos
os passos com frente:

| Corrida | RH líquido máx. (kg m⁻² s⁻¹) | RH gás máx. | RH momento máx. (Pa) | Remapeamentos | Frentes: formadas / cruz. montante / cruz. jusante / extintas | Frente do riser: criadas / cruz. acima / cruz. abaixo | Violações de Lax |
|---|---|---|---|---|---|---|---|
| `REP_N51_HEAD_RH` | 2,4·10^-13 | 0 | 4,9·10^-7 | 327 | 7 / 14 / 13 / 6 | 6 / 300 / 0 | 0 |
| `B19_N101_dt0.125` | 2,3·10^-13 | 0 | 4,9·10^-7 | 766 | 8 / 35 / 31 / 7 | 7 / 700 / 0 | 0 |
| `B19_N201_dt0.03125` | 2,4·10^-13 | 0 | 4,9·10^-7 | 1552 | 8 / 82 / 70 / 7 | 7 / 1400 / 0 | 0 |
| `B19_N401_dt0.125` | 2,6·10^-13 | 0 | 4,9·10^-7 | 2608 | 6 / 117 / 117 / 6 | 6 / 2374 / 0 | 0 |
| `L1O_noPRS_N101_T500` | 2,3·10^-13 | 0 | 4,9·10^-7 | 766 | 8 / 35 / 31 / 7 | 7 / 700 / 0 | 0 |

O resíduo de gás é exatamente zero (ṡ = u_g do lado estratificado e lado líquido sem gás: o fluxo
relativo F − ṡU de gás é nulo dos dois lados, sem impor fluxo absoluto nulo). Com
`front_momentum_jump='RANKINE_HUGONIOT'` o resíduo de momento cai de 540 Pa (`REP_N51_HEAD`, pressão
única) para ≈ 5·10⁻⁷ Pa.

**Remapeamento e balanços globais** (binário r19c):

| Corrida (binário r19c) | Resíduo de momento do passo convergido: oleoduto / riser (Pa) | total (Pa) | Defeito de conservação dos remapeamentos (adim.: líquido, gás, momento) | Massa gasosa mínima numa célula (kg/m³) |
|---|---|---|---|---|
| `DIAG19C_N51_RH` | 1,8·10^-7 / 1,8·10^-7 | 6,2·10^-9 | 3,5·10^-16; 6,0·10^-19; 7,1·10^-16 | 1,7·10^-46 |
| `L1O_noPRS_N51_T500` | 2,3·10^-7 / 2,3·10^-7 | 2,3·10^-8 | 3,5·10^-16; 6,0·10^-19; 7,1·10^-16 | 7,6·10^-59 |
| `L1O_noPRS_N101_T500` | 2,5·10^-7 / 2,4·10^-7 | 1,9·10^-8 | 1,8·10^-15; 4,6·10^-18; 9,2·10^-16 | 5,2·10^-49 |

O "razão de momento" (`momentum_ledger.csv`) é recalculado **depois** da atualização das frentes, com
a reconstrução já atualizada; por isso mostra valores grandes que não são defeitos de conservação:

| Corrida | Estado das frentes no passo | Passos | \|R3_oleoduto\| máx. (Pa) | \|R3_oleoduto + R3_riser\| máx. (Pa) |
|---|---|---|---|---|
| `REP_N51_HEAD_RH` | sem frente | 786 | 5,1·10^-8 | 7,3·10^-9 |
| `REP_N51_HEAD_RH` | sem frente — passo com evento | 6 | 8,4·10^-9 | 1,7·10^-8 |
| `REP_N51_HEAD_RH` | frente no riser | 224 | 2,6·10^-1 | 2,9·10^-7 |
| `REP_N51_HEAD_RH` | frente no riser — passo com evento | 306 | 1,7·10^3 | 2,1·10^2 |
| `REP_N51_HEAD_RH` | frente no oleoduto | 2809 | 5,4·10^1 | 3,4·10^-2 |
| `REP_N51_HEAD_RH` | frente no oleoduto — passo com evento | 34 | 3,9·10^3 | 2,3·10^0 |
| `B19_N101_dt0.125` | sem frente | 744 | 1,8·10^-7 | 1,1·10^-8 |
| `B19_N101_dt0.125` | sem frente — passo com evento | 7 | 1,1·10^-8 | 1,6·10^-8 |
| `B19_N101_dt0.125` | frente no riser | 101 | 2,8·10^-1 | 3,4·10^-7 |
| `B19_N101_dt0.125` | frente no riser — passo com evento | 707 | 2,2·10^3 | 1,6·10^2 |
| `B19_N101_dt0.125` | frente no oleoduto | 3782 | 5,9·10^1 | 1,1·10^-2 |
| `B19_N101_dt0.125` | frente no oleoduto — passo com evento | 74 | 8,7·10^3 | 6,3·10^-1 |
| `B19_N201_dt0.03125` | sem frente | 2718 | 1,6·10^-7 | 8,3·10^-8 |
| `B19_N201_dt0.03125` | sem frente — passo com evento | 7 | 8,2·10^-9 | 1,7·10^-9 |
| `B19_N201_dt0.03125` | frente no riser | 1001 | 2,8·10^-1 | 7,3·10^-8 |
| `B19_N201_dt0.03125` | frente no riser — passo com evento | 1407 | 1,7·10^3 | 8,4·10^1 |
| `B19_N201_dt0.03125` | frente no oleoduto | 11373 | 1,7·10^1 | 1,8·10^-3 |
| `B19_N201_dt0.03125` | frente no oleoduto — passo com evento | 160 | 4,0·10^3 | 1,5·10^-1 |

Sem frente, o resíduo é ≤ 2·10⁻⁷ Pa. Com frente, |R3_oleoduto| chega a dezenas de Pa mas a soma
oleoduto + riser fica ≤ 0,03 Pa (a partição na face de junção muda com a reconstrução atualizada, o
total não); em passos com evento a soma chega a ≈ 200 Pa porque a topologia mudou entre o passo
resolvido e a reavaliação. O resíduo do **passo convergido**, com a reconstrução que o passo usou,
é ≤ 2,5·10⁻⁷ Pa por trecho e ≤ 2,3·10⁻⁸ Pa no total (tabela anterior). O razão pós-atualização
continua sendo escrito por compatibilidade bit a bit; deve ser lido com esta ressalva.

**GCL.** Os volumes de controle são fixos; a frente vive dentro de uma célula. As frações φ e 1 − φ
são variáveis de reconstrução obtidas algebricamente das médias conservadas a cada avaliação
(U = (1−φ)U_S + φU_L); não há equação de evolução de volume nem face móvel. A lei de conservação
geométrica é satisfeita identicamente; o único movimento de malha é o relabeling dos cruzamentos,
com o defeito medido acima.

**Frente de penetração no riser.** Qualificada por estados espaciais, não por um salto temporal:

| Corrida | Instantâneos com frente | α abaixo da frente (mín–máx) | α acima (percentil 95 / máx.) | \|α_B − α abaixo\| máx. | Velocidade da frente (m/s) | \|s − u_g abaixo\| média / p95 / máx. (m/s) |
|---|---|---|---|---|---|---|
| `REP_N51_HEAD_RH` | 99 | 0,0495–0,0754 | 5,8·10^-19 / 1,0·10^-18 | 6,2·10^-17 | 1,06–1,45 | 0,0087 / 0,0220 / 0,0233 |
| `B19_N101_dt0.125` | 126 | 0,0021–0,0587 | 1,6·10^-4 / 5,6·10^-4 | 6,9·10^-17 | 0,99–1,44 | 0,0033 / 0,0122 / 0,0327 |
| `B19_N201_dt0.03125` | 136 | 0,0115–0,0697 | 9,2·10^-10 / 2,9·10^-8 | 5,6·10^-17 | 1,00–1,44 | 0,0020 / 0,0055 / 0,0066 |
| `B19_N401_dt0.125` | 122 | 0,0078–0,1000 | 2,7·10^-10 / 1,2·10^-8 | 5,6·10^-17 | 1,00–1,48 | 0,0006 / 0,0027 / 0,0036 |
| `L1O_noPRS_N101_T500` | 127 | 0,0021–0,0629 | 1,2·10^-4 / 5,8·10^-4 | 2,8·10^-17 | 0,98–1,44 | 0,0033 / 0,0122 / 0,0329 |

Acima da célula da frente o vazio é nulo ou residual (≤ 10⁻⁸ em N201 e N401; até 6·10⁻⁴ em N101,
nos instantâneos do primeiro transitório); abaixo há a mistura com α_B (igual ao vazio da célula
abaixo no nível de arredondamento); a célula da frente é o único valor intermediário (figura
`ss1_cycle_N51_profiles.png`: salto de 0,05–0,08 preservado ao longo dos 12,5 m do riser, seguido de
uma rampa suave). A velocidade da frente coincide com u_g da célula abaixo, e a diferença média cai
com a malha (0,009 → 0,003 → 0,002 → 0,0006 m/s de N51 a N401): é a velocidade de um contato.

Por que é um contato e por que a cauda é uma rampa. Para Bendiksen, u_g = C_d(θ)·j + U_d(θ) depende
só de j no ramo de baixo Froude; j é contínuo através da frente; logo u_g é o mesmo dos dois lados e
a frente viaja com a velocidade característica do campo de vazio dos dois lados. Um salto temporal
de α na junção é transportado como salto espacial do mesmo tamanho; uma variação temporal gradual
(o traço de α do riser na junção cai de 0,23 a 0 antes do selo) é transportada como rampa. Não há
mecanismo de compressão ou rarefação no campo, exceto a compressibilidade abaixo.

**Verificação de ∇_U λ₂·r₂ no sistema real** (`void_wave_ef104.f90`, fechamento Bendiksen, líquido
compressível, gás ideal; 90 estados: θ = 0,04; 0,6; 1,3 rad, p = 1,5 e 3 bar, α de 0,02 a 0,7,
u_l = 0,4; 1,2 e −0,5 m/s):

| Velocidade do som do líquido | \|λ₂ − u_g\| (m/s) | Razão (λ₂ − u_g)/Eq. (104) de Evje & Flåtten | \|N₂\| = \|d ln λ₂/d ln α\| máx. |
|---|---|---|---|
| 1498 m/s (real) | 1,7·10⁻¹⁰ a 3,1·10⁻⁶ | 1,0000 a 1,0068 (mediana 1,0004) | 4,9·10⁻⁶ |
| ×10 | 1,7·10⁻¹² a 3,1·10⁻⁸ | 0,9960 a 1,0068 | 4,9·10⁻⁸ |
| ×100 | 1,6·10⁻¹⁴ a 3,1·10⁻¹⁰ | 0,84 a 1,11 (arredondamento) | 9,5·10⁻⁹ |

Eq. (104): λ_m = v_g − K α_g α_l (∂ρ_l/∂p)(v_g − v_l)³ + O(ε⁵), com K = C_d do ramo de Bendiksen e
∂ρ_l/∂p = 1/c_l². O desvio medido escala exatamente com 1/c_l² (razão 99,9–100,4 ao multiplicar c_l
por 10). Conclusão: **com a EOS real o campo de vazio não é linearmente degenerado; o desvio é o
previsto por Evje & Flåtten para líquido compressível, é de ordem 10⁻⁶ m/s e a degenerescência linear
só é recuperada no limite incompressível.** A degenerescência não foi extrapolada: foi medida.
Flåtten & Munkejord (2006) não tratam positividade; o seu Jacobiano (linha de gás → (v_g, 0, 0)
quando m_g → 0) é o limite que o extremo upwind do limitador reproduz.

**Itens não cobertos.**

- Recessão da frente do riser: 0 cruzamentos para baixo em todas as corridas; coberta só pelo teste
  unitário de reconstrução (`test_front_subcell`, seção 8) — **NOT_VERIFIED em corrida**.
- Resíduo de Rankine–Hugoniot da frente do riser em corrida: não há diagnóstico em `riser_front.csv`
  (a reconstrução usa sempre o salto completo; verificada no teste unitário) — **NOT_VERIFIED em corrida**.
- **Falha `B19_N51_dt0.0625` (status 6200, `FRONT_RANGE`, 36,47 s).** No transitório inicial forma-se
  uma frente de gás fraca (α_B = 0,0028). Perto do topo do riser (células 46–49 de 51) a fração de
  líquido da célula da frente passa de 0,24 a −1,17 em três passos de 2·10⁻³ a 9·10⁻⁵ s, cruzando
  uma célula por passo: não é transporte (seriam ≈ 2500 m/s), é a sensibilidade φ = 1 − w/α_B a
  variações de vazio por compressibilidade quando α_B é minúsculo. A reconstrução saiu da faixa
  admissível e a corrida parou, sem recorte. Reduzir Δt não resolve. O mesmo transitório passa em
  N51/Δt 0,03125, N101, N201 e N401; em N51/Δt 0,125 ele nem ocorre (o primeiro selo é em 51,5 s).
  Lacuna de robustez aberta: frentes fracas deveriam não ser rastreadas ou ter α_B atualizado com a
  pressão dentro do passo.

## 3. P1 — Convergência e ciclo

### Campanha

| Corrida | N | Δt máx. (s) | Δt médio (s) | t final (s) | Término | Passos aceitos / rejeitados | Ciclos completos | Estabelecidos no fim (maior sequência) | Balanço de massa máx. líq. / gás (kg) | Tempo de parede (s) |
|---|---|---|---|---|---|---|---|---|---|---|
| `REP_N51_HEAD_RH` | 51 | 0,125 | 0,1200 | 500,0 | COMPLETED (0) | 4165 / 69 | 6 | 3 (3) | 1,8·10^-11 / 4,2·10^-15 | 828 |
| `B19_N51_dt0.0625` | 51 | 0,0625 | 0,0602 | 36,5 | FRONT_RANGE (6200) | 606 / 24 | 0 | 0 (0) | 3,5·10^-13 / 2,8·10^-14 | 227 |
| `B19_N51_dt0.03125` | 51 | 0,03125 | 0,0312 | 500,0 | COMPLETED (0) | 16015 / 0 | 7 | 4 (4) | 1,4·10^-10 / 7,7·10^-13 | 2057 |
| `B19_N101_dt0.125` | 101 | 0,125 | 0,0923 | 500,0 | COMPLETED (0) | 5415 / 505 | 7 | 4 (4) | 5,5·10^-12 / 1,8·10^-15 | 2467 |
| `B19_N101_dt0.0625` | 101 | 0,0625 | 0,0602 | 500,0 | COMPLETED (0) | 8308 / 172 | 7 | 4 (4) | 4,9·10^-11 / 2,6·10^-14 | 1508 |
| `B19_N101_dt0.03125` | 101 | 0,03125 | 0,0312 | 500,0 | COMPLETED (0) | 16016 / 1 | 7 | 4 (4) | 1,4·10^-10 / 2,5·10^-13 | 3390 |
| `B19_N201_dt0.125` | 201 | 0,125 | 0,0583 | 500,0 | COMPLETED (0) | 8582 / 1412 | 7 | 1 (1) | 4,0·10^-12 / 2,0·10^-15 | 4685 |
| `B19_N201_dt0.0625` | 201 | 0,0625 | 0,0476 | 500,0 | COMPLETED (0) | 10503 / 1192 | 7 | 4 (4) | 1,3·10^-11 / 1,3·10^-14 | 3794 |
| `B19_N201_dt0.03125` | 201 | 0,03125 | 0,0300 | 500,0 | COMPLETED (0) | 16666 / 436 | 7 | 4 (4) | 1,3·10^-10 / 1,4·10^-13 | 2639 |
| `B19_N401_dt0.125` | 401 | 0,125 | 0,0335 | 400,0 | COMPLETED (0) | 11943 / 2406 | 5 | 2 (2) | 4,5·10^-12 / 2,5·10^-15 | 6818 |

"Δt médio" = tempo simulado / passos aceitos. Nas malhas finas com Δt máx. = 0,125 s o passo efetivo
é bem menor que o máximo por causa das rejeições: **"mesmo Δt máx." não é "mesmo Δt"**, e as
comparações entre malhas da R18 em Δt máx. = 0,125 s misturavam erro espacial e temporal.

| Corrida | Base do resumo | Período T (s) | Δp entrada (bar) | Δp fim do oleoduto (bar) | Δp base do riser (bar) | x máx. (m) | α máx. no riser | Fr_j máx. no riser |
|---|---|---|---|---|---|---|---|---|
| `REP_N51_HEAD_RH` | ciclos estabelecidos | 71,00 (70,97–71,04; n = 3) | 0,257 | 0,262 | 0,259 | 3,242 | 0,322 | 1,40 |
| `B19_N51_dt0.03125` | ciclos estabelecidos | 72,03 (72,00–72,06; n = 4) | 0,262 | 0,267 | 0,265 | 3,353 | 0,327 | 1,41 |
| `B19_N101_dt0.125` | ciclos estabelecidos | 71,40 (71,33–71,49; n = 4) | 0,259 | 0,265 | 0,262 | 3,332 | 0,326 | 1,40 |
| `B19_N101_dt0.0625` | ciclos estabelecidos | 72,09 (72,06–72,10; n = 4) | 0,262 | 0,269 | 0,266 | 3,399 | 0,329 | 1,41 |
| `B19_N101_dt0.03125` | ciclos estabelecidos | 72,45 (72,44–72,47; n = 4) | 0,263 | 0,270 | 0,268 | 3,441 | 0,331 | 1,41 |
| `B19_N201_dt0.125` | ciclos estabelecidos | 72,27 (72,27–72,27; n = 1) | 0,262 | 0,270 | 0,267 | 3,446 | 0,333 | 1,42 |
| `B19_N201_dt0.0625` | ciclos estabelecidos | 72,37 (72,35–72,40; n = 4) | 0,263 | 0,271 | 0,268 | 3,460 | 0,332 | 1,41 |
| `B19_N201_dt0.03125` | ciclos estabelecidos | 72,69 (72,68–72,70; n = 4) | 0,265 | 0,273 | 0,270 | 3,495 | 0,333 | 1,41 |
| `B19_N401_dt0.125` | ciclos estabelecidos | 72,34 (72,34–72,34; n = 2) | 0,265 | 0,272 | 0,269 | 3,486 | 0,333 | 1,41 |

Espaçamentos reais: N51 Δs = 1,1255 m (oleoduto) e 0,2460 m (riser); N101 0,5683 e 0,1242 m; N201
0,2856 e 0,0624 m; N401 0,1431 e 0,0313 m.

### 3.1 P1.1 — Refinamento temporal

| Grandeza | Série | Δt máx. (s) | Valores | Ordem / extrapolação |
|---|---|---|---|---|
| Período (s) | N = 51 | 0,125; 0,03125 [Δt médio 0,1200; 0,0312] | 70,997; 72,031 | dois níveis: sem ordem |
| Período (s) | N = 101 | 0,125; 0,0625; 0,03125 [Δt médio 0,0923; 0,0602; 0,0312] | 71,403; 72,090; 72,451 | ordem observada 0,93; Richardson 72,848; GCI do nível fino 0,69 % |
| Período (s) | N = 201 | 0,125; 0,0625; 0,03125 [Δt médio 0,0583; 0,0476; 0,0300] | 72,265; 72,368; 72,692 | ordem observada -1,65; fora de [0,5; 2,5]: sem extrapolação nem GCI |
| Δp entrada (bar) | N = 51 | 0,125; 0,03125 [Δt médio 0,1200; 0,0312] | 0,2571; 0,2619 | dois níveis: sem ordem |
| Δp entrada (bar) | N = 101 | 0,125; 0,0625; 0,03125 [Δt médio 0,0923; 0,0602; 0,0312] | 0,2587; 0,2618; 0,2633 | ordem observada 0,96; Richardson 0,2649; GCI do nível fino 0,78 % |
| Δp entrada (bar) | N = 201 | 0,125; 0,0625; 0,03125 [Δt médio 0,0583; 0,0476; 0,0300] | 0,2621; 0,2634; 0,2653 | ordem observada -0,49; fora de [0,5; 2,5]: sem extrapolação nem GCI |
| x máx. (m) | N = 51 | 0,125; 0,03125 [Δt médio 0,1200; 0,0312] | 3,242; 3,353 | dois níveis: sem ordem |
| x máx. (m) | N = 101 | 0,125; 0,0625; 0,03125 [Δt médio 0,0923; 0,0602; 0,0312] | 3,332; 3,399; 3,441 | ordem observada 0,65; Richardson 3,515; GCI do nível fino 2,68 % |
| x máx. (m) | N = 201 | 0,125; 0,0625; 0,03125 [Δt médio 0,0583; 0,0476; 0,0300] | 3,446; 3,460; 3,495 | ordem observada -1,29; fora de [0,5; 2,5]: sem extrapolação nem GCI |

- N101 é a única série com três níveis monótonos: ordem observada ≈ 0,9 (Euler implícito),
  extrapolação ≈ 72,85 s. Ressalva: a razão dos passos **efetivos** não é 2 (ver Δt médio); a
  extrapolação é indicativa.
- N201: diferenças não monótonas no período (o nível Δt máx. 0,125 tem passo efetivo 0,058 s e um
  único ciclo estabelecido). Sem ordem, sem extrapolação.
- N51: dois níveis válidos; o nível intermediário falhou (§2.6).
- N401: um nível. A expansão pedida de N401 em Δt não foi feita (custo: 6800 s de parede para 400 s).

### 3.2 P1.2 — Refinamento espacial

| Grandeza | Série | N | Valores | Ordem / extrapolação |
|---|---|---|---|---|
| Período (s) | Δt máx. 0.03125 | 51; 101; 201 | 72,031; 72,451; 72,692 | ordem observada 0,81; Richardson 73,017; GCI do nível fino 0,56 % |
| Período (s) | Δt máx. 0.0625 | 101; 201 | 72,090; 72,368 | dois níveis: sem ordem |
| Período (s) | Δt máx. 0.125 | 51; 101; 201; 401 | 70,997; 71,403; 72,265; 72,339 | ordem observada 3,57; fora de [0,5; 2,5]: sem extrapolação nem GCI |
| Δp entrada (bar) | Δt máx. 0.03125 | 51; 101; 201 | 0,2619; 0,2633; 0,2653 | ordem observada -0,51; fora de [0,5; 2,5]: sem extrapolação nem GCI |
| Δp entrada (bar) | Δt máx. 0.0625 | 101; 201 | 0,2618; 0,2634 | dois níveis: sem ordem |
| Δp entrada (bar) | Δt máx. 0.125 | 51; 101; 201; 401 | 0,2571; 0,2587; 0,2621; 0,2646 | ordem observada 0,43; fora de [0,5; 2,5]: sem extrapolação nem GCI |
| x máx. (m) | Δt máx. 0.03125 | 51; 101; 201 | 3,353; 3,441; 3,495 | ordem observada 0,73; Richardson 3,577; GCI do nível fino 2,93 % |
| x máx. (m) | Δt máx. 0.0625 | 101; 201 | 3,399; 3,460 | dois níveis: sem ordem |
| x máx. (m) | Δt máx. 0.125 | 51; 101; 201; 401 | 3,242; 3,332; 3,446; 3,486 | ordem observada 1,53; Richardson 3,507; GCI do nível fino 0,76 % |

Em Δt máx. = 0,03125 s (o nível com menos rejeições) os três níveis N51/N101/N201 são monótonos, com
razão de refinamento 1,98–1,99: a ordem observada e a extrapolação da tabela valem sob a hipótese de
regime assintótico **naquele Δt**; o erro temporal remanescente em Δt = 0,03125 s (≈ +0,4 s pela
tendência de N101) não está incluído, e dois dos três níveis (N51 e N101) têm a anomalia da frente
retida na última célula descrita em §3.4. Em Δt máx. = 0,125 s os incrementos não são comparáveis (passo
efetivo diferente por malha). **A convergência conjunta espaço–tempo do período não está
demonstrada**; o que os dados mostram é um período que cresce monotonamente com os dois
refinamentos, de ≈ 71,0 s para ≈ 72,7 s, com extrapolação espacial ≈ 73,0 s e tendência temporal
adicional de alguns décimos de segundo.

### 3.3 P1.3 — Ciclo-limite

Critérios fixados antes da análise (no cabeçalho de `r19_cycle_qualification.py`): o ciclo k é
**estabelecido** quando, contra o ciclo k−1, |ΔT| ≤ 0,5 % T, |ΔΔp_entrada| ≤ 0,5 %, |Δx_máx| ≤ 1 % e
o retorno de Poincaré d_k ≤ 5·10⁻³, com d_k = máx_i |X_i(t_{k+1}) − X_i(t_k)|/amplitude(X_i) e
X = (M_l e M_g do oleoduto, M_l e M_g do riser, pressão de entrada) no passo aceito de cada selo.
O ciclo-limite é **qualificado** com ≥ 5 ciclos estabelecidos consecutivos no fim da corrida.

Corridas longas em Δt máx. = 0,125 s (r19b):

| Corrida | Ciclos completos | Estabelecidos no fim | Maior sequência | Ciclo-limite (≥ 5) | T_k (s); * = estabelecido | Retorno de Poincaré d_k |
|---|---|---|---|---|---|---|
| `B19_N51_dt0.125_T1000` | 13 | 0 | 4 | não qualificado | 63,83 70,87 70,87 71,04* 70,98* 70,97* 70,83 71,03 70,86* 70,85* 70,90* 70,88* 71,02 | 1,3·10^-1 1,1·10^-3 5,7·10^-3 3,9·10^-3 3,2·10^-4 2,2·10^-3 5,6·10^-3 5,3·10^-3 3,4·10^-4 1,1·10^-3 4,6·10^-4 4,8·10^-3 5,8·10^-3 |
| `B19_N101_dt0.125_T1000` | 14 | 11 | 11 | **QUALIFICADO** | 26,67 65,76 71,40 71,35* 71,44* 71,49* 71,33* 71,48* 71,47* 71,40* 71,37* 71,37* 71,37* 71,36* | 7,3·10^-1 1,1·10^-1 9,5·10^-4 2,1·10^-3 7,2·10^-4 3,3·10^-3 3,6·10^-3 1,4·10^-3 1,5·10^-3 5,6·10^-4 7,7·10^-4 8,7·10^-4 5,7·10^-4 3,3·10^-4 |

Corridas longas em Δt máx. = 0,03125 s (r19b):

| Corrida | Ciclos completos | Estabelecidos no fim | Maior sequência | Ciclo-limite (≥ 5) | T_k (s); * = estabelecido | Retorno de Poincaré d_k |
|---|---|---|---|---|---|---|
| `B19_N51_dt0.03125_T800` | 11 | 8 | 8 | **QUALIFICADO** | 27,00 66,47 72,00 72,00* 72,06* 72,03* 72,03* 72,03* 72,03* 72,03* 72,03* | 7,3·10^-1 1,0·10^-1 3,6·10^-4 9,7·10^-4 2,2·10^-3 6,5·10^-5 2,1·10^-6 4,5·10^-7 9,7·10^-8 2,1·10^-8 4,6·10^-9 |
| `B19_N101_dt0.03125_T800` | 11 | 8 | 8 | **QUALIFICADO** | 27,78 67,78 72,47 72,44* 72,47* 72,44* 72,46* 72,47* 72,47* 72,44* 72,46* | 7,3·10^-1 8,7·10^-2 1,2·10^-3 8,3·10^-4 7,6·10^-4 7,7·10^-4 4,2·10^-4 5,8·10^-4 6,4·10^-4 7,8·10^-4 4,2·10^-4 |
| `B19_N201_dt0.03125_T800` | 11 | 8 | 8 | **QUALIFICADO** | 28,11 68,24 72,69 72,70* 72,68* 72,69* 72,70* 72,70* 72,67* 72,70* 72,69* | 7,3·10^-1 8,2·10^-2 1,3·10^-4 1,2·10^-3 1,0·10^-3 6,3·10^-4 1,4·10^-4 5,7·10^-4 1,3·10^-3 6,4·10^-4 2,5·10^-4 |

| Corrida | T (s) | Δp entrada (bar) | x máx. (m) | Formação / produção / penetração / blowdown (s) |
|---|---|---|---|---|
| `B19_N51_dt0.03125_T800` | 72,031 (72,000–72,062; n = 8) | 0,2619 | 3,353 | 16,34 / 37,16 / — / — |
| `B19_N101_dt0.03125_T800` | 72,455 (72,437–72,469; n = 8) | 0,2633 | 3,442 | 15,53 / 38,26 / — / — |
| `B19_N201_dt0.03125_T800` | 72,691 (72,670–72,704; n = 8) | 0,2653 | 3,495 | 15,04 / 38,90 / 10,56 / 8,19 |

- Δt máx. 0,03125 s: N51, N101 e N201 **qualificados**, com 8 ciclos estabelecidos consecutivos
  cada. Em N51 (corrida sem rejeições) o retorno de Poincaré cai geometricamente de 2·10⁻⁶ a
  5·10⁻⁹: a órbita periódica é atratora, com fator de contração ≈ 0,2 por ciclo. Em N101 e N201 o
  retorno fica em 10⁻⁴–10⁻³ (rejeições ocasionais perturbam o instante dos eventos).
- Os períodos das corridas de 800 s confirmam os das de 500 s (72,03; 72,45; 72,69 s).
- N101/Δt 0,125: qualificado.
- N401/Δt 0,125: 2 ciclos estabelecidos em 400 s — **NOT_VERIFIED** por duração, não por falha.
- N51/Δt 0,125: **não qualificado** pelo critério — a maior sequência tem 4 ciclos; o retorno de
  Poincaré oscila em torno do limite (3·10⁻⁴ a 5,8·10⁻³) e o período tem dispersão de ±0,1 s, da
  ordem de Δt (os eventos são detectados em passos aceitos). O critério foi mantido; não foi
  afrouxado depois de ver os dados.
- As variáveis de subcélula (φ, α_S, α_B) não entram em X: no instante do selo a frente do oleoduto
  acabou de ser criada (φ = 0) e a do riser não existe; o estado no selo é dado pelas médias.

### 3.4 P1.4 — Decomposição do ciclo e discrepâncias

| Corrida | Formação (s) | Produção (s) | Penetração (s) | Blowdown (s) | Soma (s) | ṁ_g máx. na saída (kg/s) |
|---|---|---|---|---|---|---|
| `REP_N51_HEAD_RH` | 16,69 | 35,85 | 11,03 | 7,43 | 71,00 | 1,2·10^-3 |
| `B19_N101_dt0.125` | 15,82 | 37,02 | 10,45 | 8,11 | 71,40 | 1,2·10^-3 |
| `B19_N101_dt0.0625` | 15,68 | 37,79 | 10,70 | 7,92 | 72,09 | 1,2·10^-3 |
| `B19_N201_dt0.125` | 15,20 | 38,43 | 10,65 | 7,99 | 72,27 | 1,2·10^-3 |
| `B19_N201_dt0.0625` | 15,14 | 38,52 | 10,40 | 8,30 | 72,37 | 1,2·10^-3 |
| `B19_N201_dt0.03125` | 15,04 | 38,90 | 10,56 | 8,19 | 72,69 | 1,2·10^-3 |
| `B19_N401_dt0.125` | 14,76 | 38,88 | 11,05 | 7,65 | 72,34 | 1,2·10^-3 |

Definições operacionais (cabeçalho da ferramenta): formação = do selo até o inventário de líquido do
riser atingir 99,5 % da sua faixa no ciclo; produção = até a frente do oleoduto voltar à junção;
penetração = até a frente de gás sair pelo topo; blowdown = até o selo seguinte.

**Anomalia registrada.** Em `B19_N51_dt0.03125` e `B19_N101_dt0.03125` (as duas corridas com passo
praticamente constante: 0 e 1 rejeições) a frente de gás chega à última célula do riser em ≈ 10 s,
como nas demais, mas **permanece rastreada nessa célula por mais ≈ 10 s**, com fração líquida de
0,4–2 %, até depois do selo seguinte (+1,7 a +1,9 s); nas outras corridas ela sai em 0,2–1,0 s. A
definição de "penetração" não se aplica a essas duas corridas e elas não aparecem na tabela. A
média da célula é a grandeza conservada e não é alterada; o que muda é o estado reconstruído nas
faces da última célula durante o blowdown. O efeito sobre o período **não foi isolado
(NOT_VERIFIED)**; o incremento de período de Δt 0,0625 → 0,03125 é semelhante com (N101: +0,36 s) e
sem (N201: +0,32 s) a anomalia.

Comparação com as referências (sem ajuste):

| Grandeza | PRIMS-F R19 (N201, Δt 0,03125) | Experimento | Modelo publicado (BBN 2010) |
|---|---|---|---|
| Período (s) | ≈ 72,7 (extrapolação espacial ≈ 73,0) | 85,6 | 80,4 |
| Amplitude de pressão (bar) | 0,265 (entrada) | 0,51 | 0,22 |
| Penetração máxima de líquido (m) | ≈ 3,50 | — | 2,92 |

Hipóteses investigadas e o que os dados dizem:

- **Refinamento**: fecha ≈ 2 dos ≈ 15 s de diferença de período. Não é a causa principal.
- **Posição do sensor**: a amplitude depende pouco de onde se mede no modelo (entrada, fim do
  oleoduto e base do riser: tabela do resumo de ciclos); não explica o fator ≈ 2 contra o experimento.
- **Limites de Bendiksen**: no riser o vazio máximo é ≈ 0,33 e o Froude da mistura máximo ≈ 1,4.
  O ciclo fica inteiro no ramo de baixo Froude (C_d = 1,05 + 0,15 sen θ); a comutação em Fr = 3,5 e a
  singularidade α = 1/K do modelo de Zuber–Findlay (α ≈ 0,83–0,95) nunca são visitadas. Um blowdown
  com vazio máximo de 0,33 é brando: o riser nunca se esvazia de líquido, o que é coerente com a
  amplitude de pressão ser metade da experimental. A causa candidata é constitutiva (escorregamento
  no riser durante o blowdown e/ou a transição de regime no oleoduto), não numérica.
- **Calibração**: nenhuma foi feita.

Estado: **EXPLORATORY**. A discrepância está caracterizada, não explicada.

### 3.5 P1.5 — Auditoria executável de Nemoto (2008)

`validation/reference/nemoto2008/` (transcrição fiel separada da versão compilável, correções
CORR-1…5 registradas, dependências ausentes e hipóteses declaradas, drivers, CSV, figuras, testes,
`Makefile`, hashes). Reprodução **parcial**: pressão e tensão superficial das figuras não constam da
tese (hipóteses: 2·10⁵ Pa e 0,0728 N/m) e o programa de teste impresso (Ap. A) não gera as figuras.

| Verificação (`tests/test_nemoto_reference.py`, 8 de 8 PASS) | Resultado |
|---|---|
| Bendiksen (Ap. B) × 24 pontos digitalizados das Figuras 6–11 | desvio máximo 0,29 m/s (incerteza de leitura 0,4–0,5) |
| Chexal com `JF = JT − JG` (CORR-2): curvas horizontais ímpares em j | \|j_g(j) + j_g(−j)\| ≤ 4,8·10⁻⁷ m/s |
| Figuras 6–8 impressas não são ímpares | \|j_g(−30)\| − j_g(+30) = 4,5; 5,8; 2,1 m/s |
| Chexal *como impresso* (`JF` nunca atribuído ⇒ 0) × 23 pontos digitalizados | rms 0,20 m/s, máx. 0,39 m/s |
| Chexal corrigido × os mesmos pontos | rms 2,35 m/s, máx. 5,68 m/s |
| PRIMS-F × Nemoto, Bendiksen, fora de 3,495 ≤ Fr ≤ 3,505 | idênticos (2760 pontos) |
| PRIMS-F × Nemoto, Chexal, nos 2495 pares que ambos avaliam | \|ΔC0\| ≤ 2,9·10⁻⁶; \|ΔVgj\| ≤ 1,2·10⁻⁵ m/s |

Achados:

1. **As curvas de Chexal publicadas nas Figuras 6–11 são consistentes com a rotina executada com
   velocidade superficial de líquido nula**, não com a correlação avaliada no par correto. É uma
   inferência forte (a assimetria horizontal não tem outra explicação no código impresso), limitada
   pelas duas hipóteses declaradas. Sobre o código de produção de Baliño, Burr & Nemoto (2010):
   **NOT_VERIFIED**.
2. `module_chexal_1992` do PRIMS-F, escrito a partir de Chexal et al. (1992), coincide com o código
   da tese onde ambos se aplicam: verificação cruzada independente.
3. Bendiksen: a única diferença é a interpolação na faixa Fr 3,495–3,505 (tese) contra a comutação em
   3,5 (PRIMS-F). O salto de u_g na comutação é 0,15(1 − sen θ)·j − 0,54√(gD)·cos θ: −0,011 m/s na
   horizontal, −0,164 m/s a 45°, zero na vertical. Irrelevante para o SS1 (Fr máx. 1,4).
4. Inversão e contracorrente: o PRIMS-F recusa escoamento horizontal com velocidade negativa (61) e
   contracorrente inclinada (61 → guarda 1071); a rotina da tese calcula sem restrição.

### 3.6 P1.6 — Chexal e contracorrente inclinada

Chexal original e a guarda 1071 foram mantidos. No estado da recusa (célula 94 de N51: θ = 73,1°,
α = 0,4296, j ≈ 0,445 m/s; p = 2,2 bar), `drivers/h_of_j.f90` resolve o fechamento em j_g para cada j
(todas as raízes) e forma m(j) = ρ_l j − (ρ_l − ρ_g) j_g, de modo que H(j) = m(j) − U3:

| | PRIMS-F `module_chexal_1992` | Rotina de Nemoto (ponderação angular irrestrita) |
|---|---|---|
| Raízes em j_g por valor de j (501 valores, −1 a 1,5 m/s) | 1 em 421; **nenhuma em 80** (j de −0,025 a 0,37 m/s: recusa 61) | 1 em 434; 2 em 52; 3 em 3; 4 em 3; **nenhuma em 9** (j de 0,325 a 0,365 m/s) |
| Pares em contracorrente (j_l < 0 < j_g) | — | 123, com j de −0,29 a 0,32 m/s |
| Soluções de m(j) = U3 | única onde avalia | 2 na maior parte da faixa, **3 ou 4** em parte dela; patamar m ≈ 0 (j_l ≈ 0) para j ≈ 0,18–0,32 m/s |

As três raízes relatadas na R15 são reproduzidas por uma implementação independente (figura
`h_of_j_fixture1071.png`). A extensão candidata — a ponderação angular da rotina de Nemoto aplicada
à contracorrente inclinada — **não tem base suficiente**: não é unívoca, tem um intervalo sem raiz e
um patamar em que a quantidade de movimento não determina a velocidade; além disso, o seu ponto fixo
em u_g não converge em 183 de 2700 pontos de baixa velocidade. Estado: **BLOCKED**. O fechamento de
Chexal não foi alterado.

## 4. P2 e P3

- **P2.1 BDF2 + SUBCELL + fluxo limitado: NOT_IMPLEMENTED.** `time_scheme='BDF2'` com a linha de base
  é recusado na leitura do deck ("junction_front=SUBCELL needs time_scheme=BE, LINE_SEARCH, no
  COUPLED/RUSANOV"; corrida `BDF2_N51_RH`). Faltam, e não foram iniciados: balanços BDF2 com
  subvolumes móveis, remapeamento do histórico nos cruzamentos e gravação/leitura do estado das
  frentes no checkpoint (o mesmo requisito do reinício de §2.2).
- **P2.2 MUSCL: NOT_IMPLEMENTED.** Não iniciado: os portões P1.1–P1.2 não fecharam.
- **P3 Validação experimental: BLOCKED.** Só a comparação com o caso 2 é reportada (§3.4). Casos
  independentes e mapas de estabilidade não foram executados; os artigos experimentais além dos já
  disponíveis não foram consultados nesta rodada (**NOT_VERIFIED**).

## 5. Visualização

`evidence/r19/fig/`: `ss1_cycle_N51.gif` (um ciclo estabelecido, 327–400 s, holdup por célula sobre a
geometria real do oleoduto e da catenária, com as duas frentes rastreadas e a pressão de entrada) e
`ss1_cycle_N201.gif` (o mesmo no nível mais fino qualificado: N201, Δt máx. 0,03125 s, 628–702 s),
cada um com `_frames.png` (seis instantes) e `_profiles.png` (perfis de vazio do riser na penetração),
`period_per_cycle.png`, `refinement_period.png`, `refinement_amplitude.png`, `refinement_xmax.png`,
`cycle_stages.png` e as figuras da referência de Nemoto. Só saídas do solver; nada é interpolado no
espaço ou no tempo; a escala vertical exagerada está indicada nas figuras. GIF em vez de MP4.

## 6. Regressões

Resumo gerado por `regr19.sh` com o binário final (`prims_f_r19_final` = r19c):

```
release rc=0
check_all rc=0
5d7cefbd5ff529b659655e87d2c3c19f299b2c55e11542ed06862393e9e26946  bin/prims_f
9db0aacde2d116177c0221006e170a08b9e918e6aae2492eeecb53b6b60a65da  bin/prims_f_check_all
make test rc=2
FAIL: 33/34 tests; summary: /home/leonardoab/Documentos/PRIMS-F-ss1-mesh-20261123/tmp/unit_tests/summary.json
python rc=0
Ran 123 tests in 0.483s

OK
deck tests rc=0
OK
preflight tests rc=0
Ran 16 tests in 1.618s  OK 
CLI total=8 failed=0
DEFAULT IDENTICAL monitor.csv
DEFAULT IDENTICAL conservation.csv
DEFAULT IDENTICAL fields.csv
DEFAULT IDENTICAL boundary_conditions.csv
DEFAULT IDENTICAL junction_transmission.csv
DEFAULT IDENTICAL momentum_ledger.csv
DEFAULT IDENTICAL checkpoint.dat
DEFAULT IDENTICAL rejected_proposals.csv
DEFAULT IDENTICAL run_status.txt (except timings)
DEFAULT IDENTICAL steps 1-12
DEFAULT IDENTICAL closure_contract (except input_file)
ASM: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
CS: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
PW: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
DELTA: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
IJU2: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
MEMO: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
NEWTONG: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
SPLIT: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
BDF2: r19 final == round-13 option run (monitor, checkpoint, junction bitwise)
PICARD: r19 final == round-13 option run (monitor bitwise)
COUPLED+SPLIT: r19 final == round-13 option run (monitor bitwise)
BENDIKSEN fixed: r19 final == round-14 run R0q_BEN_T30_MEMO (bitwise)
DYNAMIC_BURR fixture: r19 final == round-16 run FX16_BEN_DYN3 (monitor, checkpoint, junction, regime bitwise)
SUBCELL round 17: r19 final == S17H_BEN_SUB_N51 (monitor, checkpoint, junction, front bitwise)
LIMITED checkpoint: r19 final == P18D_LIM of binary r18c (monitor, checkpoint, junction, front, limiter bitwise)
unit tests rc=0
unit tests PASS 34 of 34
PASS R18_SS1_BASELINE N51 130 s: 9 solver outputs identical bit for bit
```

Leitura do resumo:

- **Comportamento padrão inalterado byte a byte** contra `R0_N51_dt0.125_T20` (inclusive
  `run_status.txt`, exceto tempos: as linhas novas só são escritas com as opções ligadas).
- Opções das rodadas 10–13 (ASM, CS, PW, DELTA, IJU2, MEMO, NEWTONG, SPLIT, BDF2, PICARD,
  COUPLED+SPLIT), Bendiksen fixo (R14), `DYNAMIC_BURR` (R16), `SUBCELL` (R17) e o ponto de controle
  `LIMITED` da R18: reproduzidos bit a bit pelo binário final.
- A linha `make test … 33/34` foi produzida **antes** do commit `b1c40c8`: o teste novo cumpria todas
  as verificações mas não imprimia o marcador `PASS` exigido pelo executor (`MISSING_PASS_MARKER`).
  Corrigido o marcador (nenhuma verificação alterada), a suíte foi reexecutada: **34 de 34**
  (linha `unit tests PASS 34 of 34`).
- Regressão da linha de base (130 s): PASS, 9 saídas idênticas.

## 7. Limitações e pendências (em ordem de prioridade)

1. Convergência conjunta espaço–tempo do período não demonstrada; N401 com um único nível de Δt.
2. Falha 6200 com frente de gás fraca (N51, Δt máx. 0,0625 s): reconstrução da frente do riser
   sensível à compressibilidade quando α_B ≈ 10⁻³.
3. Frente de gás retida na última célula do riser durante o blowdown nas corridas de passo constante
   (N51 e N101, Δt máx. 0,03125 s): efeito sobre o ciclo não isolado.
3a. Limitador: limite assintótico não satisfeito com a cota ativa; dψ/dU ausente do Jacobiano;
   contornos e face de junção fora da demonstração; risco de subfluxo da massa gasosa.
4. Balanço local de gás não resolvido abaixo de 10⁻¹³ kg/m³ (critério de convergência escalado por
   max(U2, 10⁻⁷)).
5. Reinício com frentes (bloqueia BDF2, Jacobianos em alta precisão nos fixtures e corridas longas
   em etapas).
6. `junction_seal_ijac_u2='PRESSURE'` redundante em N51/N101: auditar N201/N401 antes de retirar da
   linha de base.
7. Discrepância com o experimento (período −15 %, amplitude ≈ metade): candidata constitutiva.
8. Contracorrente inclinada com Chexal: sem fechamento unívoco.

## 8. Reprodução

```
# linha de base (qualquer deck) e regressão de 130 s
BIN=… RUNS=… DECKS=… BASE=deck.nml validation/diagnostics/ss1_mesh_20261123/baselines/run_r18_baseline.sh ID WALL_S time_dim=500.0
BIN=… validation/diagnostics/ss1_mesh_20261123/baselines/check_r18_baseline.sh OUT_DIR
# análise
python3 validation/diagnostics/ss1_mesh_20261123/r19_cycle_qualification.py OUT RUNS LABEL=RUN:N:DTMAX …
python3 validation/diagnostics/ss1_mesh_20261123/r19_front_limiter_audit.py OUT.json RUN_DIR …
python3 validation/diagnostics/ss1_mesh_20261123/r19_cycle_animation.py RUN_DIR OUT.gif T0 T1
python3 validation/diagnostics/ss1_mesh_20261123/r19_report_tables.py ANALYSIS RUNS TEMPLATE.md OUT.md
# referência de Nemoto
make -C validation/reference/nemoto2008
# testes unitários (34 programas Fortran)
PYTHONPATH=scripts python3 scripts/run_unit_tests.py
```

Evidências: `validation/diagnostics/ss1_mesh_20261123/evidence/r19/` (manifestos, `run_status.txt`,
eventos, JSON de análise, tabelas, figuras, sonda de Evje–Flåtten, relatório do teste do limitador).

## Referências consultadas

- Baliño, Burr & Nemoto (2010), *Int. J. Multiphase Flow* 36 — caso 2 da Tabela 3 (valores de
  referência herdados dos relatórios anteriores).
- Evje & Flåtten (2007), *SIAM J. Appl. Math.* 67:487–511 — texto integral lido: Eqs. (57), (60),
  (65)–(66), (86), (104), (108), (158).
- Flåtten & Munkejord (2006), *ESAIM: M2AN* 40:735–764 — texto integral lido: Eq. (45), Apêndice A.
- Nemoto (2008), trabalho PMR08 (EPUSP) — Apêndices A–C, Figuras 4 e 6–11, Tabelas 1–2.
- Chexal et al. (1992), *Prog. Nucl. Energy* 27 — por meio de `module_chexal_1992` (rodadas anteriores).

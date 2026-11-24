# PRIMS-F — Rodada 16: seleção dinâmica de fechamento e frente líquida móvel

**Data:** 24/11/2026. **Worktree/branch:** `PRIMS-F-ss1-mesh-20261123` / `implementation/ss1-mesh-muscl-countercurrent-20261123`.
**Base:** `d80998a` (fim da rodada 15). `main` (`f3717dd`) e PR #5 intocados; nenhum push ou merge.
**Binário final:** `prims_f_r16_final`, sha256 `147984da5755709db7703181ce66b49ca1a877dd9ff17d36e1808ba08dd4172b`.
**Evidência:** `validation/diagnostics/ss1_mesh_20261123/evidence/r16/` e `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r16/`.

## Resumo

A seleção dinâmica de fechamento foi implementada (`closure_selection='DYNAMIC_BURR'`, desligada por padrão) e resolve a recusa de 56,8 s. **Ela não produz intermitência severa.** Nas cinco corridas SS1 com riser Bendiksen e seleção dinâmica o selo dura no máximo 3,4 s, o gás volta a passar pela zona não estratificada e o sistema vai para um regime permanente com gás contínuo. O experimento tem SS1 com período de 85,6 s. A hipótese de trabalho da rodada 15 ("trocar o regime deixa a frente andar e abre caminho para os ciclos") fica refutada na forma em que o texto de Burr a escreve.

O que foi demonstrado:

1. **Critério de transição.** As fontes trazem três variantes, não duas. A adotada é a de Taitel e Dukler, a referência original. A divergência da rodada 15 está reproduzida e explicada por dois fatores exatos.
2. **Geometria circular.** As fórmulas do pedido conferem com a integração direta em 40 dígitos. A expressão de α(γ) impressa na versão LaTeX do documento tem um erro de argumento.
3. **Implementação.** O fechamento de cada célula do oleoduto passa a ser função do seu estado conservado. Nenhum estado é alterado numa troca. O comportamento padrão é byte-idêntico.
4. **Fixture de 56,8 s.** Com fechamento fixo: nenhum passo aceito. Com seleção dinâmica: 6 s, 70 passos, nenhuma rejeição.
5. **SS1 completo com Bendiksen.** 250 a 400 s sem parada, conservação de massa a 2e-11 kg. A zona não estratificada tem 4,50 m em N51 e 4,55 m em N101.
6. **SS1 com Chexal.** A seleção dinâmica nunca é acionada; a trajetória é igual linha a linha à do fechamento fixo e para na mesma recusa 1071.

Não executado nesta rodada: testes isolados de propagação de frente com resíduos de Rankine–Hugoniot (P0.5), curvas de Hugoniot e critério de Liu (P0.4), contracorrente inclinada (P1.3), globalização de Newton e reinício do BDF2 (P1.4), malhas N201/N401 e MP4.

## 1. P0.1 — O critério de transição

### 1.1 Versões do documento

| Arquivo | sha256 | Critério | Forma adimensional |
|---|---|---|---|
| `sistema_oleoduto_riser.pdf`, 15 páginas (Downloads) | `9f115779…7feb1d` | Eq. (15), p. 3 | Eqs. (53)–(54), p. 8–9 |
| `multiPhaseFlow/figs/sistema_oleoduto_riser.txt`, fonte LaTeX de 05/02/2025 | `c7a03883…f0ea8` | 20ª equação | 61ª–62ª equação |

O PDF com a numeração (20), p. 5, e (61), p. 11, citado no pedido **não está nesta máquina**. A fonte LaTeX tem a mesma numeração a menos de uma unidade e é a versão com fases compressíveis e escalas ω_ρ, ω_u que o PRIMS-F usa. Ela contém erros de transcrição: o critério dimensional aparece como `S_{lg} cos θ A / α`, que não tem unidade de velocidade, e a forma adimensional traz `γ α` fora da raiz. As expressões escritas no pedido são a leitura dimensionalmente consistente e foram as usadas aqui.

### 1.2 Três variantes

Todas têm a forma u_crit = (1 − h_L/D) √[(ρ_l − ρ_g) g cos θ A α / den]:

| Variante | den | Origem |
|---|---|---|
| `PRINTED` | ρ_l S_l | Eq. (15) do PDF de 15 páginas; expressão do pedido (dimensional e adimensional) |
| `BURR53` | ρ_g S_l | Eqs. (53)–(54) do PDF de 15 páginas (F contém √(ρ_g/(ρ_l − ρ_g))) |
| `TAITEL_DUKLER` | ρ_g S_i | Taitel e Dukler; Eq. 1, p. 6, do relatório de 1977, com S_i = dA_l/dh_L (leitura registrada em `BURR15_SOURCES.md`, não refeita nesta rodada) |

Valores em θ = −2°, D = 0,05254 m, ρ_l = 997,1 e ρ_g = 1,870 kg/m³ (`burr_criterion_geometry.py`, 40 dígitos):

| α | `PRINTED` (m/s) | `BURR53` (m/s) | `TAITEL_DUKLER` (m/s) |
|---|---|---|---|
| 0,0746 (estado da falha) | 0,01430 | 0,3302 | 0,6272 |
| 0,2431 | 0,06471 | 1,494 | 2,216 |
| 0,559 (estacionário) | 0,2135 | 4,931 | 6,008 |

- **Dimensional contra adimensional:** a forma adimensional do pedido, multiplicada por ω_u, coincide com a dimensional a 2,5e-41 (relativo). As duas são a variante `PRINTED`.
- **A divergência tem dois fatores exatos:** `BURR53`/`PRINTED` = √(ρ_l/ρ_g) = 23,09 em todos os estados; `TAITEL_DUKLER`/`BURR53` = √(S_l/S_i) = 1,90 em α = 0,0746.
- **Correção à rodada 15:** o 0,63 m/s que atribuí às Eqs. (53)–(54) é o da forma de Taitel–Dukler. As Eqs. (53)–(54) dão 0,33 m/s.

### 1.3 Escolha e fundamento

Adotei `TAITEL_DUKLER` como padrão da opção dinâmica; as outras duas ficam selecionáveis (`burr_criterion`).

- O mecanismo do critério é a sucção de Bernoulli do gás sobre uma onda: a pressão cai com ρ_g u_g², contra o peso (ρ_l − ρ_g) g cos θ da crista. A densidade no denominador é a do gás e o comprimento é a largura da interface. Trocar ρ_g por ρ_l muda o limite por um fator 23 sem mecanismo que o sustente.
- A escolha não foi feita pelo resultado: as três variantes foram executadas (§5) e nenhuma dá SS1.
- **Sinal da velocidade.** O argumento de Bernoulli depende de u_g². A comparação é feita em u_g² para qualquer sentido do gás. Não é um módulo introduzido por conveniência; é a forma da própria derivação. A velocidade do líquido não entra, como na fonte.
- **Domínio.** A função exige 0 < α < 1, ρ_l > ρ_g > 0 e cos θ > 0. Fase ausente devolve status próprio e a célula mantém o fechamento estratificado. Nada é recortado.

**Gate P0.1: PASS** (divergência documental demonstrada e resolvida com a referência original). A leitura do relatório de Taitel e Dukler vem da nota de 19/11/2026.

## 2. P0.2 — Geometria circular

Com φ = πγ o semiângulo do segmento líquido, derivado do segmento circular:

α = 1 − γ + sen(2πγ)/(2π); h_L/D = [1 − cos(πγ)]/2; S_l = πDγ; S_g = πD(1 − γ); S_i = D sen(πγ); dα/dγ = −2 sen²(πγ).

| Verificação | Resultado |
|---|---|
| α(γ) contra integração da largura da corda, 39 valores de γ | diferença máxima 1,6e-41 |
| Expressão impressa na versão LaTeX, α = 1 − γ + sen(πγ)/(2π) | **errada**: erro de até 0,28 em α (dá 0,659 em γ = 0,5, onde α = 0,5) |
| dα/dγ analítica contra numérica | ≤ 1,1e-41 |
| Inversão γ(α) | ≤ 4e-41 |
| Diâmetros hidráulicos D_l = (1 − α)D/γ e D_g = αD/(1 − γ + γ_i) | tabelados em quatro frações de vazio |
| Limite de gás fino, α → 0 | 1 − γ → (3α/2π²)^(1/3); dγ/dα ∝ α^(−2/3) diverge, mas o condicionamento relativo é 1/3 |
| `stratified_stability_margin` (Fortran) contra a referência | ≤ 1e-10 nas três variantes e três frações de vazio (`test_dynamic_burr`, 52 verificações) |

Rotinas que dependem dessa geometria e foram conferidas: `alpha2gamma` (inversão usada pelo fechamento estratificado e pelo critério) e as duas rotinas de critério. As funções legadas `alphap_from_h`, `h_from_alphap` e `criteria_stab_flow` de `module_flow_regime.f90` **não foram auditadas**; a seleção dinâmica não as usa.

**Gate P0.2: PASS** para as rotinas em uso.

## 3. P0.3 — Implementação da seleção dinâmica

### 3.1 Regra

Para cada célula física do oleoduto, a partir do estado conservado U:

1. recupera-se o **candidato estratificado** (velocidades pelo fechamento 1);
2. Ψ = u_g,strat² − u_crit²;
3. a célula é estratificada se o candidato existe e Ψ < 0; caso contrário usa `closure_pipe_drift`.

| Situação | Regra |
|---|---|
| Estratificado → não estratificado | Ψ ≥ 0 no candidato estratificado |
| Não estratificado → estratificado | a **mesma** função de estado: Ψ < 0 no candidato estratificado do estado atual. Não é o complemento da desigualdade aplicado ao estado de deriva |
| Dois candidatos admissíveis | estratificado, se estável |
| Candidato estratificado inexistente | deriva |
| Nenhum admissível | a montagem falha com o código do fechamento; o passo é rejeitado |
| Fase ausente (α = 0 ou 1) | mantém o ID estratificado; o fluxo monofásico não usa o fechamento |
| Histórico | nenhum; sem histerese |

O texto de Burr não dá regra de retorno. A regra acima é uma decisão desta implementação: usa um único indicador, função só do estado. Não foi demonstrado que ela seja a transição inversa física.

### 3.2 Consistência dentro do passo

- No início do passo os regimes são os do estado aceito.
- Convergido o Newton, os regimes são reavaliados no estado convergido. Se diferem, **o mesmo passo é resolvido de novo** a partir do estado aceito com os regimes do estado convergido, até `regime_max_updates` vezes (padrão 4).
- Um passo só é aceito com o resíduo completo ≤ `tol_res` para os regimes em uso. Se depois das repetições ainda houver diferença, o passo é aceito e **contado** (`regime_inconsistent_steps`). Não há congelamento silencioso.
- Numa troca, U não é tocado: U antes = U depois, por construção.

### 3.3 Código

| Arquivo | Alteração |
|---|---|
| `scr/module_flow_regime.f90` | `stratified_stability_margin` (três variantes) |
| `scr/module_config.f90`, `scr/main.f90` | chaves `closure_selection` (`FIXED`), `burr_criterion` (`TAITEL_DUKLER`), `closure_pipe_drift` (3), `regime_max_updates` (4); validação; registro no contrato |
| `scr/module_simulate_pipe_riser.f90` | vetor `dyn_closure` consultado por `cell_closure`; `dynamic_regime_probe`; laço de consistência; `regime.csv`; contadores em `run_status.txt` |
| `tests/test_dynamic_burr.f90`, `scripts/run_unit_tests.py` | teste novo, registrado |

180 linhas em `scr/`. Com `FIXED` o vetor não é alocado e `cell_closure` devolve a regra antiga.

`regime.csv` traz, por passo aceito: número de células em deriva, primeira célula em deriva, repetições do passo, consistência, maior margem entre as estratificadas e o ID de cada célula.

**Gate P0.3: PASS** (seleção local implementada, sem alteração de inventário: §5.3).

## 4. P0.4 — Transmissão entre regimes

Nenhum operador novo foi escrito. O solver já tratava a face interna entre células com fechamentos diferentes (`face_pair`, ramo sem `match`):

F* = ½ [F_L(U_L) + F_R(U_R)] − ½ |Ā| (U_R − U_L), Ā = ½ [A_L(U_L) + A_R(U_R)],

com F e A de cada lado calculados pelo fechamento da própria célula. O fluxo é único na face, logo conservativo. Entre células de mesmo fechamento continua valendo a matriz de Roe por caminho. Na face da junção o lado do oleoduto passa a usar o ID dinâmico da última célula; T1/H4/H7 já eram genéricos no ID (rodada 14).

| Par de regimes | Exercitado | Onde |
|---|---|---|
| estratificado–estratificado | sim | todas as corridas |
| deriva–deriva | sim | interior da zona não estratificada |
| estratificado–deriva | sim | borda de montante da zona |
| deriva–estratificado | só na corrida `PRINTED` (uma célula estratificada entre 50 em deriva) | não analisado em separado; nas demais a zona encosta na junção |
| junção com oleoduto em deriva (H4) | sim | a partir de 54,9 s |

**Não foi feito:** condições de transmissão derivadas para a interface constitutiva móvel, contagem de características, Hugoniot, critério de Liu. A dissipação com a média aritmética dos Jacobianos é uma aproximação; ela não é um solver de Riemann para duas leis de fluxo.

**Gate P0.4: PARCIAL.** Conservação demonstrada; admissibilidade não demonstrada.

## 5. P0.5 e P1.1 — Frente líquida e corridas com Bendiksen

### 5.1 Fixture de 56,8 s

`r14/p05/U_ben_fail_old.txt`, mesmo deck, Δt inicial 1e-3 s, 6 s:

| Corrida | Aceitos / rejeitados | Resultado |
|---|---|---|
| `FX16_BEN_FIXED` (fixo, binário novo) | 0 / 16 | recusa 3621 na face 53, como na rodada 14 |
| `FX16_BEN_DYN3` (dinâmico, Bhagwat) | 70 / 0 | completa; 3 células em deriva; 13 passos aceitos com regimes inconsistentes |
| `FX16_BEN_DYN2` (dinâmico, Bendiksen) | 70 / 0 | completa; 4 células em deriva; nenhum passo inconsistente |

### 5.2 SS1 completo, riser Bendiksen

Mesmo deck e mesma condição inicial da corrida fixa (`LAX_BEN_N51`), que para em 56,82 s.

| Corrida | Critério | Deriva no oleoduto | Tempo (s) | Rejeitados | Eventos | Zona não estratificada no fim | Últimos 40 s: excursão da pressão; fluxo de gás (kg/m²s) |
|---|---|---|---|---|---|---|---|
| `LAX_BEN_N51` (fixo) | — | — | 56,8 | 25 | SEAL 51,6 | — | parada |
| `S16_BEN_DYN3_N51` | TD | Bhagwat | 400 | 0 | SEAL 51,6; PEN 54,9 | 4,50 m | 0,000 bar; 0,132–0,133 |
| `S16_BEN_DYN3_N101` | TD | Bhagwat | 250 | 2 | SEAL 25,2; PEN 27,2; SEAL 51,8; PEN 54,0 | 4,55 m | 0,005 bar; 0,127–0,142 |
| `S16_BEN_DYN2_N51` | TD | Bendiksen | 400 | 0 | SEAL 51,6; PEN 54,9 | 57,4 m (todo o oleoduto) | 0,003 bar; 0,132–0,133 |
| `S16_BEN_DYN3_BURR53_N51` | Eqs. 53–54 | Bhagwat | 250 | 0 | SEAL 51,6; PEN 54,6 | 11,25 m | 0,013 bar; 0,143–0,184 |
| `S16_BEN_DYN3_PRINTED_N51` | Eq. 15 impressa | Bhagwat | 250 | 0 | nenhum selo | 57,4 m | 0,011 bar; 0,132–0,148 |

O gás injetado é 0,1324 kg/m²s.

![Corridas com seleção dinâmica](../validation/diagnostics/ss1_mesh_20261123/evidence/r16/fig/regime_analysis.png)

- **Nenhuma corrida para.** A recusa de 56,8 s desaparece.
- **Nenhuma corrida tem ciclo.** O selo de 51,6 s dura 2,2 a 3,4 s. Depois dele não há outro em 200 a 350 s de simulação.
- **Com Bhagwat e o critério de Taitel–Dukler o sistema amortece** para um estado permanente novo: 4 células (4,5 m) não estratificadas no fim do oleoduto, com α ≈ 0,15, e gás passando continuamente. Os máximos locais da pressão na base, amostrados a cada 5 s, decaem: 3,033 bar em 63 s, 3,019 em 118 s e 3,005 em 188 s.
- **A extensão da zona independe da malha:** 4,50 m em N51 e 4,55 m em N101.
- **Com Bendiksen no oleoduto** a zona cresce cerca de 0,25 m/s até tomar o oleoduto inteiro.
- **Com a Eq. (15) impressa** 50 das 51 células já estão em deriva aos 44 s e não há selo nenhum. O estado estacionário de partida deixa de ser estratificado.

### 5.3 Conservação

| Corrida | Passos | Erro máximo do balanço de líquido (kg) | de gás (kg) | Resíduo máximo aceito |
|---|---|---|---|---|
| `S16_BEN_DYN3_N51` | 3223 | 1,8e-11 (inventário 80,2 kg) | 8,3e-15 (0,179 kg) | 9,97e-11 |
| `S16_BEN_DYN2_N51` | 3223 | 1,8e-11 | 2,0e-15 | 9,99e-11 |
| `S16_BEN_DYN3_N101` | 2027 | 8,1e-12 | 1,4e-15 | 9,72e-11 |

As trocas de regime não deixam marca no balanço de massa. `tol_res = 1e-10` foi cumprida em todos os passos aceitos.

Repetições de passo por inconsistência de regime: 4 (Bhagwat N51), 8 (N101), 51 (Bendiksen), 10 (`BURR53`), 62 (`PRINTED`). Passos aceitos com regimes inconsistentes: 0 em todas, exceto 13 em `PRINTED`.

### 5.4 Por que o selo não se sustenta

- Com fechamento estratificado, o gás da célula que alaga é empurrado para trás e a face fica selada (configuração H7).
- Quando a célula passa a deriva, u_g = C₀ j + V_gj com j > 0: o gás que restava nela é levado **para frente**, para o riser. O fluxo de gás na face volta a ser positivo 3,4 s depois do selo e a configuração volta a H4.
- A célula parcialmente alagada é, fisicamente, um trecho só com líquido e um trecho estratificado, com o gás a montante da frente. O fechamento de deriva a trata como mistura homogênea de bolhas. É isso que deixa o gás atravessar.
- É o vazamento de gás que o pedido mandava verificar. Ele não é erro de conservação: é consequência da regra de troca de regime aplicada à célula mista.

**A velocidade de −4,9 m/s da rodada 15** era a velocidade do gás do estado médio, no sentido de montante (s negativo: a frente entra no oleoduto, afastando-se da junção). A estimativa de 0,65 m/s para a frente tem o mesmo sentido.

**Gate P0.5: FAIL** para o objetivo (propagação de uma frente líquida nítida) e **NOT_IMPLEMENTED** para os testes isolados com resíduos de Rankine–Hugoniot e para N201/N401.
**Gate P1.1:** mecanismo anterior reproduzido e superado no sentido numérico; **FAIL** no sentido físico: a seleção dinâmica troca a recusa por um vazamento de gás e suprime a intermitência.

## 6. P1.2 — SS1 com Chexal

`S16_CHX_DYN3_N51` (Euler, DELTA, COUPLED/SPLIT; mesmo deck de `A14_C2_CPL_N51` mais a seleção dinâmica):

| Grandeza | Fixo (rodada 14) | Dinâmico |
|---|---|---|
| Células em deriva no oleoduto | — | 0 em todos os passos |
| `monitor.csv`, `fields.csv`, `junction_transmission.csv`, `conservation.csv` | — | iguais linha a linha até o fim |
| Parada | 64,494089 s, recusa 1071, célula 94 | 64,494089 s, recusa 1071, célula 94 |

Com Chexal a frente H7 não se move (s ≈ −0,002 m/s) e o critério nunca é violado. A seleção dinâmica **mantém** a contracorrente inclinada e a recusa. A guarda não foi tocada.

**Gate P1.2: PASS** (efeito isolado: nulo).

## 7. P1.3, P1.4, P2

| Item | Status | Observação |
|---|---|---|
| P1.3 contracorrente inclinada | **BLOCKED**, sem trabalho novo | faltam dados de fração de vazio em contracorrente inclinada, ar–água, D ≈ 50 mm; Ghiaasiaan não foi consultado |
| P1.4 globalização de Newton | **NOT_IMPLEMENTED** | — |
| P1.4 reinício do BDF2 | **NOT_IMPLEMENTED** | — |
| P2 ciclos SS1 | **FAIL / BLOCKED** | nenhum ciclo em nenhuma configuração; nenhuma comparação com 85,6 s e 0,51 bar. As vazões do deck SS1 foram conferidas com Baliño et al. (2010) na rodada 15 (2,87e-4 contra 2,9e-4 kg/s) |

## 8. Visualização

| Arquivo (`evidence/r16/`) | Conteúdo |
|---|---|
| `fig/burr_criterion_geometry.png` | três variantes do critério contra α; α(γ) correta e impressa |
| `fig/regime_analysis.png` | pressão na base, fluxo de gás na face e extensão da zona não estratificada, seis corridas |
| `viz/regime_BEN_DYN3_N51.gif`, `…_N101.gif`, `…_DYN2_N51.gif` | α ao longo de oleoduto e riser com as células em deriva marcadas, 40 a 140 s (ou 240 s), mais a pressão na base |

São campos 1D do solver nos instantes gravados. Não há MP4 (sem `ffmpeg` na máquina) nem cena PyVista nova.

## 9. Regressões

| Verificação | Resultado |
|---|---|
| build release e `check_all` | release rc=0; check_all rc=0 |
| hash release / `check_all` | `147984da5755709d…` / `20cd193eebff9fe8…` |
| testes Fortran (`make test`) | PASS: 32/32 tests, incluindo o novo `test_dynamic_burr` (52 verificações) |
| testes Python | Ran 123 tests in 0.303s: OK |
| testes de deck; de preflight | deck tests rc=0; preflight tests rc=0 Ran 16 tests in 0.734s  OK |
| regressões de CLI | CLI total=8 failed=0 |
| **comportamento padrão** contra a corrida de referência `R0_N51_dt0.125_T20` | 11 arquivos idênticos byte a byte (monitor.csv, conservation.csv, fields.csv, boundary_conditions.csv, junction_transmission.csv, momentum_ledger.csv, checkpoint.dat, rejected_proposals.csv, run_status.txt (except timings), steps 1-12, closure_contract (except input_file)) |
| opções das rodadas 10–13 contra as corridas da rodada 13 | iguais bit a bit: ASM, CS, PW, DELTA, IJU2, MEMO, NEWTONG, SPLIT, BDF2, PICARD, COUPLED+SPLIT, BENDIKSEN fixed |
| riser Bendiksen com oleoduto fixo, 30 s | BENDIKSEN fixed: r16 final == round-14 run R0q_BEN_T30_MEMO (bitwise) |
| Chexal com seleção dinâmica contra fixo (rodada 14) | `monitor`, `fields`, `junction_transmission` e `conservation` iguais linha a linha; mesma parada em 64,494089 s |

A recusa 1071, as tolerâncias, a EOS e os contornos não foram alterados.

## 10. Matriz de status

| Item | Status |
|---|---|
| P0.1 critério de Burr | PASS |
| P0.2 geometria circular | PASS (rotinas em uso); funções legadas NOT_VERIFIED |
| P0.3 seleção dinâmica | PASS (implementada, conservativa, opcional) |
| P0.4 transmissão entre regimes | PARCIAL: conservação PASS; admissibilidade, Hugoniot e Liu NOT_IMPLEMENTED |
| P0.5 propagação da frente | FAIL (frente não se mantém nítida); testes isolados e N201/N401 NOT_IMPLEMENTED |
| P1.1 falha Bendiksen de 56,8 s | recusa removida; vazamento de gás no lugar: FAIL físico |
| P1.2 Chexal com seleção dinâmica | PASS (efeito nulo; 1071 mantida) |
| P1.3 contracorrente inclinada | BLOCKED |
| P1.4 Newton e reinício BDF2 | NOT_IMPLEMENTED |
| P2 ciclos SS1 | FAIL / BLOCKED |
| Visualização | PNG e GIF; MP4 NOT_IMPLEMENTED |
| Regressões | ver §9 |

## 11. Comandos, manifestos e evidência

Todas as corridas passaram por `run_preflight.sh` (manifesto, verificação antes do lançamento, execução vigiada). Manifestos em `evidence/r16/manifests/`.

```sh
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r16; D=validation/diagnostics/ss1_mesh_20261123
python3 $D/burr_criterion_geometry.py $Q/p01/burr_criterion_geometry.json $Q/fig/burr_criterion_geometry.png
B=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r13/decks/BEN_N51_dt0.125.nml
$Q/tools_job.sh S16_BEN_DYN3_N51 $B - time_dim=400.0 "closure_selection='DYNAMIC_BURR'" closure_pipe_drift=3
python3 $D/regime_analysis.py $Q/p11/regime_analysis.json $Q/fig/regime_analysis.png "Rótulo"=$Q/runs/S16_BEN_DYN3_N51
python3 $D/regime_animation.py $Q/runs/S16_BEN_DYN3_N51 $Q/viz/regime_BEN_DYN3_N51.gif 40 140 1.0
```

## 12. Próximos passos

A troca de regime para um fechamento de deriva homogêneo não pode ser o mecanismo da frente: ela deixa o gás atravessar. Duas direções, em ordem de preferência:

1. **Frente nítida dentro do oleoduto.** A célula que alaga é reconstruída como um trecho estratificado mais um trecho só de líquido, com fluxo de gás nulo a jusante da frente; quando ela enche, passa a monofásica e a frente H7 atua na face seguinte. É o que o modelo de 2010 faz com a variável x(t). Mantém o domínio conservativo único.
2. **Fechamento de deriva com bloqueio.** Só se houver correlação para tubo descendente de 2° em que o gás não avance com j ≈ 0,5 m/s. Não foi encontrada nas referências lidas.

Antes de implementar, convém decidir com o autor do modelo se a regra de troca de regime do texto de Burr deve valer para a célula que contém a frente. Como está escrita, ela dá escoamento estável onde o experimento tem SS1.

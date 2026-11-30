@@XB
`S_B_N101`: N101/BDF2 completa 260 s com 3 saídas
@@X6200
Euler: passa (`X6200_NJ` 40 s; `X6200A_ROB2` 130 s, um ciclo completo); BDF2: passa o ponto da falha e para em 25,33 s com 9621 (§3.3)
@@X6200_TABLE
| Corrida | Esquema, Δt máx. | Opções | Resultado |
|---|---|---|---|
| `r21/TR_A_N51_dt0.015625_T40` | Euler, 0,015625 s | R21 | 6200 em 24,470 s (φ = −3,06 com α_B 0,0275 → 0,0013 num passo de 1,3 ms) |
| `X6200_NJ` | Euler, 0,015625 s | R21 + `NO_JUMP` | completa 40 s; 1 dissolução por ausência de salto; balanço 1,0·10⁻¹² kg |
| `X6200A_ROB2` | Euler, 0,015625 s | conjunto robusto | completa 130 s (um ciclo inteiro, incluindo a saída da frente) |
| `r21/TR_B_N51_dt0.015625` | BDF2, 0,015625 s | R21 | 6200 em 24,382 s (φ = −16,8) |
| `X6200B_NJ`, `X6200B_ROB` | BDF2, 0,015625 s | R21 + `NO_JUMP`; conjunto robusto | passam 24,38 s com 6 criações/dissoluções da frente; **param em 25,333 s com 9621** |

O novo limite do BDF2 com esse Δt é outro fenômeno: nos passos 1658–1660 a junção sela, desbloqueia e sela de
novo em três passos consecutivos (frente do oleoduto formada, chega à junção, selo), e a preparação da
dissipação no estado aceito encontra a configuração de ondas da junção violada (1621). Com Euler o mesmo
instante é atravessado. Não resolvido nesta rodada (**FAIL parcial** do gate P1.3 para BDF2); o refinamento
temporal do BDF2 fica limitado a Δt ≥ 0,03125 s.
@@DOE_PROVENANCE
**Proveniência e reprodução (gate P0.1).** E–H são corridas novas (`D8_{E..H}_N51`, binário `r22d`). A–D foram
**reexecutadas** com o mesmo binário (`D8_{A..D}_N51`) e comparadas com as corridas da rodada 21 (`r21e`):
12 a 14 arquivos de saída de cada caso são idênticos bit a bit (`monitor`, `checkpoint`, `fields`, `front`,
`riser_front`, `conservation`, `global_balance`, `boundary_conditions`, `junction_transmission`,
`gas_flux_limiter`, `restart`, e `bdf2_*` nos casos B e D; `steps.csv` sem as três colunas de tempo de CPU).
O DOE inteiro é, portanto, de um único binário (`analysis/doe_reproduction.txt`). Balanço de massa máximo em
800 s: ≤ 1,6·10⁻¹⁰ kg (líquido) e ≤ 7·10⁻¹⁴ kg (gás) nos oito casos; retorno de Poincaré do último ciclo
dentro do critério (≤ 5·10⁻³; em E–H, ≤ 2,2·10⁻³).
@@FALLBACK_TEXT
B 335 recuos (2,9 % dos passos acabam em Euler, contando eventos e rejeições), D 45 (0,6 %), F 249 (2,1 %), H 51 (0,6 %), sempre no gás das células 48–53, junto à junção (`bdf2_fallback.png`). Com Δt 0,03125 s (F): 423 recuos em 25 620 passos (1,8 % em Euler); em N101 (F, H): 246 e 221 recuos (2,6 % e 2,7 % em Euler).
@@LIMITER_TEXT
Euler + MUSCL, N51, Δt máx. 0,0625 s, 800 s, conjunto de opções R21, as duas EOS (as corridas minmod/MC da
rodada 21 tinham sido interrompidas; foram refeitas).

| EOS | Limitador | Ciclos est. | T (s) | ΔP entrada (bar) | α máx. | Rejeições | CPU (s) |
|---|---|---:|---:|---:|---:|---:|---:|
| dissertação | minmod | 8 | 72,464 | 0,2641 | 0,3318 | 3 | 1634 |
| dissertação | van Leer | 8 | 72,500 | 0,2646 | 0,3322 | 3 | 1977 |
| dissertação | MC | 8 | 72,494 | 0,2648 | 0,3324 | 86 | 1881 |
| Burr | minmod | 8 | 78,000 | 0,2048 | 0,2675 | 2 | 1803 |
| Burr | van Leer | 8 | 78,008 | 0,2052 | 0,2688 | 14 | 1731 |
| Burr | MC | 7 | 78,024 | 0,2054 | 0,2692 | 79 | 2042 |

A influência do limitador no ciclo estabelecido é de 0,02–0,04 s no período (abaixo de um passo de tempo),
≤ 0,0007 bar em ΔP e ≤ 0,002 em α máx.: dez a vinte vezes menor que o efeito de ligar o MUSCL (+0,75 s). A
ordem é a esperada (minmod mais dissipativo, MC menos). Nenhum dos três produziu massa negativa nem oscilação
que disparasse o limitador de positividade além do já observado com Roe; o balanço de massa é o mesmo
(≤ 1,6·10⁻¹⁰ kg). O MC rejeita 6 a 30 vezes mais passos (79–86 contra 2–14). **Escolha: van Leer**, por
robustez e custo equivalentes ao minmod com dissipação intermediária; o MC não traz ganho que compense as
rejeições. A proximidade do período experimental não entrou na escolha (os três diferem em 0,04 s). A atuação
do limitador célula a célula e a redução local de ordem não são gravadas pelo solver: **NOT_VERIFIED**.
@@TEMPORAL_TEXT
EOS de Burr, N51, conjunto robusto (necessário para o BDF2 com Δt 0,125 s), 800 s. "Δt médio" é o tempo
simulado dividido pelos passos aceitos.

| Esquema | Δt máx. (s) | Δt médio (s) | Rejeições | Ciclos est. | T (s) | ΔP entrada (bar) | x máx. (m) | Passos em Euler |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Euler/Roe | 0,125 | 0,1213 | 86 | 7 | 76,438 | 0,2002 | 2,623 | todos |
| Euler/Roe | 0,0625 | 0,0624 | 1 | 7 | 77,187 | 0,2025 | 2,681 | todos |
| Euler/Roe | 0,03125 | 0,0312 | 0 | 7 | 77,562 | 0,2037 | 2,711 | todos |
| BDF2/Roe | 0,125 | 0,1201 | 75 | **0** | (80,14) | (0,212) | (2,858) | 439 de 6664 (6,6 %) |
| BDF2/Roe | 0,0625 | 0,0622 | 17 | 7 | 78,570 | 0,2068 | 2,775 | 314 de 12 857 (2,4 %) |
| BDF2/Roe | 0,03125 | 0,0312 | 3 | 7 | 78,195 | 0,2056 | 2,755 | 455 de 25 620 (1,8 %) |

- **Euler: três níveis qualificados, ordem observada 1,00** no período (diferenças −0,750 e −0,375 s, razão 2,00;
  ordem 1,03 em ΔP). Extrapolação de Richardson: **T = 77,94 s** em N51 com Roe; o erro temporal da linha de base
  isotérmica (Δt 0,0625 s) é −0,75 s (−1,0 %); GCI do nível fino 0,6 %.
- **BDF2: só dois níveis qualificados.** Com Δt 0,125 s o BDF2 agora completa os 800 s (antes: 9623 em 28,4 s),
  mas não estabelece ciclo (o período oscila; 0 ciclos pelos critérios). Com Δt 0,015625 s para em 25,3 s
  (§3.3). Entre 0,0625 e 0,03125 s o período **desce** 0,375 s: o BDF2 converge por cima, e a Δt 0,0625 s o seu
  erro no período tem o mesmo tamanho que o do Euler, com sinal oposto. Não há ordem observada para o BDF2 no
  SS1 (a ordem 2 em problemas suaves foi demonstrada na rodada 21, fixtures G1/G2). Se a ordem fosse 2, o
  limite seria 78,07 s; os dois esquemas enquadram o limite temporal de N51/Roe em **[77,94; 78,07] s**.
- Não se pode dizer que o BDF2 é mais preciso que o Euler neste problema a Δt 0,0625 s.
@@SPATIAL_TEXT
EOS de Burr, conjunto robusto, Δt máx. 0,0625 s, espaçamentos reais (oleoduto 57,4 m/N, riser 12,546 m/N); N101
com 650 s (5 ciclos estabelecidos cada). As corridas N101 partem do estado inicial do próprio solver para essa
EOS (o ciclo-limite não depende do estado inicial: o caso E a partir do estacionário discreto + 250 Pa é
idêntico à corrida da rodada 21 a partir do estado inicial amostrado).

| Esquema | T, N51 (s) | T, N101 (s) | Diferença (s) | ΔP entrada N51 → N101 (bar) | x máx. N51 → N101 (m) |
|---|---:|---:|---:|---|---|
| Euler / 1ª ordem | 77,187 | 77,594 | +0,407 | 0,2025 → 0,2035 | 2,681 → 2,746 |
| Euler / MUSCL | 78,008 | 78,056 | +0,048 | 0,2052 → 0,2059 | 2,813 → 2,825 |
| BDF2 / 1ª ordem | 78,570 | 80,054 | +1,484 | 0,2068 → 0,2113 | 2,775 → 2,908 |
| BDF2 / MUSCL | 79,231 | 80,202 | +0,971 | 0,2104 → 0,2144 | 2,914 → 2,982 |

- **Com Euler, as duas discretizações espaciais apontam para o mesmo limite.** O MUSCL praticamente não muda
  com a malha (+0,05 s) e a extrapolação de primeira ordem do Roe (77,594 + 0,407 = 78,00 s) cai no valor do
  MUSCL (78,01–78,06 s). Limite espacial com Euler a Δt 0,0625 s: **78,03 ± 0,03 s**; erro espacial da linha de
  base N51/Roe: −0,84 s. Com dois níveis por esquema a ordem não é medida: a concordância entre as duas rotas é
  a evidência, não uma ordem observada.
- **Com BDF2 a Δt fixo, o período cresce com a malha** (+1,0 a +1,5 s). O efeito do BDF2 passa de +1,30 s em
  N51 para +2,30 s em N101, enquanto o do MUSCL cai de +0,74 para +0,31 s. Como o Euler/MUSCL mostra que o erro
  espacial restante é pequeno, o que cresce é o erro **temporal** do BDF2 a Δt 0,0625 s na malha mais fina
  (número de Courant dobrado, frentes mais nítidas, 2,6 % dos passos em Euler). **Evidência direta**
  (`riser_head_exit.csv`): o vazio logo atrás da frente rastreada, quando ela chega ao topo, é 0,05 com Euler
  (N51 e N101, Roe e MUSCL), 0,08–0,12 com BDF2 em N51 e **0,33–0,36 (Roe) e 0,37–0,56 (MUSCL) com BDF2 em
  N101**, em todos os ciclos. O BDF2 não é monótono: acumula um pico de vazio atrás da descontinuidade
  rastreada, e o pico cresce com o refinamento da malha a Δt fixo. Os 80,05–80,20 s de N101 com BDF2 **não são
  um resultado convergido**, e a proximidade com os 80,4 s do BBN é fortuita. Falta o BDF2 em N101 com
  Δt 0,03125 s (não executado) para medir esse erro.
- N201 e N401 não foram executados com a EOS de Burr (custo ≈ 4× e 16× o de N101): **sem regime assintótico
  demonstrado** além dos dois níveis.
@@JOINT_TEXT
Modelo Q(h, Δt) = Q∞ + C_h h^p + C_t Δt^q. O que as corridas permitem afirmar para a EOS de Burr:

| Rota | Estimativa de T∞ (s) | Hipóteses |
|---|---:|---|
| Euler/Roe: Richardson temporal (N51) + erro espacial de 1ª ordem (Δt 0,0625 s) | 77,94 + 0,81 = 78,75 | erros aditivos; ordem espacial 1 suposta (2 níveis) |
| Euler/MUSCL N101 (78,06) + erro temporal do Euler (0,75) | 78,81 | erro temporal igual em N51 e N101 e com MUSCL (não medido) |
| BDF2/Roe N51 em ordem 2 (78,07) + erro espacial (0,84) | 78,91 | ordem 2 do BDF2 suposta (2 níveis) |
| BDF2 em N101 a Δt 0,0625 s | 80,05–80,20 | **não convergido no tempo; não usado** |

**Estimativa: T∞ (Burr) ≈ 78,8 s, com envelope exploratório 78,6–79,0 s.** Não é intervalo certificado: o GCI
só se aplica à série temporal do Euler (0,6 % no nível fino); a ordem espacial não foi observada, a interação
tempo × malha foi vista (o erro do BDF2 depende da malha) e não quantificada para o Euler, e os eventos são
localizados com resolução de um passo. Para a EOS da dissertação, a estimativa da rodada 21 (73,2 ± 0,2 s,
pelas mesmas rotas 1 e 2: 72,32 + 0,78 = 73,10 e 72,53 + 0,63 = 73,16) fica mantida com o mesmo estatuto.
O efeito da EOS no limite, ≈ 5,6 s, coincide com o efeito no DOE (5,57 s).

Domínio qualificado nesta rodada: N51 com Euler (Δt 0,125 a 0,03125 s) e com BDF2 (0,0625 e 0,03125 s), Roe e
MUSCL (três limitadores), as duas EOS; N101 com os quatro esquemas a Δt 0,0625 s (ciclo estabelecido, mas
convergência temporal do BDF2 não demonstrada). Fora dele: BDF2 com Δt 0,125 s (sem ciclo estabelecido) e
≤ 0,015625 s (9621); N ≥ 201 com a EOS de Burr.

Erro numérico da linha de base isotérmica (N51, Euler/Roe, 0,0625 s): ≈ −1,6 s (−2,0 %), metade temporal e
metade espacial, com os mesmos sinais e tamanhos da EOS da dissertação.
@@BBNP_TEXT
Corrida `P_BBNP_N51`: EOS de Burr, Euler/Roe, N51, Δt 0,0625 s, conjunto robusto, com os valores impressos no
BBN — D = 0,0525018 m, ρ_l = 1000 kg/m³, μ_l = 1,0·10⁻³, μ_g = 1,8·10⁻⁵ Pa s, T = 292,85 K (K = 84 047,95),
Q_l0 = 1,14·10⁻³ m³/s, ṁ_g0 = 2,90·10⁻⁴ kg/s — e estado estacionário próprio (`SS_BBNP_N51`), que reproduz o
do BBN: p_base 3,0176 (3,02) bar, α na base 0,0371 (0,0381), α no topo 0,0526 (0,0526), j_g no topo 0,0541
(0,0541) m/s, j_l 0,5261 (0,526) m/s. O líquido continua compressível e a rugosidade, a geometria e o
fechamento não mudam.

| | T (s) | ΔP base (bar) | x máx. (m) | formação / produção / penetração / blowdown (s) |
|---|---:|---:|---:|---|
| deck SS1 (caso E) | 77,19 | 0,2043 | 2,681 | 16,06 / 41,56 / 10,75 / 8,81 |
| parâmetros do BBN | 77,50 | 0,2074 | 2,718 | 16,12 / 41,75 / 10,75 / 8,87 |
| modelo BBN 2010 | 80,4 | 0,22 | 2,92 | 14,3 / 47,3 / 10,5 / 8,3 |

As diferenças de entrada entre o deck e o BBN valem **+0,31 s** no período: não explicam a distância ao modelo
publicado. Com a estimativa convergida (§4.5: 78,8 s, ou ≈ 79,1 s com as entradas do BBN), o PRIMS-F com a EOS
de Burr fica **1,3–1,6 s (≈ 2 %) abaixo do modelo BBN e ≈ 7,6 % abaixo do experimento** (85,6 s). O que resta
entre PRIMS-F e BBN são diferenças de modelo, não de dados: inércia, líquido compressível, oleoduto distribuído
(α do oleoduto não é constante), junção conservativa. O caso H em N51 (79,3 s) parece mais próximo do BBN
porque o BDF2 erra o período para cima nesse Δt; essa proximidade não deve ser lida como concordância.
@@TINF_SUMMARY
EOS de Burr: T∞ ≈ 78,8 s (envelope 78,6–79,0 s), isto é, 2 % abaixo do modelo BBN (80,4 s) e 8 % abaixo do
   experimento (85,6 s); EOS da dissertação: 73,2 ± 0,2 s (rodada 21, mantida). Os 80,2 s obtidos com BDF2 em
   N101 não são convergidos no tempo.
@@REGR_SUMMARY
36/36 testes unitários; caminho padrão e 15 opções das rodadas 13–18 bit a bit; baseline R18; restart Euler e BDF2 (dissertação e Burr)
@@REGR_TABLE
| Verificação | Resultado |
|---|---|
| Build release (`make`, gfortran 13.3.0, `-std=f2018 -Wall -Wextra`) | binário reconstruído do `HEAD` idêntico a `prims_f_r22f` |
| Testes unitários Fortran (`scripts/run_unit_tests.py`) | **36/36 PASS** (novo: `test_structured_gas_row`, 1010 verificações) |
| Caminho padrão, 20 s (`R0y_DEFAULT` × `R0_N51_dt0.125_T20`) | 8 arquivos + `run_status` idênticos bit a bit |
| Opções das rodadas 11–13: ASSEMBLED, COMPLEX_STEP, PIECEWISE, DELTA, PRESSURE, MEMO, NEWTON (cache), SPLIT, BDF2, PICARD, COUPLED+SPLIT | 11/11 idênticas bit a bit às corridas de referência |
| Bendiksen fixo (r14), DYNAMIC_BURR (r16), SUBCELL (r17), LIMITED (r18, 500 s) | 4/4 idênticas bit a bit |
| `R18_SS1_BASELINE`, N51, 130 s (`check_r18_baseline.sh`) | PASS, 9 saídas idênticas |
| Restart nativo, Euler (`check_restart.sh`) | PASS: 2 reinícios bit a bit, 2 recusas corretas |
| Restart com histórico BDF2 (`check_restart_bdf2.sh`), EOS da dissertação | PASS: 2 reinícios bit a bit (790 e 157 passos BDF2 depois), 2 recusas, leitura de arquivo Euler |
| Restart BDF2, EOS de Burr + `REMAP` + `STRUCTURED` + `ROBUST` | PASS: 2 reinícios bit a bit, 2 recusas, leitura de arquivo Euler |
| Restart Euler, `BURR_ISOTHERMAL_SS1_ROBUST`, atravessando 1 saída com `REMAP` | PASS: 9 saídas e checkpoint bit a bit (`global_balance.csv` difere só nas 3 colunas acumuladas, que nunca foram gravadas no restart) |
| DOE A e C, primeiros 19,9 s, `r22f` × corridas da R21 | idênticos bit a bit |
| DOE A–D completos (800 s), `r22d` × R21 | idênticos bit a bit (12–14 arquivos por caso) |
| Conservação global (`global_balance`) | resíduo por passo ≤ 10⁻¹³ kg; remapeamento de saída lançado na coluna de bookkeeping; livro-razão do monitor ≤ 3,3·10⁻¹⁰ kg em 800 s com `REMAP` (`r22f`) |
| Python / CLI / decks | todas as corridas por `run_preflight.sh` (deck efetivo lido pelo solver); suíte Python de `tests/` **não reexecutada** nesta rodada (NOT_VERIFIED) |
| Build debug (`make check_all`) | **não executado** nesta rodada (NOT_VERIFIED) |

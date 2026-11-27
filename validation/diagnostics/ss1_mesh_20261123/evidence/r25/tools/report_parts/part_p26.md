### 4.5 DOE incremental E1–E7 e sensibilidades (P2.5) — EXPLORATORY (parâmetros sintéticos; nada ajustado)

**Montagem.** Todos os casos partem do mesmo estado (passo 6642, t = 414 s, corrida R23 `BCREF_E_N51`: EOS isotérmica
de Burr, N51, Euler, Δt ≤ 0,0625 s, `SUBCELL` + `LIMITED`, sem `GAS`) e vão até 1014 s; métricas na janela 600–1014 s
(5 mínimos de P_b, 4 períodos completos; 414–600 s descartados como transitório do acoplamento). Saídas compactas
(campos a cada 5 s), classe LIGHT do guarda, no máximo 2 corridas simultâneas, binário `prims_f_r25b`. Parâmetros-base
sintéticos, escolhidos por ordem de grandeza física e **não** por comparação com o experimento: setpoint de nível 0,5
do span, V126 com abertura de equilíbrio 0,5 e atuador τ = 2 s, Δz = 8 m, PI de nível K_p = 2, T_i = 60 s; linha de gás
Δp = 5 Pa na vazão média; S101 com V_1 = 2 m³ de gás, vent com abertura de equilíbrio 0,4 e τ = 5 s, PI de pressão
K_c = 1 /bar, T_i = 300 s (controle lento, como descrito por Montgomery, p. 72). Métricas por `r25_doe.py`
(`analysis/doe25.json`).

| Caso | Incremento | T (s) | ΔP_b (bar) | P_b mín (bar) | P_s p-p (bar) | defas. P_s máx / mín (s) | p_S101 p-p (bar) | líquido perdido no riser | linha de gás invertida |
|---|---|---|---|---|---|---|---|---|---|
| E1 | P_s constante (R24 D1) | 77,21 ± 0,05 | 0,204 | 2,853 | 0 | — | — | 0,189 | — |
| E2 | separador genérico da R24 (τ_L = 30 s) | 50,75 ± 0,00 | 0,117 | 2,936 | 0,024 | +0,2 / −14,7 | — | 0,130 | — |
| E3 | S104 real (geometria, colchão) + V126 fixa; S101 "infinito" (10⁴ m³) | 75,48 ± 0,05 | 0,198 | 2,859 | 0,002 | −6,2 / +9,6 | 0,000 | 0,183 | 20 % |
| E4 | + S101 com V_1 = 2 m³, vent fixo | 70,85 ± 0,04 | 0,184 | 2,874 | 0,006 | −1,4 / −16,7 | 0,005 | 0,174 | 19 % |
| E5 | + PI de nível | 73,08 ± 0,06 | 0,190 | 2,868 | 0,004 | −2,1 / +14,3 | 0,004 | 0,179 | 16 % |
| E6 | + PI de pressão do S101 | 73,05 ± 0,06 | 0,190 | 2,868 | 0,005 | −2,2 / +14,2 | 0,004 | 0,179 | 16 % |
| E7 | + alimentação estrangulada (Eq. 3.32: 6,56 bar, 0,01 m³ a montante) | **= E6 bit a bit** | | | | | | | |
| E7c | E6 + volume 0,01 m³ **a jusante** da V113 crítica, restrição de 10 kPa até o oleoduto | **82,07 ± 0,08** | 0,207 | 2,851 | 0,005 | −2,1 / +15,0 | 0,005 | 0,196 | 17 % |
| E7d | E7c com volume 0,02 m³ | 82,96 ± 0,10 | 0,207 | 2,850 | 0,005 | −2,1 / +15,0 | 0,005 | 0,197 | 17 % |
| E7e | E7c com restrição de 20 kPa | 77,82 ± 0,04 | 0,198 | 2,859 | 0,005 | −2,1 / +14,7 | 0,005 | 0,188 | 17 % |
| Experimento (BBN 2010, caso 2; Fig. 10) | | 85,6 | 0,51 | 2,601 | 0,112 | −8…−12 / +9…+13 | — | ≈ 0,47 (R24) | — |
| Modelo BBN 2010 | | 80,4 | 0,22 | | | | | | |

Sensibilidades de um fator em torno de E6:

| Caso | Mudança | T (s) | ΔP_b | P_s p-p | defas. máx / mín | linha invertida |
|---|---|---|---|---|---|---|
| S6_V05 | V_1 = 0,5 m³ | 65,47 ± 0,02 | 0,167 | 0,015 | −0,7 / +14,6 | 18 % |
| S6_V8 | V_1 = 8 m³ | 75,46 ± 0,08 | 0,198 | 0,002 | −5,6 / +13,9 | 17 % |
| S6_LCKP05 | K_p nível = 0,5 | 71,32 ± 0,04 | 0,185 | 0,005 | −1,5 / −16,7 | 18 % |
| S6_LCKP8 | K_p nível = 8 | 75,55 ± 0,05 | 0,203 | 0,005 | +21,3 / +6,1 | 52 % |
| S6_PONLY | pressão só proporcional | 73,07 ± 0,05 | 0,190 | 0,005 | −2,1 / +14,3 | 16 % |
| S6_PCFAST | K_c = 4 /bar, T_i = 60 s | 73,14 ± 0,02 | 0,192 | 0,006 | −2,2 / +14,4 | 16 % |
| S6_GL50 | Δp da linha de gás 50 Pa | 68,25 ± 0,00 | 0,172 | 0,010 | −6,5 / +8,2 | 18 % |

(T: média ± desvio-padrão dos intervalos entre mínimos; defasagem: mediana, por ciclo, do instante do máximo/mínimo de
P_s menos o instante do mínimo de P_b, negativo = antes; "líquido perdido": fração da massa de líquido do riser perdida
entre o máximo dos 40 s anteriores e o mínimo dos 20 s posteriores ao mínimo de P_b.)

**Resultados.**

1. **Cada equipamento de topo encurta o ciclo em relação à pressão constante.** O colchão de gás do S104
   (≈ 0,06 m³) sozinho: −1,7 s; o S101 de 2 m³ com vent fixo: mais −4,6 s; o PI de nível devolve +2,2 s; o PI de
   pressão lento não altera o ciclo (S6_PONLY e S6_PCFAST idem, ±0,1 s); uma linha de gás mais restritiva (50 Pa)
   encurta mais 4,8 s. Com os equipamentos de topo, 65,5 ≤ T ≤ 75,6 s. O limite V_1 → ∞ é o E3 (75,5 s; S6_V8 já está
   em 75,46 s): **nenhuma** combinação de topo se aproxima de 85,6 s, e a sensibilidade de T ao volume satura
   (2ª diferença negativa).
2. **Amplitude.** ΔP_b fica entre 0,167 e 0,204 bar (experimento 0,51; modelo BBN 0,22) e P_b mín entre 2,86 e
   2,89 bar (experimento 2,601). A fração de líquido perdida pelo riser em cada blowdown fica entre 0,16 e 0,20 em
   **todos** os casos com o S104 real (0,13 com o separador genérico da R24), contra ≈ 0,47 estimado para o experimento
   na R24: o déficit de amplitude está no blowdown do oleoduto–riser (fechamento/escoamento), não nos equipamentos, que
   quase não o alteram.
3. **Pressão do separador.** P_s p-p = 0,002–0,015 bar, 7 a 56 vezes menor que a medida (0,112 bar). O maior valor vem
   do menor S101 (0,5 m³), que é também o caso de menor período: aumentar a flutuação de P_s por complacência menor
   encurta ainda mais o ciclo, ou seja, afasta T do experimento.
4. **Fase: máximo de P_s pouco antes do mínimo de P_b, mínimo não robusto.** Em todos os casos com o S104 real e
   ganho de nível ≤ 2 (E3–E6, S6_V05, S6_V8, S6_PONLY, S6_PCFAST, S6_LCKP05), P_s tem máximo **antes** do mínimo de P_b
   (−0,7 a −6,2 s; experimento −8…−12 s). Mecanismo, lido no `cranfield.csv`: a golfada de líquido e o gás do blowdown
   chegam ao S104, o nível sobe ≈ 4,5 cm e comprime o colchão (P_s sobe); depois a V126 (0,42 → 0,60) esvazia o vaso, o
   colchão expande, p4 cai abaixo de p1 e a linha de gás **inverte** (o gás volta do S101; 16–20 % dos passos). A forma
   de onda de P_s tem então **dois** mínimos rasos, ≈ 15 s antes e ≈ 15 s depois do mínimo de P_b, de profundidade
   quase igual (±0,003 bar): a métrica do mínimo salta entre eles (+9,6…+14,6 s em E3, E5, E6, S6_V05, S6_V8,
   S6_PONLY, S6_PCFAST; −16,7 s em E4 e S6_LCKP05) sem mudança real da dinâmica. Com ganho alto (S6_LCKP8) a V126 oscila
   entre 0,21 e 0,70, a linha inverte em 52 % dos passos e o máximo de P_s passa para depois do mínimo (+21,3 s).
   Conclusão: o S104 real dá um máximo de P_s próximo do blowdown, como no experimento, mas a queda forte e
   contínua de P_s medida através do blowdown (≈ 0,09 bar entre −10 e +13 s) **não** aparece; com amplitude 20 vezes
   menor, a concordância do sinal da defasagem não é informativa.
5. **Alimentação — o maior efeito do DOE.** Com estrangulamento pela regra de Montgomery (Eq. 3.32:
   P_REC = 2(P_S + 1,2) bar(a) = 6,56 bar), a vazão para o oleoduto é constante e o caso E7 é **bit a bit** igual ao E6
   (monitor, cranfield, conservation): um volume a montante de uma restrição crítica não altera a entrada. Um volume
   **entre** a V113 crítica e o oleoduto (tubulação de medição, retenções; E7c: 0,01 m³ ≈ 4,6 m de tubo de 2", 10 kPa
   de perda na vazão média) muda o ciclo: T = 82,07 ± 0,08 s (ciclo estabelecido de 440 a 1014 s, intervalos
   80,2 → 82,0 ± 0,07 s), ΔP_b 0,207 bar, P_b mín 2,851 bar, fração de líquido perdida 0,196 — **+9,0 s (+12,3 %)**, na
   direção do experimento. A vazão de gás que entra no oleoduto passa a oscilar 81 % p-p: máximo +42 % 1,7 s antes do
   mínimo de P_b e mínimo −39 % 14,1 s depois. Na Fig. 10 do BBN (série Q_g digitalizada na R23, 4 ciclos) o máximo é
   +26…+41 % entre 2,5 e 5,7 s antes e o mínimo −14…−18 % entre 12,6 e 15,8 s depois: mesma fase, máximo da mesma
   ordem, mínimo mais profundo no modelo.

   **Teste do mecanismo — hipótese inicial refutada.** Hipótese depois de E7c: o volume apenas soma capacidade à do
   gás do oleoduto (57,4 m × A × α ≈ 0,070 m³; razão 1,15, ≈ +14 % no tempo de pressurização com o riser selado, R22:
   t_sel = V_g Δp/(K ṁ_g)). Previsões registradas **antes** das corridas (`notes.md`, 19:15): E7d (0,02 m³) ≈ 90 s; E7e
   (20 kPa) ≈ 82 s, sem mudança. Resultados: **82,96 ± 0,10 s** e **77,82 ± 0,04 s** (ciclos estabelecidos desde
   ≈ 520 s, 5–6 intervalos). O efeito satura com o volume e diminui com a restrição: não é capacidade aditiva. O que
   acompanha o acréscimo de período é a massa de gás que o volume troca com o oleoduto através da restrição em cada
   ciclo, ΔM_f = (V_f/RT) Δp_f,p-p — equivalente a 5,3 / 7,1 / 3,4 s da vazão de alimentação em E7c / E7d / E7e, para
   acréscimos de +9,0 / +9,9 / +4,8 s (1,4–1,7 s por segundo equivalente: correlação de três pontos, não uma lei).
   Leitura física: o volume armazena gás enquanto a pressão do oleoduto sobe, devolve-o no blowdown (pico da vazão de
   entrada antes do mínimo de P_b) e depois se recarrega à custa da entrada do oleoduto (vale 14–16 s depois),
   atrasando a repressurização; a restrição age como filtro (τ = (V_f/RT)/(dṁ/dΔp) ≈ 8 s em E7c, ≈ 17 s em E7d e E7e),
   e o volume só acompanha parte da excursão de pressão da entrada (Δp_f,p-p 12,7 / 8,6 / 8,2 kPa contra 20,4 kPa).
   Vazão de entrada: E7d +53 % (−0,9 s) / −38 % (+15,9 s); E7e **+27 % (−0,9 s) / −16 % (+15,8 s)**, amplitudes dentro
   das medidas (+26…+41 %, −14…−18 %), mas com T = 77,8 s. **Nenhum ponto reproduz ao mesmo tempo o período e a
   amplitude da Q_g**, e ΔP_b fica em 0,20–0,21 bar em todos. A comparação com a Q_g supõe que o medidor do BBN
   registre a vazão que entra no oleoduto (hipótese; com medição a montante do volume ele veria a vazão crítica
   constante). O volume real entre a V113 e o ponto de mistura, a perda de carga dessa tubulação e o regime da V113 na
   campanha de Wordsworth não são publicados (UNKNOWN); os valores usados são sintéticos: o resultado é uma
   sensibilidade, não um ajuste.

**Sensibilidade e identificabilidade (complemento do § 4.4; `analysis/sens25.json`).** Derivadas por diferenças em
ln θ (passos ×4, ×10), em unidades de resolução das observáveis (T 1 s, ΔP_b 0,01 bar, P_s p-p 0,005 bar,
defasagens 2 s):

| Observável (resolução) | ln V_1 | ln K_p,nível | ln K_c (T_i 300 → 60 s) | ln Δp_linha |
|---|---|---|---|---|
| T (1 s) | +3,60 | +1,52 | +0,06 | −2,09 |
| ΔP_b (0,01 bar) | +1,14 | +0,65 | +0,12 | −0,79 |
| P_s p-p (0,005 bar) | −0,95 | −0,03 | +0,14 | +0,46 |
| defasagem do máx. de P_s (2 s) | −0,88 | +4,11 | 0,00 | −0,94 |
| defasagem do mín. de P_s (2 s) | −0,12 | +4,13 | +0,04 | −1,30 |

Nas três observáveis robustas (T, ΔP_b, P_s p-p) os valores singulares são 4,79; 0,42 e 0,074 (condicionamento 65):
**uma única direção** fica acima da resolução, v₁ ≈ 0,81 ln V_1 + 0,34 ln K_p − 0,48 ln Δp_linha — a complacência
efetiva vista pelo S104 (S101 grande, linha de gás folgada e nível firme alongam o ciclo); a segunda (0,42) já está
abaixo de uma unidade de resolução por unidade de ln θ, e a terceira, dominada pelo controle de pressão, é
inobservável (multiplicar K_c por 4 e dividir T_i por 5 muda T em 0,09 s). Com as defasagens o posto aparente sobe
(6,52; 4,23; 0,18; 0,07), mas o ganho vem do salto da métrica do mínimo de P_s (2ª diferença de −10 unidades em
ln K_p): não é informação física. A distância E6 − experimento em unidades de resolução é (−12,5; −32; −21,5; +3,9;
+1,6): fechar T só com V_1 exigiria multiplicá-lo por ≈ 33 (além do limite E3, logo impossível), só com K_p por
≈ 4·10³ e só com Δp_linha dividindo-o por ≈ 400; a lacuna de ΔP_b (32 unidades) é insensível aos parâmetros de topo
(|∂ΔP_b/∂ln θ| ≤ 1,1 unidade). Nenhum ajuste admissível dos equipamentos de topo reproduziria o experimento — e
nenhum foi tentado. O volume da alimentação (E7c) não entra nessa matriz (topologia diferente) e é tratado no item 5.

**Restart através de um ciclo (complemento do § 2.2) — PASS.** Quatro continuações da E6 (RSC1–RSC4), cada uma de 40 s a
partir de arquivos de restart consecutivos (passos 10430, 10751, 11141, 11462; 634–735 s, mais de um período):
monitor, equipment, **cranfield**, conservation, boundary_conditions, front, riser_front e junction_transmission
idênticos bit a bit à corrida contínua em todas as linhas, exceto a última (passo encurtado para cair em `time_dim`);
`global_balance.csv` idêntico em todas as colunas por passo (só os resíduos acumulados diferem, porque cada corrida
acumula desde zero; os incrementos coincidem a 2,5·10⁻²⁹). RSC1 e RSC4 atravessam o mínimo de P_b com uma saída da
cabeça do riser e o remapeamento de saída para o S104; RSC2/RSC3 cobrem a recuperação e a produção
(`analysis/rs_cycle/summary.txt`).

### 4.6 SS1 autônomo × experimento e modelo BBN (P2.6) — FAIL na comparação quantitativa / EXPLORATORY

Casos E6 (S104 real, S101 2 m³, PI de nível e de pressão, vazão de gás constante) e E7c (E6 + volume entre a V113
crítica e o oleoduto); ciclos limite estabelecidos (E6: 7 intervalos de 72,82–73,12 s desde 437 s, mínimos de P_b
iguais a 2·10⁻⁴ bar; E7c: 5 intervalos de 82,0 ± 0,07 s desde 518 s); métricas na janela 600–1014 s:

| Grandeza | E6 | E7c | Experimento | Modelo BBN 2010 |
|---|---|---|---|---|
| Período T (s) | 73,05 ± 0,06 (−14,7 % / −9,1 %) | 82,07 ± 0,08 (−4,1 % / +2,1 %) | 85,6 | 80,4 |
| ΔP_b (bar) | 0,190 (−63 % / −14 %) | 0,207 (−59 % / −6 %) | 0,51 | 0,22 |
| P_b mín (bar) | 2,868 | 2,851 | 2,601 | |
| P_b máx (bar) | 3,06 | 3,06 | ≈ 3,12 | |
| P_s p-p (bar) | 0,005 | 0,005 | 0,112 | |
| Defasagem do máx. de P_s (s) | −2,2 | −2,1 | −8…−12 | |
| Defasagem do mín. de P_s (s) | +14,2 (não robusta) | +15,0 (não robusta) | +9…+13 | |
| Vazão de gás de entrada: máx. (defasagem) | constante | +42 % (−1,7 s) | +26…+41 % (−2,5…−5,7 s) | |
| Vazão de gás de entrada: mín. (defasagem) | constante | −39 % (+14,1 s) | −14…−18 % (+12,6…+15,8 s) | |
| Líquido perdido pelo riser | 0,18 | 0,20 | ≈ 0,47 | |

(Entre parênteses: desvio em relação ao experimento / ao modelo BBN.)

Figuras: `analysis/fig25/cycle_E1_E4_E6_vs_exp.png` (ciclo alinhado no mínimo de P_b: P_b, pressões do S104 e do
S101, nível do S104, aberturas da V126 e do vent, contra a Fig. 10 do BBN), `cycle_S6_V1_vs_exp.png`,
`cycle_S6_LC_vs_exp.png`, `cycle_S6_PC_vs_exp.png`; `cycle_feed_E6_E7c_vs_exp.png` (E6, E7c, E7d, E7e: P_b, vazão de gás de entrada
normalizada pela média contra a Q_g medida, pressões do volume de alimentação e da entrada do oleoduto; a forma de onda
da vazão — pico junto ao mínimo de P_b, vale 14–16 s depois, patamar — coincide com a medida; o vale de E7c/E7d é mais
profundo, ≈ 0,62 contra ≈ 0,83 da média, e o de E7e quase se sobrepõe à medida, com período 77,8 s); diagrama espaço–tempo de α por célula nos últimos 12 m do
oleoduto e no riser, E1 contra E6 (`spacetime_E1_E6_alpha.png`: frente de acumulação de líquido penetrando 2–3 m no
oleoduto, faixas de penetração do gás no riser a cada blowdown; os campos da E6 são gravados só a cada 5,1 s, os da E1
a cada 0,6 s); animação PyVista de um ciclo da E6 sobre a geometria física 1D
(`ss1_3d_E6cycle_alpha.gif`: α_g por célula, sem interpolação, ponte de líquido da junção, P_b) e séries temporais
(`timeseries_matplotlib.png`, `timeseries_pyvista.png`).

**Leitura.** A instalação reconstruída a partir da tese (S104 com a geometria real, S101, malhas de controle) é um
modelo **genérico** com parâmetros de controle e volumes **sintéticos** (§ 3.4–3.5: UNKNOWN). Os equipamentos de topo
põem o máximo de P_s pouco antes do mínimo de P_b, como na medida, mas não reproduzem o período, a amplitude de P_b, a
amplitude de P_s nem a queda de P_s através do blowdown; a concordância de sinal de uma defasagem, isolada e com
amplitude 20 vezes menor, não é validação. O achado novo está na **alimentação**: um volume entre a V113 crítica e o
oleoduto, trocando gás com ele através de uma restrição, alonga o ciclo (+4,8 a +9,9 s nos três pontos testados) e
produz uma vazão de gás de entrada com a fase medida — evidência de que a lacuna de período da R22–R24 depende do
sistema de alimentação, cujo volume e regime na campanha de Wordsworth são desconhecidos. A hipótese simples de
capacidade aditiva foi refutada pelas próprias previsões (E7d, E7e), e nenhum ponto reproduz período e amplitude da
vazão ao mesmo tempo. O período de E7c/E7d (82–83 s) mais próximo do experimento **não** é validação: volume e
restrição são sintéticos, e a amplitude de P_b continua 2,5 vezes menor. O déficit de amplitude não é fechável por
nenhum parâmetro de equipamento explorado (topo ou alimentação) e acompanha um blowdown fraco no oleoduto–riser (fração
de líquido perdida 0,16–0,20 contra ≈ 0,47), o que devolve essa parte da questão ao fechamento de deslizamento na
contracorrente inclinada (§ 6.1, BLOCKED). Estado: **FAIL** da comparação quantitativa, **EXPLORATORY** como estudo;
nenhum PASS de validação experimental é declarado.

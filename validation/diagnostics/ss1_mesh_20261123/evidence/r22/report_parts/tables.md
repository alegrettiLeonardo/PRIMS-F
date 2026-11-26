@@EOS_AUDIT
| Estado | K (m²/s²) | p | ρ_g | ρ_l | α | ρ_g vs p/K |
|---|---:|---:|---:|---:|---:|---:|
| estacionário, dissertação (`SS_BEN_N51`) | 117649,00 | 5,9e-16 | 7,2e-16 | 1,6e-16 | 2,8e-16 | 2,2e-16 |
| estacionário, Burr (`SS_ISO_N51`) | 84162,75 | 1,0e-15 | 8,8e-16 | 1,4e-16 | 2,7e-16 | 3,9e-16 |
| transiente em 800 s, Burr (`D8_E_N51`) | 84162,75 | 2,3e-13 | 2,3e-13 | 1,5e-16 | 3,5e-16 | 2,8e-16 |
| estacionário, parâmetros do BBN (`SS_BBNP_N51`) | 84047,95 | 1,7e-15 | 1,7e-15 | 1,6e-16 | 2,7e-16 | 1,8e-16 |
@@STEADY
| Grandeza | BBN 2010 (§7) | Dissertação (barotrópica) | Burr isotérmica | Burr + parâmetros do BBN |
|---|---:|---:|---:|---:|
| Pressão na base do riser (bar) | 3,0200 | 3,0005 | 3,0153 | 3,0176 |
| α médio do oleoduto | 0,5580 | 0,5598 | 0,5591 | 0,5586 |
| α na base do riser | 0,0381 | 0,0507 | 0,0367 | 0,0371 |
| α no topo do riser | 0,0526 | 0,0707 | 0,0519 | 0,0526 |
| j_g na base (m/s) | 0,0373 | 0,0513 | 0,0365 | 0,0368 |
| j_g no topo (m/s) | 0,0541 | 0,0749 | 0,0536 | 0,0541 |
| j_l na base (m/s) | 0,5260 | 0,5296 | 0,5296 | 0,5261 |
| Massa de gás no oleoduto (kg) | — | 0,1756 | 0,2464 | 0,2463 |
| Volume de gás no oleoduto (m³) | — | 0,06967 | 0,06958 | 0,06941 |
@@DOE_RUNS
| Caso | Tempo / espaço / EOS | Ciclos est. | T (s) | ΔP entrada (bar) | ΔP base (bar) | x máx. (m) | α máx. | Fr máx. | Pico ṁ_g (g/s) | Pico ṁ_l (kg/s) | M_g médio (kg) | CPU (s) | Rejeições |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| A | Euler / 1ª ordem / dissertação | 8 | 71,69 | 0,2604 | 0,2630 | 3,316 | 0,326 | 1,409 | 1,220 | 2,074 | 0,1747 | 1511 | 5 |
| B | BDF2 / 1ª ordem / dissertação | 8 | 72,97 | 0,2661 | 0,2692 | 3,436 | 0,337 | 1,454 | 1,246 | 2,199 | 0,1746 | 1451 | 26 |
| C | Euler / MUSCL / dissertação | 8 | 72,50 | 0,2646 | 0,2690 | 3,490 | 0,332 | 1,409 | 1,231 | 2,040 | 0,1746 | 1950 | 3 |
| D | BDF2 / MUSCL / dissertação | 8 | 73,61 | 0,2713 | 0,2752 | 3,616 | 0,343 | 1,449 | 1,251 | 2,155 | 0,1745 | 1996 | 11 |
| E | Euler / 1ª ordem / Burr | 7 | 77,19 | 0,2025 | 0,2043 | 2,681 | 0,260 | 1,209 | 1,279 | 1,808 | 0,2450 | 1312 | 0 |
| F | BDF2 / 1ª ordem / Burr | 7 | 78,57 | 0,2069 | 0,2091 | 2,776 | 0,269 | 1,241 | 1,306 | 1,887 | 0,2448 | 1275 | 16 |
| G | Euler / MUSCL / Burr | 8 | 78,01 | 0,2052 | 0,2088 | 2,813 | 0,269 | 1,217 | 1,302 | 1,781 | 0,2449 | 1731 | 14 |
| H | BDF2 / MUSCL / Burr | 7 | 79,28 | 0,2105 | 0,2139 | 2,916 | 0,284 | 1,255 | 1,327 | 1,863 | 0,2447 | 1771 | 7 |
@@DOE_EFFECTS
| Resposta | Média | t (BDF2) | h (MUSCL) | e (Burr) | t×h | t×e | h×e | t×h×e | Dispersão entre ciclos |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Y1 período (s) | 75,477 | +1,263 | +0,746 | +5,569 | -0,071 | +0,065 | +0,017 | +0,013 | 0,156 |
| Y2 excursão de p na base (bar) | 0,2390 | +0,0056 | +0,0054 | -0,0601 | +0,0001 | -0,0006 | -0,0007 | +0,0000 | 0,0006 |
| Y3 comprimento alagado (m) | 3,131 | +0,111 | +0,157 | -0,668 | +0,003 | -0,012 | -0,020 | +0,001 | 0,011 |
| Y4 α máx. | 0,3025 | +0,0116 | +0,0091 | -0,0639 | +0,0015 | +0,0006 | +0,0026 | +0,0015 | 0,0000 |
| Y5 Fr máx. | 1,330 | +0,039 | +0,005 | -0,199 | +0,000 | -0,003 | +0,007 | +0,003 | 0,000 |
| Y6 blowdown (s) | 8,410 | -0,521 | +0,272 | +0,579 | -0,005 | -0,010 | +0,001 | -0,026 | 0,125 |
| Y7 pico de gás (kg/s) | 0,001270 | +0,000024 | +0,000015 | +0,000066 | -0,000002 | +0,000002 | +0,000007 | +0,000001 | 0,000055 |
| Y8 pico de líquido (kg/s) | 1,976 | +0,100 | -0,032 | -0,282 | -0,002 | -0,020 | +0,007 | +0,004 | 0,030 |
| Y9 inventário médio de gás (kg) | 0,2097 | -0,0002 | -0,0001 | +0,0703 | +0,0000 | -0,0000 | -0,0000 | -0,0000 | 0,0000 |
| Y9 inventário médio de líquido (kg) | 81,96 | +0,05 | +0,03 | +0,17 | -0,00 | -0,01 | -0,00 | +0,00 | 0,00 |
| Y10 custo (s de CPU) | 1625 | -3 | +475 | -205 | +46 | +5 | -17 | -7 | 0 |
| formação (s) | 15,333 | -0,325 | -1,663 | -0,451 | -0,093 | -0,005 | -0,006 | +0,001 | 0,086 |
| produção (s) | 40,920 | +1,481 | +2,125 | +4,921 | +0,016 | +0,062 | +0,002 | +0,018 | 0,125 |
| penetração (s) | 10,814 | +0,628 | +0,012 | +0,519 | +0,012 | +0,019 | +0,020 | +0,020 | 0,125 |
@@DOE_COND
Efeito da EOS no período em cada esquema (E−A, F−B, G−C, H−D): 5,50, 5,60, 5,51, 5,66 s. Efeito do BDF2 com cada EOS (dissertação, Burr): 1,20, 1,33 s. Efeito do MUSCL com cada EOS: 0,73, 0,76 s. Resolução temporal dos eventos: 0,0624 s.
@@STAGES
| Caso | Formação (s) | Produção (s) | Penetração (s) | Blowdown (s) | Total (s) | Selado (s) | ΔM_g/ṁ_g0 (s) | p_gás no selo → desbloqueio (bar) | V_g (m³) | V_g Δp/(K ṁ_g0) (s) |
|---|---:|---:|---:|---:|---:|---:|---:|---|---:|---:|
| BBN 2010 | 14,3 | 47,3 | 10,5 | 8,3 | 80,4 | 61,6 | — | — | — | — |
| A | 16,50 | 36,69 | 10,25 | 8,25 | 71,69 | 53,19 | 53,13 | 2,7656 → 3,0220 | 0,06967 | 52,88 |
| B | 16,30 | 38,12 | 10,87 | 7,69 | 72,98 | 54,42 | 54,36 | 2,7577 → 3,0220 | 0,06969 | 54,53 |
| C | 14,94 | 38,81 | 10,25 | 8,50 | 72,50 | 53,75 | 53,75 | 2,7598 → 3,0211 | 0,06969 | 53,89 |
| D | 14,50 | 40,25 | 10,87 | 8,00 | 73,62 | 54,75 | 54,63 | 2,7562 → 3,0211 | 0,06968 | 54,65 |
| E | 16,06 | 41,56 | 10,75 | 8,81 | 77,19 | 57,62 | 57,63 | 2,8220 → 3,0207 | 0,06958 | 57,21 |
| F | 15,77 | 43,06 | 11,37 | 8,31 | 78,52 | 58,84 | 58,84 | 2,8153 → 3,0207 | 0,06961 | 59,17 |
| G | 14,50 | 43,62 | 10,75 | 9,11 | 77,98 | 58,12 | 58,13 | 2,8176 → 3,0200 | 0,06960 | 58,27 |
| H | 14,06 | 45,25 | 11,37 | 8,62 | 79,31 | 59,31 | 59,25 | 2,8153 → 3,0200 | 0,06959 | 58,93 |
| RA | 16,48 | 36,69 | 10,25 | 8,25 | 71,67 | 53,17 | 53,11 | 2,7656 → 3,0220 | 0,06967 | 52,87 |
| RE | 16,06 | 41,56 | 10,75 | 8,81 | 77,19 | 57,62 | 57,63 | 2,8220 → 3,0207 | 0,06958 | 57,21 |
| RF | 15,80 | 43,12 | 11,37 | 8,31 | 78,61 | 58,92 | 58,94 | 2,8162 → 3,0207 | 0,06960 | 58,89 |
| BBNP | 16,12 | 41,75 | 10,75 | 8,87 | 77,50 | 57,87 | 57,81 | 2,8204 → 3,0237 | 0,06943 | 57,90 |
@@PRESSURE
| Caso | p_base máx. (bar) | p_base mín. (bar) | ΔP (bar) | gravidade | atrito | inércia temporal | convectivo | soma | α médio do riser no mínimo | α médio máx. | α local máx. (s, m) | Fr máx. | j_l saída mín.–máx. (m/s) | j_g saída máx. (m/s) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|---:|---|---:|
| experimento | ≈ 3,1 | ≈ 2,55 | 0,51 | — | — | — | — | — | ≈ 0,5 (inferido) | — | — | — | — | — |
| BBN 2010 | 3,06 | 2,84 | 0,22 | — | — | — | — | — | — | — | 0,30 (topo) | — | 0,18–0,88 | 0,27 |
| A | 3,0582 | 2,7952 | 0,2630 | 0,2501 | 0,0008 | 0,0109 | 0,0006 | 0,2624 | 0,244 | 0,250 | 0,326 (12,42) | 1,408 | 0,145–0,954 | 0,318 |
| B | 3,0588 | 2,7897 | 0,2690 | 0,2558 | 0,0013 | 0,0108 | 0,0007 | 0,2686 | 0,249 | 0,255 | 0,336 (12,42) | 1,446 | 0,131–1,018 | 0,324 |
| C | 3,0617 | 2,7928 | 0,2690 | 0,2542 | 0,0002 | 0,0133 | 0,0007 | 0,2685 | 0,246 | 0,253 | 0,332 (12,42) | 1,409 | 0,136–0,944 | 0,321 |
| D | 3,0633 | 2,7880 | 0,2753 | 0,2585 | 0,0001 | 0,0152 | 0,0008 | 0,2746 | 0,249 | 0,257 | 0,343 (12,42) | 1,436 | 0,119–0,994 | 0,325 |
| E | 3,0573 | 2,8530 | 0,2043 | 0,1942 | 0,0010 | 0,0082 | 0,0005 | 0,2038 | 0,188 | 0,194 | 0,260 (12,42) | 1,208 | 0,210–0,836 | 0,239 |
| F | 3,0578 | 2,8486 | 0,2092 | 0,1992 | 0,0008 | 0,0083 | 0,0004 | 0,2088 | 0,193 | 0,198 | 0,268 (12,42) | 1,239 | 0,198–0,873 | 0,244 |
| G | 3,0602 | 2,8514 | 0,2088 | 0,1975 | 0,0003 | 0,0101 | 0,0005 | 0,2084 | 0,190 | 0,196 | 0,265 (12,42) | 1,207 | 0,201–0,823 | 0,243 |
| H | 3,0615 | 2,8477 | 0,2138 | 0,2010 | 0,0003 | 0,0115 | 0,0006 | 0,2133 | 0,193 | 0,199 | 0,277 (12,42) | 1,240 | 0,183–0,859 | 0,248 |
| RA | 3,0582 | 2,7953 | 0,2629 | 0,2501 | 0,0006 | 0,0110 | 0,0006 | 0,2623 | 0,245 | 0,250 | 0,326 (12,42) | 1,408 | 0,145–0,953 | 0,318 |
| RE | 3,0573 | 2,8531 | 0,2043 | 0,1942 | 0,0010 | 0,0082 | 0,0005 | 0,2038 | 0,188 | 0,194 | 0,260 (12,42) | 1,208 | 0,210–0,837 | 0,239 |
| RF | 3,0578 | 2,8488 | 0,2089 | 0,1986 | 0,0007 | 0,0088 | 0,0004 | 0,2085 | 0,193 | 0,198 | 0,269 (12,42) | 1,235 | 0,196–0,868 | 0,244 |
| BBNP | 3,0603 | 2,8529 | 0,2074 | 0,1971 | 0,0012 | 0,0080 | 0,0006 | 0,2069 | 0,190 | 0,197 | 0,263 (12,42) | 1,210 | 0,205–0,831 | 0,241 |
@@EIGEN
| U2 (adim.) | r₂ acústico: LAPACK | r₂: STRUCTURED | linha do gás de \|A\|: LAPACK | linha do gás: STRUCTURED | outras linhas (ambos) |
|---:|---:|---:|---:|---:|---:|
| 1e-36 | 1,0e+00 | 3,1e-16 | 3,3e+17 | 8,9e-13 | 1,3e-09 |
| 1e-30 | 1,0e+00 | 2,5e-16 | 3,3e+11 | 1,9e-12 | 1,3e-09 |
| 1e-26 | 1,0e+00 | 3,8e-16 | 3,3e+07 | 1,7e-12 | 1,3e-09 |
| 1e-20 | 9,9e-04 | 4,5e-16 | 3,3e+01 | 1,7e-12 | 1,4e-09 |
| 1e-16 | 4,2e-06 | 4,6e-16 | 3,4e-03 | 2,4e-12 | 1,4e-09 |
| 1e-12 | 4,5e-10 | 8,2e-16 | 3,4e-07 | 3,0e-12 | 7,9e-10 |
| 1e-08 | 6,6e-14 | 5,8e-16 | 5,2e-10 | 1,6e-12 | 6,2e-11 |
| 1e-04 | 1,1e-15 | 1,2e-15 | 2,5e-13 | 1,6e-13 | 3,1e-14 |
@@EXIT
| Corrida | passo | t (s) | φ | α_B | avanço além da face (mm) | líquido devolvido (g) | RH líquido (kg/m²s) | RH momento (Pa) | α da célula antes → depois |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| `X6204_ROB` | 2023 | 116,098 | -0,0792 | 0,6232 | 9,84 | 13,253 | 3,5e-13 | -2,0e-07 | 0,6726 → 0,6232 |
| `X6204B_ROB` | 1863 | 113,753 | -0,1109 | 0,5176 | 13,78 | 15,413 | 0,0e+00 | 2,1e-07 | 0,5750 → 0,5176 |
| `X6204B_ROB` | 3069 | 188,321 | -0,3883 | 0,6153 | 48,24 | 64,158 | 1,2e-13 | 3,7e-07 | 0,8542 → 0,6153 |
| `S_B_N101` | 697 | 41,608 | -0,3986 | 0,0875 | 49,51 | 9,364 | -1,2e-13 | 3,1e-07 | 0,1224 → 0,0875 |
| `S_B_N101` | 1862 | 113,726 | -0,0688 | 0,5295 | 8,54 | 9,780 | 0,0e+00 | -4,0e-07 | 0,5659 → 0,5295 |
| `S_B_N101` | (3 saídas) | | φ mín. -0,633 | | | | | máx. 4,0e-07 | |
| `S_D_N101` | 788 | 42,471 | -0,0290 | 0,1471 | 3,60 | 1,145 | 0,0e+00 | 2,5e-07 | 0,1514 → 0,1471 |
| `S_D_N101` | 2000 | 116,169 | -0,0009 | 0,6450 | 0,11 | 0,152 | -1,2e-13 | -1,1e-07 | 0,6456 → 0,6450 |
| `S_D_N101` | (3 saídas) | | φ mín. -0,109 | | | | | máx. 2,5e-07 | |
| `R_A_N51` | 1759 | 108,826 | -0,2216 | 0,0799 | 54,52 | 9,421 | -1,2e-13 | -1,8e-07 | 0,0977 → 0,0799 |
| `R_A_N51` | 2906 | 180,514 | -0,2294 | 0,0801 | 56,44 | 9,770 | -1,2e-13 | 2,4e-09 | 0,0984 → 0,0801 |
| `R_A_N51` | (10 saídas) | | φ mín. -0,229 | | | | | máx. 2,9e-07 | |
| `R_E_N51` | 718 | 43,764 | -0,2251 | 0,0436 | 55,37 | 5,216 | 1,2e-13 | 7,1e-08 | 0,0534 → 0,0436 |
| `R_E_N51` | 1947 | 120,576 | -0,2406 | 0,0597 | 59,20 | 7,640 | 0,0e+00 | -2,0e-07 | 0,0741 → 0,0597 |
| `R_E_N51` | (10 saídas) | | φ mín. -0,241 | | | | | máx. 4,7e-07 | |
| `S_E_N101` | 2161 | 131,804 | -0,4425 | 0,0544 | 54,97 | 6,467 | 0,0e+00 | -1,2e-07 | 0,0785 → 0,0544 |
| `S_E_N101` | 3457 | 209,354 | -0,3992 | 0,0529 | 49,59 | 5,676 | 0,0e+00 | -2,6e-07 | 0,0741 → 0,0529 |
| `S_E_N101` | (7 saídas) | | φ mín. -0,661 | | | | | máx. 2,6e-07 | |
| `S_H_N101` | 2031 | 115,909 | -0,2220 | 0,3744 | 27,58 | 22,321 | -5,9e-14 | -2,4e-07 | 0,4575 → 0,3744 |
| `S_H_N101` | 3381 | 195,774 | -0,3770 | 0,4428 | 46,83 | 44,836 | -1,8e-13 | 2,9e-09 | 0,6098 → 0,4428 |
| `S_H_N101` | (7 saídas) | | φ mín. -0,377 | | | | | máx. 2,4e-07 | |
@@RUNS_STATUS
| Corrida | Conjunto | Estado | t final (s) | Ciclos est. | T (s) | Observação |
|---|---|---|---:|---:|---:|---|
| `D8_A_N51` | | 0 COMPLETED | 800,00 |  |  |  |
| `D8_B_N51` | | 0 COMPLETED | 800,00 |  |  | bdf2_positivity_restarts=335 |
| `D8_C_N51` | | 0 COMPLETED | 800,00 |  |  |  |
| `D8_D_N51` | | 0 COMPLETED | 800,00 |  |  | bdf2_positivity_restarts=45 |
| `D8_E_N51` | | 0 COMPLETED | 800,00 | 7 | 77,187 |  |
| `D8_F_N51` | | 0 COMPLETED | 800,00 | 7 | 78,573 | bdf2_positivity_restarts=249 |
| `D8_G_N51` | | 0 COMPLETED | 800,00 | 8 | 78,008 |  |
| `D8_H_N51` | | 0 COMPLETED | 800,00 | 7 | 79,278 | bdf2_positivity_restarts=51 |
| `L_C_MC` | | 0 COMPLETED | 800,00 |  |  |  |
| `L_C_MINMOD` | | 0 COMPLETED | 800,00 |  |  |  |
| `L_G_MC` | | 0 COMPLETED | 800,00 |  |  |  |
| `L_G_MINMOD` | | 0 COMPLETED | 800,00 |  |  |  |
| `P_BBNP_N51` | | 0 COMPLETED | 800,00 |  |  | riser_head_exit_remaps=10 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 |
| `R0y_ASM` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_BDF2` | | 0 COMPLETED | 20,00 |  |  | bdf2_positivity_restarts=0 |
| `R0y_BEN_T30` | | 0 COMPLETED | 30,00 |  |  |  |
| `R0y_COUPLED` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_CS` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_DEFAULT` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_DELTA` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_DYN3` | | 0 COMPLETED | 6,00 |  |  |  |
| `R0y_IJU2` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_LIM18` | | 0 COMPLETED | 500,00 |  |  |  |
| `R0y_MEMO` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_NEWTONG` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_PICARD` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_PW` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_SPLIT` | | 0 COMPLETED | 20,00 |  |  |  |
| `R0y_SUB17` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 61,29 |  |  |  |
| `RSI_C` | | 0 COMPLETED | 130,00 |  |  | riser_head_exit_remaps=2 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 |
| `RSI_R` | | 0 COMPLETED | 130,00 |  |  | riser_head_exit_remaps=1 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 |
| `R_A_N51` | | 0 COMPLETED | 800,00 |  |  | riser_head_exit_remaps=10 riser_head_dissolved_no_jump=1 front_split_robust_starts_halvings=0 0 |
| `R_E_N51` | | 0 COMPLETED | 800,00 | 7 | 77,187 | riser_head_exit_remaps=10 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 |
| `R_F_N51` | | 0 COMPLETED | 800,00 | 7 | 78,570 | riser_head_exit_remaps=10 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 bdf2_positivity_restarts=281 |
| `R_H_N51` | | 0 COMPLETED | 800,00 | 7 | 79,231 | riser_head_exit_remaps=10 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 bdf2_positivity_restarts=45 |
| `SS_BBNP_N51` | | 0 COMPLETED | 100000,00 |  |  |  |
| `SS_ISO_N51` | | 0 COMPLETED | 100000,00 |  |  |  |
| `S_B_N101` | | 0 COMPLETED | 260,00 |  |  | riser_head_exit_remaps=3 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=80 0 bdf2_positivity_restarts=99 |
| `S_D_N101` | | 0 COMPLETED | 260,00 |  |  | riser_head_exit_remaps=3 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=936 0 bdf2_positivity_restarts=127 |
| `S_E_N101` | | 0 COMPLETED | 650,00 | 5 | 77,594 | riser_head_exit_remaps=7 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 |
| `S_F_N101` | | 0 COMPLETED | 650,00 | 5 | 80,054 | riser_head_exit_remaps=7 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 bdf2_positivity_restarts=246 |
| `S_G_N101` | | 0 COMPLETED | 650,00 | 5 | 78,056 | riser_head_exit_remaps=7 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 |
| `S_H_N101` | | 0 COMPLETED | 650,00 | 5 | 80,202 | riser_head_exit_remaps=7 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=80 0 bdf2_positivity_restarts=221 |
| `T_E_dt0.03125` | | 0 COMPLETED | 800,00 | 7 | 77,562 | riser_head_exit_remaps=10 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 |
| `T_E_dt0.125` | | 0 COMPLETED | 800,00 | 7 | 76,438 | riser_head_exit_remaps=10 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 |
| `T_F_dt0.03125` | | 0 COMPLETED | 800,00 | 7 | 78,195 | riser_head_exit_remaps=10 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 bdf2_positivity_restarts=423 |
| `T_F_dt0.125` | | 0 COMPLETED | 800,00 | 0 | 80,140 | riser_head_exit_remaps=10 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 bdf2_positivity_restarts=428 |
| `X3133_REPRO` | | 3133 ASSEMBLY | 113,84 |  |  | bdf2_positivity_restarts=39 |
| `X6200A_ROB2` | | 0 COMPLETED | 130,00 |  |  | riser_head_exit_remaps=2 riser_head_dissolved_no_jump=1 front_split_robust_starts_halvings=0 0 |
| `X6200B_NJ` | | 9621 PREPARE_DISSIPATION | 25,33 |  |  | riser_head_dissolved_no_jump=6 bdf2_positivity_restarts=0 |
| `X6200B_ROB` | | 9621 PREPARE_DISSIPATION | 25,33 |  |  | riser_head_exit_remaps=0 riser_head_dissolved_no_jump=6 front_split_robust_starts_halvings=0 0 bdf2_positivity_restarts=0 |
| `X6200_NJ` | | 0 COMPLETED | 40,00 |  |  | riser_head_dissolved_no_jump=1 |
| `X6204B_ROB` | | 0 COMPLETED | 200,00 |  |  | riser_head_exit_remaps=2 front_split_robust_starts_halvings=64 0 bdf2_positivity_restarts=94 |
| `X6204_DBG` | | 6204 RISER_HEAD | 115,23 |  |  | bdf2_positivity_restarts=58 |
| `X6204_DBG2` | | 6204 RISER_HEAD | 115,23 |  |  | bdf2_positivity_restarts=58 |
| `X6204_ROB` | | 0 COMPLETED | 125,00 |  |  | riser_head_exit_remaps=1 front_split_robust_starts_halvings=396 0 bdf2_positivity_restarts=58 |
| `X9623_DBG` | | 9623 PREPARE_DISSIPATION | 28,40 |  |  | bdf2_positivity_restarts=22 |
| `X9623_REPRO` | | 9623 PREPARE_DISSIPATION | 28,40 |  |  | bdf2_positivity_restarts=22 |
| `X9623_SGR2` | | 0 COMPLETED | 60,00 |  |  | bdf2_positivity_restarts=49 |
| `XB_N101_REMAP` | | 6204 RISER_HEAD | 187,48 |  |  | riser_head_exit_remaps=2 bdf2_positivity_restarts=72 |
| `XD_N101_FIX` | | 6204 RISER_HEAD | 115,23 |  |  | bdf2_positivity_restarts=58 |
| `XF_BDF2_130` | | 0 COMPLETED | 130,00 |  |  | riser_head_exit_remaps=2 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 bdf2_positivity_restarts=22 |
| `XF_BE_130` | | 0 COMPLETED | 130,00 |  |  | riser_head_exit_remaps=2 riser_head_dissolved_no_jump=0 front_split_robust_starts_halvings=0 0 |
| `XR_BDF2_a05` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 0,63 |  |  | bdf2_positivity_restarts=0 |
| `XR_BE_a05` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 0,67 |  |  |  |
| `XR_BE_a50` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 0,67 |  |  |  |
| `XR_MUSCL_a05` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 0,66 |  |  |  |
| `XR_P214000_REF` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 2,13 |  |  |  |
| `XR_P214000_a05` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 2,13 |  |  |  |
| `XR_P218000_REF` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 1,36 |  |  |  |
| `XR_P218000_a05` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 1,36 |  |  |  |
| `XR_REFUSE` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 0,57 |  |  |  |
| `XR_RES_BDF2` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 0,50 |  |  | bdf2_positivity_restarts=0 |
| `XR_RES_BE` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 0,57 |  |  |  |
| `XR_RES_MUSCL` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 0,56 |  |  |  |
| `X_FLUXUP_LAPACK` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 59,99 |  |  |  |
| `X_FLUXUP_SGR` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 59,99 |  |  |  |
| `X_FLUX_LAPACK` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 60,00 |  |  |  |
| `X_FLUX_SGR` | | 6000 NEWTON_GLOBALIZATION_FAILURE | 60,00 |  |  |  |

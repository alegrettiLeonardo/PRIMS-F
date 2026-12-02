# R27.6 — Referências (páginas conferidas nesta rodada nos PDFs fornecidos; PDFs não versionados)

| REFERÊNCIA | PÁGINA | EQUAÇÃO | HIPÓTESES | DOMÍNIO | APLICABILIDADE AO PRIMS-F |
|---|---|---|---|---|---|
| Barnea, D.; Taitel, Y. (1992) Structural and interfacial stability of multiple solutions for stratified flow. Int. J. Multiphase Flow 18(6) 821–830 | 822 | [1]–[4]: modelo de dois fluidos; F = −τ_L S_L/(A R_L) + τ_G S_G/(A R_G) + τ_i S_i/A (1/R_L + 1/R_G) − (ρ_L − ρ_G) g sin β | incompressível, isotérmico, sem tensão superficial, equilíbrio F = 0 | estratificado, tubo inclinado | **Direta**: R do PRIMS-F (Burr eq. 8) = F × A/(πD), com u_i = f(Re_l) u_l em vez de U_L; mesmas S, D_h |
| idem | 822 | [5]–[9]: τ com C = 16/0,046, n = 1/0,2; f_i = 0,014 (Cohen & Hanratty) | — | — | PRIMS-F: f_i = 0,0142; atrito de parede laminar/Chen com faixa 2000–2300 (diferença documentada) |
| idem | 823 | [12] critério VKH: (C_V − C_IV)² + ρ_Lρ_G(U_G − U_L)²/(ρ² R_L R_G) − (ρ_L − ρ_G) g cos β A/(ρ A′_L) < 0 → instável; ρ = ρ_L/R_L + ρ_G/R_G | análise linear do modelo de dois fluidos completo | ondas longas | Implementado como diagnóstico (`stratified_kh_margins`, IKH = termo sem (C_V − C_IV)²) |
| idem | 823 | [13] C_V = (∂F/∂R_L)/[(∂F/∂U_GS) − (∂F/∂U_LS)] | — | — | **C_V = λ₂ do PRIMS-F** (verificado: 1,4502 m/s nas duas vias) |
| idem | 825 | [14] C_IV = (ρ_L U_L R_G + ρ_G U_G R_L)/(ρ_L R_G + ρ_G R_L) | — | — | idem |
| idem | 825 | [17] ∂F/∂R_L > 0 (estabilidade estrutural); [18] C_K = C_V > 0 | escoamento cocorrente, gás quase estacionário | — | F_RL calculado; negativo ao longo da onda 1 de T3C11 |
| idem | 826 | velocidade negativa do líquido destrói a estrutura cocorrente → golfada (B&T 1990) | — | — | T3C11: u_l < 0 em p ≈ 2,52 ao longo da onda 1 |
| idem | 828 | modelo combinado (Barnea 1991a): dentro de VKH estratificado; entre VKH e IKH ondas de rolo (h_L/D < 0,5) ou golfada (h_L/D > 0,5); fora de IKH não estratificado | — | μ_L < 100 cP para equivalência com T&D | Classificador de `stratified_stability='BARNEA1991'` e do mapa |
| Taitel, Y.; Dukler, A. E. (1976) A model for predicting flow regime transitions in horizontal and near horizontal gas-liquid flow. AIChE J. 22(1) 47–55 | 49 | (2)–(9): equilíbrio do estratificado, X, Y | u_G ≫ u_i | horizontal e quase horizontal | Mesma base geométrica |
| idem | 50 | (24) C₂ = 1 − h_L/D; (25) F²[ũ_G dÃ_L/dh̃_L/(C₂² Ã_G)] ≥ 1 → transição S → I/AD; (26) F = √(ρ_G/(ρ_L − ρ_G)) u_G^s/√(D g cos α) | KH de amplitude finita (onda solitária) | estratificado → intermitente/anular | X_TD em `stratified_kh_margins` |
| Barnea, D. (1987) A unified model for predicting flow-pattern transitions for the whole range of pipe inclinations. Int. J. Multiphase Flow 13(1) 1–12 | 1–12 (não reconferida página a página nesta rodada) | critérios de transição unificados (estratificado: T&D) | — | todas as inclinações | Contexto; não implementado |
| Burr, K. P. et al. (fechamento do PRIMS-F, eq. 8) | — (fonte das rodadas anteriores) | equilíbrio estratificado | — | oleoduto | Já implementado (origem do R) |
| Whitham, G. B. (1974) Linear and Nonlinear Waves — onda cinemática entre as ondas dinâmicas | não conferida (não fornecida; não citada por B&T nas páginas lidas) | — | — | — | Interpretação de VKH < 0 nas células aceitas (equivalente algébrico de [12]) |

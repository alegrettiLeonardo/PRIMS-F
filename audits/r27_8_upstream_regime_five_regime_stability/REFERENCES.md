# R27.8 — Referências

Usadas nesta rodada. Onde a página não foi conferida nesta rodada, está indicado. Nenhum texto protegido foi transcrito.

1. Baliño, J. L., Burr, K. P., Nemoto, R. H. (2010). Modeling and simulation of severe slugging in air–water pipeline–riser
   systems. *International Journal of Multiphase Flow* 36, 643–660. Definições SS1/SS2/SS3/OSC (seção 1), dados das
   Tabelas 3–5 (universo de 54 casos), comprimento do riser s_t (p. 654), limite do modelo 1-D para SS3 × OSC
   (pp. 656–657). Usada no classificador congelado e em `EXPERIMENTAL_UNIVERSE_41_54.csv`.
2. Taitel, Y., Dukler, A. E. (1976). A model for predicting flow regime transitions in horizontal and near horizontal
   gas–liquid flow. *AIChE Journal* 22(1), 47–55. Critério de estabilidade do estratificado (forma C₂ = 1 − h_L/D,
   verificada em `TAITEL_DUKLER_LIQUID_LEVEL_AUDIT.md`).
3. Bendiksen, K. H. (1984). An experimental investigation of the motion of long bubbles in inclined tubes. *International
   Journal of Multiphase Flow* 10(4), 467–483. Relação de deriva do riser (opções `bendiksen_form='B1984'`).
4. Barnea, D., Taitel, Y. (1992/1993). Critérios de estabilidade de Kelvin–Helmholtz invíscido e viscoso do estratificado
   (usados pelo diagnóstico `stratified_stability` da R27.6; página não conferida nesta rodada).
5. Shi, H. et al. (2005). Drift-flux modeling of
   two-phase flow in wellbores. *SPE Journal* (volume/páginas não conferidos nesta rodada). Perfil de limite do gás (`drift_gas_limit='SHI_PROFILE'`).
6. Wordsworth, C. et al. (1998). Multiphase flow behaviour in a
   catenary shaped riser. Relatório CALtec/Cranfield (fonte dos regimes experimentais citados por [1]; não consultado
   diretamente nesta rodada).
7. Bøe, A. (1981). Severe slugging characteristics; Part I: Flow regime for severe slugging. Critério de estabilidade
   pneumática usado em `UPSTREAM_CAPACITANCE_BOE.csv` (fórmula tomada da literatura secundária; página não conferida).
8. Celik, I. B. et al. (2008). Procedure for estimation and
   reporting of uncertainty due to discretization in CFD applications. *Journal of Fluids Engineering* 130(7), 078001.
   Regras de Richardson/GCI pré-registradas em `CLASSIFIER_SENSITIVITY.md` §2.4.
9. Oleinik, O. A. (1957/1963). Condição de entropia para leis de conservação escalares (choque admissível para fluxo
   côncavo/convexo), usada na redução escalar de `SEALED_FACE_CRITERION.md` §2.

Referências internas: auditorias R27.4–R27.7 em `audits/` (em especial `r27_5_stratified_closure_acoustic_wave/`, que
introduziu a curva INTEGRAL e `junction_h7r_scale`).

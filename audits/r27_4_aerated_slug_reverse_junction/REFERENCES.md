# R27.4 — Referências usadas nesta rodada

Sem nova revisão bibliográfica (as tabelas da R27.3 continuam válidas: `audits/r27_3_…/LITERATURE_APPLICABILITY.md`,
`REFERENCES.md`). Nenhuma referência nova foi anexada a esta rodada; Evje & Flåtten (2007), Flåtten & Munkejord (2006),
Romate (1998), Malekzadeh et al. (2012), Montgomery (2002), a dissertação do PRIMS-F, o texto de Burr e o relatório
CALtec CR 6820 **não foram localizados** nos diretórios científicos acessíveis (busca da R27.3; nada novo).

| Referência | Página | Equação | Hipóteses | Domínio | Limitações | Correspondência Fortran |
|---|---|---|---|---|---|---|
| Bendiksen (1984), Int. J. Multiphase Flow 10, 467–483 | (conferido na R27, adendo `c0344b1`) | `u_b = C₀ u_m + u_d(θ)`, `C₀(Fr)` | bolha alongada em tubo inclinado; líquido nos dois sentidos | −30° … 90° | uma bolha; não golfada aerada distribuída | `bendiksen_family_si`; espelho `BENDIKSEN_MIRROR` (H4R, H7R) — invariância por reflexão em `H4R_PHYSICAL_ADMISSIBILITY.md` |
| Shi et al. (2005), SPE J. 10, 24–33 | (R27.2) | perfil `C₀(α)` → 1 | poços de grande diâmetro | — | adaptado (`SHI_PROFILE`) | `drift_q_si`; concavidade de `α u_g` verificada só para `SHI_PROFILE` |
| Baliño, Burr & Nemoto (2010), IJMF 36, 643–660 | 643–644, 654, 656–657; Tab. 3–5 | definições SS1/SS2/SS3, `L_s` | bancada ar–água | casos T3/T4 | separador não descrito | `r26_classify.py` (congelado) |
| Cordier, Degond & Kumbaro (2013) | PDF p. 18–19 | difusão adaptativa | dois fluidos | — | não adotado | — |
| Gastaldo, Herbin & Latché (2010) | p. 256, 279 | (2.7), Lema B.1 | *upwind* implícito | — | base da positividade de `BOUND` | `BOUND_ACTIVE_SET_QUALIFICATION.md` |
| Teoria clássica de leis de conservação escalares (Oleinik) | — | envelope convexo para `u_L < u_R` | fluxo escalar a j fixo | onda de vazio da face selada | j invariante só no limite incompressível | `seal_riser_ok`, `SEALED_FACE_CRITERION.md` |
| Atrito de Fanning (16/Re; transição 2000–2300; turbulento) | — | — | escoamento estratificado | — | apenas C⁰ nos comutadores — causa da falha de T3C11 a 102,165 s | `mod_void_helpers.f90`, `module_closure_law.f90` |

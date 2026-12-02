# R27.2 — Referências

PDFs não versionados (direitos autorais); pasta `C:\Users\leonardoab\Documents\Leonardo\multiPhaseFlow\`. SHA-256 das
cópias consultadas na R27.1 (`audits/r27_1_mathematical_consolidation/REFERENCES.md`), inalteradas.

| referência | arquivo | uso na R27.2 | conferido no PDF |
|---|---|---|---|
| Shi et al. (2005), *Drift-flux modeling of two-phase flow in wellbores*, SPE J. 10(1) 24–33, DOI 10.2118/84228-PA | `shi2005.pdf` (`d75e9247…`) | `SHI2005` fiel e `SHI_PROFILE` | sim: eqs. 1–15 (pp. 25–26), 20–25 (pp. 27–29), 26–28 e parâmetros (p. 30), Figs. 3, 10, 11 |
| Bendiksen (1984), Int. J. Multiphase Flow 10(4) | `bendiksen1984.pdf` (`cf045807…`) | base dos ramos (`B1984`, regra descendente) | R27.1 |
| Baliño, Burr & Nemoto (2010), Int. J. Multiphase Flow 36 | rodadas anteriores | forma BBN; seção 6 e Fig. 9 (separador) | R27.1 (seção 6 lida para o contrato do topo) |
| Evje & Flåtten (2007), SIAM J. Appl. Math. 67(2) | `evje2007.pdf` | onda material com `g_α ≠ 0`; ressonância em `λ = 0` | R27.1 |
| Fabre et al. (1990), SPE Prod. Eng. 5(3) | `fabre1990.pdf` (`72b578f8…`) | separador "sem sifonamento"; limite α = 1/C0 | R27.1 |
| Masella et al. (1998), Int. J. Multiphase Flow 24(5) | `masella1998.pdf` | célula de gás na saída do modelo de deriva | R27.1 |
| Romate (1998), Comput. Fluids 27(4) | `romate1998.pdf` | matriz de Roe de caminho; HLL como alternativa | R27.1 |
| Banda, Herty & Ngnotchouye (2015), J. Comput. Appl. Math. 276 | `banda2015.pdf` | acoplamento em junção com sinal fixo de `λ₂` | R27.1 |
| Malekzadeh et al. (2012) e tese de Malekzadeh (2012) | `malekzadeh2012.pdf`, `Thesis_Reza_Malekzadeh.pdf` | classificação SS1/SS2/SS3; forma OLGA (fonte secundária) | R27.1 |
| Mokhatab (2007), Pet. Sci. Technol. 25(6) | `mokhatab2007.pdf` | trecho horizontal no topo de riser em catenária | R27.1 |

**Não disponíveis** (registrado, não inventado): Montgomery (2002) completo (só usado nas rodadas R24/R25 via
`Downloads\Montgomery_Thesis_2002.pdf`, não relido aqui), Chexal–Lellouche (1992) e Ozaki–Hibiki (2015) não consultados
nesta rodada; **CALtec CR 6820 vol. I–III e Wordsworth et al. (1998) não localizados** (busca em Documents, Downloads,
Desktop); Flåtten & Munkejord (2006) lido na R18 (Numdam), não relido.

Tabela `K_u(D̂)`: os nós usados (0; 1,0; 2,1; 2,5; 2,8; 3,0; 3,2 em D̂ = 2; 4; 10; 14; 20; 28; 50) são os da descrição
do ECLIPSE da curva de Wallis & Makkenchery reproduzida na Fig. 3 de Shi; conferidos com a figura apenas visualmente.

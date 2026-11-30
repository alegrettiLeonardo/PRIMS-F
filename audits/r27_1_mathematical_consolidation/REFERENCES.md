# R27.1 — Referências

Os PDF **não são versionados** (direitos autorais). Ficam em `C:\Users\leonardoab\Documents\Leonardo\multiPhaseFlow\`;
aqui só o nome do arquivo e o SHA-256 da cópia consultada. Citações nos documentos da rodada são paráfrases, com número
de equação/página apenas quando conferido no PDF.

| referência | arquivo | SHA-256 | uso na R27.1 |
|---|---|---|---|
| Bendiksen, K. H. (1984). An experimental investigation of the motion of long bubbles in inclined tubes. *Int. J. Multiphase Flow* 10(4), 467–483. | `bendiksen1984.pdf` | `cf04580790813522b2e1c31e89b7a2f668d4202723d8688fb327828377a5f0ff` | forma `B1984`, Tabela 1 (41 ajustes), intervalos de `Fr`, regra descendente `C0 = 0,98`, estagnação em −5° |
| Evje, S.; Flåtten, T. (2007). On the wave structure of two-phase flow models. *SIAM J. Appl. Math.* 67(2). | `evje2007.pdf` | `a296f2b349b55c71bfef6c4bfbf8df47a1d0080d408d19889cb362fdfc4cc0a6` | polinômio característico do modelo de deriva (eq. 60), ondas sônicas (67, 113), onda material (108), singularidade (161), ressonância quando um autovalor cruza zero (Remark 7) |
| Fabre, J.; Peresson, L. L.; Corteville, J.; Odello, R.; Bourgeois, T. (1990). Severe slugging in pipeline/riser systems. *SPE Production Engineering*, 5(3). | `fabre1990.pdf` | `72b578f83a7eba6c1d3334fc2be10d7102ff31f1c7e1b53f2d8cdb42d4577a2a` | invariante `k = ρ_g α/(C0 α − 1)`, limite α = 1/C0 = 0,83, velocidade negativa do líquido no nível, separador sem sifonamento |
| Romate, J. E. (1998). An approximate Riemann solver for a two-phase flow model with numerically given slip relation. *Computers & Fluids* 27(4). | `romate1998.pdf` | `153d81c7a2394062e480b0b9269e51eea41f3cfc71606be8f88a6c0291f5ae07` | matriz de Roe por integral de caminho sem garantia de autovalores reais (mecanismo do 8011); HLL como alternativa que preserva positividade |
| Shi, H.; Holmes, J. A.; Durlofsky, L. J.; Aziz, K.; Diaz, L. R.; Alkaya, B.; Oddie, G. (2005). Drift-flux modeling of two-phase flow in wellbores. *SPE Journal* 10(1). | `shi2005.pdf` | `d75e9247bf59306680e5196af6a08c89088b72b299b65c96352bf4d46756869b` | perfil `C0(α)` com `αC0 ≤ 1`, condição `B < (2−A)/A`, `Ud → 0` em α → 1 (limite de gás candidato) |
| Masella, J. M.; Tran, Q. H.; Ferre, D.; Pauchon, C. (1998). Transient simulation of two-phase flows in pipes. *Int. J. Multiphase Flow* 24(5). | `masella1998.pdf` | `465e73b929410f0671346f1a1e066942cb583a5f2ac8ac65c32d2fa23433ae4c` | saída do modelo de deriva e retorno de líquido; célula fictícia de gás na saída; autovalor cinemático do modelo sem onda de pressão |
| Mokhatab, S. (2007). Severe slugging in a catenary-shaped riser: experimental and simulation studies. *Petroleum Science and Technology* 25(6). | `mokhatab2007.pdf` | `36aa7834d5cc0285125a9938eb4529b004b62e8377b3c52b45e0e90a515f5ce9` | riser em catenária; trecho horizontal de 3 m no topo para evitar retorno excessivo de líquido; sensibilidade à pressão de saída |
| Banda, M. K.; Herty, M.; Ngnotchouye, J. M. T. (2015). On linearized coupling conditions for a class of isentropic multiphase drift-flux models at pipe-to-pipe intersections. *J. Comput. Appl. Math.* 276. | `banda2015.pdf` | `7ccae79183717489d9d55f404acd14ff7b3feb4499469707a0f9f2655bb4e59d` | condições de acoplamento em junção (fluxos de massa por fase e de quantidade de movimento); boa colocação local em região subsônica com sinal fixo de `λ₂` |
| Malekzadeh, R.; Henkes, R. A. W. M.; Mudde, R. F. (2012). Severe slugging in a long pipeline–riser system: experiments and predictions. *Int. J. Multiphase Flow* 46. | `malekzadeh2012.pdf` | `8f9db5c431bc69c5f8fac12e4408e301150d476fba7296177807a55246e027b2` | classificação SS1/SS2/SS3 e critérios de estabilidade (contexto) |
| Malekzadeh, R. (2012). *Severe slugging in gas–liquid two-phase pipe flow*. Tese, TU Delft. | `Thesis_Reza_Malekzadeh.pdf` | `f74678f8fec9c618b80a607fae70a0acb3d70708b6dc7776523bbdc73119db88` | fonte **secundária** da forma OLGA (eqs. 3.21–3.22) e da correlação de Weber (eq. 2.39) |
| Baliño, J. L.; Burr, K. P.; Nemoto, R. H. (2010). Modeling and simulation of severe slugging in air–water pipeline–riser systems. *Int. J. Multiphase Flow* 36. | (rodadas anteriores; ver `audits/r27_catenary_qualification/REFERENCES.md`) | — | forma `BBN` (eqs. 32–36), referência da baseline R26 |

Dados bibliográficos (volume, número, lista completa de autores) de todas as linhas exceto Bendiksen (1984) foram
escritos sem conferência contra a página de rosto do PDF; conferir antes de citar em publicação. Os números de equação
citados nos documentos da rodada foram lidos nos PDF.

Não consultado nesta rodada: Bendiksen et al. (1991, OLGA) no original — a forma atribuída ao OLGA vem da tese de
Malekzadeh; Weber (1981) no original — idem.

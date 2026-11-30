# Referências da R27

Situação de acesso: **LIDA** (texto consultado nesta rodada ou em rodada anterior com o trecho citado), **CITADA** (usada
pelo conteúdo de outra fonte lida), **INDISPONÍVEL** (tentativa registrada).

| Referência | Uso na R27 | Situação |
|---|---|---|
| Baliño, J. L., Burr, K. P., Nemoto, R. H. (2010). Modeling and simulation of severe slugging in air–water pipeline–riser systems. *Int. J. Multiphase Flow* 36, 643–660. DOI 10.1016/j.ijmultiphaseflow.2010.04.003 | Eqs. (25)–(38) (deriva, Bendiksen impresso, características); definições SS1–SS3/OSC (p. 643–644, 656–657); Tabelas 3–4 (41 casos); geometria do aparato (domínio de aplicação) | LIDA (PDF local `Documents/Leonardo/PRIMS-F/`, p. 5 do PDF para as Eqs. 32–36) |
| Bendiksen, K. H. (1984). An experimental investigation of the motion of long bubbles in inclined tubes. *Int. J. Multiphase Flow* 10(4), 467–483. DOI 10.1016/0301-9322(84)90057-0 | conferência de P2.1 (`FAMILY_A_BENDIKSEN.md` § 1): Eq. 1, 5, 10–12, 17; Tabela 1 (p. 472); Figs. 11–13 (p. 475–476); recomendações (p. 476); natureza contínua da transição (p. 477); incerteza 2–4 % (p. 471) | **LIDA** após o fechamento da rodada: PDF fornecido pelo usuário em 2026-11-30 (`Documents/Leonardo/multiPhaseFlow/bendiksen1984.pdf`, SHA-256 `cf045807…7a5f0ff`; não versionado). Na rodada, o repositório da Universidade de Oslo (handle 10852/48939) devolvera HTTP 403 |
| Montgomery, J. A. (2002). Severe slugging and unstable flows in an S-shaped riser. PhD thesis, Cranfield University | Eqs. (5.43)–(5.48): forma de Bendiksen com sen²θ e Fr em U_SL (variante distinta, `closure_riser=4`) | LIDA (`Downloads/Montgomery_Thesis_2002.pdf`, p. 151 impressa) |
| Burr, K. P. Sistema oleoduto–riser (notas do modelo matemático) | formulação conservativa (duas massas + momento da mistura), preservada | LIDA em rodadas anteriores (`Downloads/sistema_oleoduto_riser.pdf`) |
| Dissertação de Leonardo (`Dissertacao_Leonardo.pdf`) | EOS, parâmetros dos decks | LIDA em rodadas anteriores |
| Nemoto, R. H. (2008). Dissertação de mestrado, EPUSP (Apêndice B: código do modelo de Baliño) | rotina `CDUD_DRIFT`: transição linear Fr 3,495–3,505 (origem de `bendiksen_transition='LINEAR'`) | LIDA na R15 (PDF local escaneado; sem texto extraível nesta rodada) |
| Malekzadeh, R., Henkes, R. A. W. M., Mudde, R. F. (2012). Severe slugging in a long pipeline–riser system: experiments and predictions. *Int. J. Multiphase Flow*. DOI 10.1016/j.ijmultiphaseflow.2012.06.004 | contexto de validação (não usado em cálculo nesta rodada) | disponível localmente; não relido |
| Chexal, B. et al. (1992). Void fraction technology for design and analysis (EPRI) / artigo de 1992 | domínio do Chexal (fora do conjunto qualificado; R15/R26) | LIDA em rodadas anteriores |
| Ozaki, T., Hibiki, T. (2015) | correlação de feixes de barras — **não aplicada ao riser** (geometria incompatível, conforme o próprio enunciado da rodada) | não usada |
| Wordsworth, C., Das, I., Loh, W. L., McNulty, G., Lima, P. C., Barbuto, F. (1998). Multiphase flow behaviour in a catenary shaped riser. CALtec report | definições SS1/SS2/SS3/OSC citadas por BBN 2010 | CITADA (via BBN 2010) |
| Filippov, A. F. (1988). *Differential Equations with Discontinuous Righthand Sides*. Kluwer | interpretação da faixa LINEAR como regularização de uma relação constitutiva descontínua (discussão, não implementado) | CITADA |
| Clarke, F. H. (1983). *Optimization and Nonsmooth Analysis*. Wiley | jacobiano generalizado nas quinas da transição (discussão) | CITADA |

Nenhuma correlação foi trocada, ajustada ou escolhida por proximidade com o experimento nesta rodada.

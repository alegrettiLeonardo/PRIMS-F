# PRIMS-F — Rodada 15: Chexal em toda a faixa publicada e transmissão conservativa unificada

**Data:** 24/11/2026. **Worktree/branch:** `PRIMS-F-ss1-mesh-20261123` / `implementation/ss1-mesh-muscl-countercurrent-20261123`.
**Base:** `89045ab` (fim da rodada 14). `main` (`f3717dd`) e PR #5 intocados; nenhum push ou merge.
**Código do solver:** não foi alterado. O binário reconstruído do HEAD tem o mesmo hash da rodada 14 (`ea3fddf7…`).
**Evidência:** `validation/diagnostics/ss1_mesh_20261123/evidence/r15/` e `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r15/`.

## Resumo

Não há ciclo de intermitência severa nesta rodada. O que mudou foi o diagnóstico dos dois bloqueios:

1. **A implementação do Chexal–Lellouche confere com o artigo de 1992 em precisão de máquina** (18 536 estados, erro relativo ≤ 3,8e-16) e com o código EPRI-PCLV reproduzido por Nemoto (≤ 9,8e-15 fora de dois conjuntos de fronteira). Não falta nenhum ramo publicado aplicável a ar–água. Por isso **`CHEXAL_FULL_RANGE` não foi criado**: seria o fechamento atual com outro nome.
2. **A recusa 1071 ocorre exatamente em u_l = 0** numa célula a 16,9° da vertical. A origem é a restrição do próprio artigo (contracorrente só em tubo vertical, p. 262), aplicada pela guarda do PRIMS-F. O código EPRI-PCLV não tem essa guarda, mas a sua continuação não serve a um solver conservativo: C3 cai de 2 para 1 dentro de |j_l| < 1e-3 m/s, e 56 % da faixa de U₃ abaixo da reversão fica comprimida em |u_l| < 2e-4 m/s.
3. **A falha do Bendiksen em 56,8 s não é uma configuração de onda ausente.** É a frente de acumulação de líquido saindo da face da junção e alagando a última célula do oleoduto. O comprimento alagado é o mesmo em N51 e N101 no mesmo instante, e as duas malhas recusam quando a última célula está 87 % cheia. A leitura da rodada 14 ("falta uma rarefação transônica") fica corrigida.
4. O caminho para ciclos passa por **deixar essa frente andar dentro do oleoduto**. O texto de Burr já prevê o mecanismo: troca do fechamento estratificado pelo de deriva quando a Eq. (15) é violada. Isso não foi implementado.

Não executado nesta rodada: globalização de Newton e reinício do BDF2 (P1.4), `CHEXAL_MODIFIED` (P1.3), protótipo da interface generalizada (P1.2) e campanhas novas (P2).

## 1. Referências consultadas

| # | Referência | Lida nesta rodada | Papel | Domínio e limite relevante |
|---|---|---|---|---|
| 1 | K. P. Burr, *Modelagem Unidimensional de Sistema Oleoduto-Riser*, 15 p. (`sistema_oleoduto_riser.pdf`, sha `9f115779…`) | inteira | **equações fundamentais**: massa do líquido e do gás e momento da mistura **com inércia**, Eqs. (1)–(3) e (16)–(18); fechamento Φ = 0 | oleoduto: estratificado, Eq. (8), ou deriva (Bhagwat–Ghajar), Eq. (14), com transição pela Eq. (15); riser: deriva com Bendiksen, Eq. (23) |
| 2 | Dissertação (`Dissertacao_Leonardo.pdf`, sha `dcc6c069…`) | **não relida**; ver `BENCHMARK_REFERENCE.md` | parâmetros D e tabelas de casos | o arquivo `_rev` citado no pedido não foi localizado |
| 3 | Chexal, Lellouche, Horowitz & Healzer, *A void fraction correlation for generalized applications*, Prog. Nucl. Energy 27 (1992) 255–295 (sha `b0b6b68f…`) | Seções 2–3, Apêndice A | **fechamento** C₀ e V_gj | ar–água: 1–6,8 bar, D 0,01–0,305 m (Tabelas 1-1 e 5-1); contracorrente **só vertical** (p. 262); horizontal só cocorrente com fluxos positivos (p. 264); sem dado de contracorrente fora da linha CCFL (p. 270) |
| 4 | R. H. Nemoto, TCC EPUSP 2008, 56 p. (sha `dbdabf67…`) | inteira, com Apêndices B e C | **método numérico** (NPW, características) e listagens Fortran do Bendiksen e do EPRI-PCLV | Chexal usado com **C_d e U_d médios no riser** (§3.4), adotados só para obter convergência |
| 5 | Kinoshita, Schlegel & Hibiki, J. Nucl. Sci. Technol. (2019), DOI 10.1080/00223131.2019.1700843 (sha `e75b5ca5…`) | inteira | **evidência e crítica**: erros compensatórios entre C₀ e V_gj do Chexal (§2.2.1) | modifica **Clark et al.** para **feixes de varetas** 8×8; não se aplica a tubo circular |
| 6 | Ozaki & Hibiki, Prog. Nucl. Energy 83 (2015) | **não localizada nesta sessão**; ver `CHEXAL_1992_SCOPE.md` §5 | feixes de varetas | — |
| 7 | Baliño, Burr & Nemoto, Int. J. Multiphase Flow 36 (2010) 643–660 (sha `ce04a2d1…`) | inteira | **modelo NPW publicado e dados**: Eqs. (32)–(36) do Bendiksen, Tabelas 3–5 de Wordsworth et al. | riser sem inércia; oleoduto concentrado com frente de acumulação x(t), Eqs. (1)–(6) |
| 8 | Malekzadeh, Henkes & Mudde, Int. J. Multiphase Flow 46 (2012) 9–21 (sha `817ccd18…`) | só a p. 9 | **evidência experimental**: riser vertical de 45 mm, ar–água | o resumo descreve o retorno do líquido à base do riser depois da expulsão |
| 9 | Montgomery (2002), tese | **não localizada nesta sessão** | — | — |

Três conferências que fecham pendências anteriores:

- **Bendiksen (pendência P0.2 da rodada 14).** As Eqs. (32)–(36) de Baliño et al. (2010), p. 647, foram lidas no PDF e coincidem com `module_closure_law.f90` (linhas 325–331): C_d = 1,05 + 0,15 sen θ e U_d = √(gD)(0,35 sen θ + 0,54 cos θ) para Fr_j < 3,5; C_d = 1,2 e U_d = 0,35 √(gD) sen θ para Fr_j ≥ 3,5. A conferência contra Baliño et al. passa a **PASS**. O artigo original de Bendiksen (1984) continua indisponível.
- **O código original não tem o salto em Fr = 3,5.** A listagem do Apêndice B de Nemoto (rotina `CDUD_DRIFT` do modelo de Baliño) interpola linearmente os dois ramos entre Fr = 3,495 e 3,505. O artigo de 2010 imprime a troca abrupta, que é o que o PRIMS-F implementa. A faixa de U₃ sem ramo apontada na rodada 14 existe na forma impressa, não no código original. Nada foi alterado.
- **SS1 = caso 2 da Tabela 3 de Baliño et al. (2010), p. 653.** P_s = 2,08 ± 0,03 bar a; 19,7 °C; j_g0 = 0,11 ± 0,01 e j_l0 = 0,528 ± 0,008 m/s; T_exp = 85,6 s; ΔP_exp = 0,51 bar; modelo publicado 80,4 s e 0,22 bar; penetração máxima do líquido no oleoduto x_max = 2,92 m. Na p. 655: Q_l0 = 1,14e-3 m³/s e ṁ_g0 = 2,9e-4 kg/s. O deck do PRIMS-F usa 0,13244 kg/m²s, isto é, 2,87e-4 kg/s.

### 1.1 Os casos A–E de Nemoto não têm a mesma vazão de gás dos casos de 2010

Os pares (j_l, j_g, T_exp) da Tabela 1 de Nemoto coincidem com casos da Tabela 3 de 2010:

| Nemoto | j_l; j_g (m/s) | ṁ_g0 de Nemoto (kg/s) | Caso de 2010 | ṁ_g0 pela Eq. (78) de 2010 (kg/s) | Razão | T_exp Nemoto / 2010 (s) |
|---|---|---|---|---|---|---|
| A | 0,10; 0,12 | 7,69e-4 | 5 (0,13; 0,10) | 3,4e-4 | 2,3 | 290 / 291 |
| B | 0,13; 0,07 | 5,27e-4 | 4 | 1,8e-4 | 2,9 | 270 / 271 |
| C | 0,26; 0,07 | 5,11e-4 | 3 | 1,8e-4 | 2,8 | 235 / 228 |
| D | 0,53; 0,11 | 8,58e-4 | 2 (SS1) | 2,9e-4 | 3,0 | 87 / 85,6 |
| E | 0,76; 0,10 | 7,11e-4 | 21 (0,09; 0,76) | 2,3e-4 | 3,0 | 55 / 32,9–65,8 |

- A razão ṁ_g0/(j_g A) de Nemoto vale 3,0 a 3,6 kg/m³: a massa específica do ar a 2,5–3 bar, não a de referência (1,2 kg/m³) que a Eq. (78) de 2010 usa.
- É uma **inferência das tabelas**: o texto de Nemoto não diz como converteu. Se a inferência estiver certa, o gás simulado em 2008 era cerca de 3 vezes o experimental, o que por si encurta os períodos (150 s contra 290 s no caso A). Em 2010, com o mesmo Bendiksen, o caso 5 dá 335 s contra 291 s.
- Consequência para o P2: as "condições de entrada originais" de A–E têm duas versões incompatíveis. Usar as de 2010, que trazem incerteza e a definição das vazões.

## 2. P0.1 — Auditoria integral do Chexal–Lellouche

Três implementações independentes foram comparadas em 34 244 requisições (2 massas específicas do gás, 9 inclinações, 14 frações de vazio, 12 valores de j_l e 11 de j_g, com sinais dos dois lados):

- `module_chexal_1992.f90`, pelo driver `chexal_probe.f90`;
- `chexal_ref.paper_eval`: transcrição das equações do artigo, escrita nesta rodada;
- `chexal_ref.pclv_nemoto`: port linha a linha da listagem do Apêndice C de Nemoto.

| Resultado | Estados |
|---|---|
| Módulo aceita e o artigo define: comparados | 18 536; erro relativo máximo 3,8e-16 em C₀ e 2,5e-16 em V_gj |
| Recusados pelo módulo e pelo artigo (contracorrente inclinada, horizontal com fluxo negativo, gás descendo com líquido subindo) | 13 020 |
| Recusados só pelo módulo: j_g = 0 exato com j_l < 0 em tubo inclinado | 980 (o módulo trata como contracorrente; o artigo não define esse ponto) |
| Contracorrente vertical: ramo exigido (62), CCFL excedido (64), busca de CCFL sem raiz ou sem precisão (63, 66) | 140; 616; 560 |
| Contracorrente vertical, ramo LOW igual ao HIGH bit a bit | 392 de 392 (nesta geometria o mínimo da Eq. 3-41 é sempre o C3 do ramo HIGH) |
| Módulo contra a listagem PCLV | 18 536; erro relativo máximo 3,4e-15 (C₀) e 9,8e-15 (V_gj) fora de dois conjuntos de fronteira |

Os dois conjuntos em que a listagem difere do artigo, e o módulo segue o artigo:

- **j_g = 0 exato** (1512 estados): a listagem só usa o Reynolds do líquido se Re_g > 0; a Eq. 3-15 usa Re_f quando Re_g ≤ Re_f.
- **j_l = 0 exato com j_g < 0, inclinado** (558 estados): a listagem escolhe a regra de descida da Eq. 3-3b pelo teste "os dois fluxos negativos"; o artigo escreve "Re_g < 0".

### 2.1 Matriz equação — fonte — código

Páginas impressas de Chexal et al. (1992); linhas de `scr/module_chexal_1992.f90`. O teste de todas as linhas PASS é `chexal_reference_compare.py`.

| Equação | Página | Código | Domínio | Status |
|---|---|---|---|---|
| 3-1, α = j_g/(C₀j + V_gj); o artigo imprime j_g duas vezes na soma | 261; A-14, p. 290 | `chexal_residual_si`, l. 359 | todo | PASS (erro tipográfico da fonte) |
| 3-2, C₀ = F_r C₀v + (1 − F_r) C₀h | 261 | l. 295 | inclinado | PASS |
| 3-3a/b, F_r | 261 | l. 284–291 | subida; descida com F_r = 1 abaixo de 80° da vertical | PASS |
| 3-4a/b, C₀v e o máximo em descida | 262 | l. 161, 199–205 | vertical | PASS |
| 3-5/3-6, L de vapor–água | 262 | l. 149; `set_fluid` | só verificação (problemas-exemplo EPRI) | PASS (`test_chexal_np3989`) |
| 3-7/3-8, L de ar–água | 262 | l. 153, 155 | subida/descida | PASS |
| 3-9, 3-10, 3-20, L de refrigerantes | 264–265 | ausente | fora do escopo ar–água | NOT_IMPLEMENTED (por escopo) |
| 3-11 a 3-17, K₀, r, B₁, A₁, Re | 264 | l. 129–147 | todo | PASS |
| 3-18/3-19, horizontal | 264–265 | l. 151, 207 | cocorrente, fluxos positivos | PASS |
| 3-21/3-22, V_gj com F_r | 265 | l. 285, 292 | inclinado | PASS |
| 3-23 a 3-26, V_gjv, V_gj⁰, C₉ | 265–267 | l. 191–198, 208 | todo | PASS |
| 3-27 a 3-29, C₂, C₅ | 267 | l. 162–172 | todo | PASS |
| 3-30 a 3-33, C₄, C₇, C₈, D₂ | 267 | l. 173–177 | todo | PASS |
| 3-34, C₃ em subida | 267 | l. 178–182 | j_l, j_g ≥ 0 | PASS |
| 3-35 a 3-38, C₃ em descida, C₁₀, B₂, D₁ | 268 | `downward_c3`, l. 99–117 | j_l < 0 | PASS; o expoente 0,4 dentro da exponencial é confirmado pela listagem (`FIRST=2.*DEXP((-R1/350000.)**.400)`) |
| 3-39 a 3-41, contracorrente e CCFL | 268 | l. 239–271; `ccfl_internal` | **vertical** | PASS |
| Restrições de domínio do texto | 262, 264 | `source_coordinates`, l. 90–96; l. 232–234; l. 862–864 | — | PASS; é a origem da recusa 1071 |
| Unidades | 269 | SI, g_c = 1 | — | PASS |
| 3-42 e Apêndice B, ebulição sub-resfriada | 269, 293–295 | ausente | não se aplica (adiabático) | — |
| Limites α → 1 (C₀ → 1, V_gj → 0) e α → 0 (C₀ → 0, V_gj > 0), Seção 2 | 258–260 | — | — | PASS (§5) |
| Continuidade de C₃ "ao cruzar as fronteiras direcionais" | 267 | — | j_l = 0 | **FAIL na prática** (§3.2) |

**Gate P0.1: PASS.** Ramos ausentes: só o L de refrigerantes, fora do escopo. Ramos incorretos ou simplificados: nenhum.

## 3. P0.2 — A recusa 1071

### 3.1 Estado congelado

Fixture: `r14/runs/A14_C2_CPL_N51`, último estado aceito (64,494 s) e proposta rejeitada, célula 94 (41ª do riser).

| Grandeza | Valor |
|---|---|
| inclinação | 73,15° da horizontal = 16,85° da vertical |
| α; p | 0,42955; 2,215e5 Pa |
| u_l; u_g aceitos | 1,13e-8 m/s; 1,0364 m/s |
| j = j_g | 0,4452 m/s |
| C₀; V_gj (referência independente) | 1,18296; 0,50976 m/s |
| resíduo do fechamento no estado aceito | 4,7e-16 m/s |
| U₃ aceito; U₃ em u_l = 0 (adimensional) | 1,5860938e-3; 1,5860816e-3 |

A recuperação do solver (`chexal_recover_velocities`) devolve estado válido para todo U₃ ≥ 1,5860816e-3 e `CHEXAL_DOMAIN` (61) logo abaixo, em passos relativos de 2e-6. O líquido tem um mínimo espacial de velocidade nessa célula e ele está caindo no tempo: é o início do retorno do líquido depois do segundo selo.

O código 1071 é 1000 (falha de célula) mais 71. A correspondência entre 71 e o 61 do módulo foi inferida dos valores e do driver isolado; não foi rastreada linha a linha.

### 3.2 Origem

| Hipótese | Veredito | Evidência |
|---|---|---|
| A. Restrição da publicação | **sim** | p. 262: contracorrente só em escoamento vertical; a célula está a 16,9° da vertical |
| B. Ramo não implementado | não | §2: todos os ramos de ar–água estão implementados |
| C. Guarda do PRIMS-F | **sim, é a forma executável de A** | l. 232–234 e 862–864 do módulo |
| D. Falha de recuperação | não | a raiz cocorrente deixa de existir exatamente em u_l = 0; a busca devolve o status correto |
| E. Perda de hiperbolicidade | não | §5: os estados cocorrentes vizinhos são hiperbólicos |
| F. CCFL | não | j_l = 0 é a borda trivial; o limite de inundação fica em j_l muito negativo |

### 3.3 O que a continuação sem guarda daria

O código EPRI-PCLV da listagem de Nemoto calcula a contracorrente inclinada sem teste. Varredura em α fixo, 30 dígitos (`chexal_reversal.py`):

| j_l (m/s) | C₃ | V_gj (m/s) | u_g (m/s) | U₃ (adim.) |
|---|---|---|---|---|
| +1e-4 | 2,000 | 0,5097 | 1,0365 | 1,775e-3 |
| 0 | 2,000 | 0,5098 | 1,0364 | 1,586e-3 |
| −1e-30 | 2,564 | 0,6526 | 1,3246 | 2,027e-3 |
| −1e-12 | 1,846 | 0,4706 | 0,9572 | 1,465e-3 |
| −1e-8 | 1,517 | 0,3871 | 0,7881 | 1,206e-3 |
| −1e-6 | 1,317 | 0,3362 | 0,6850 | 1,046e-3 |
| −1e-4 | 1,104 | 0,2820 | 0,5747 | 0,691e-3 |
| −1e-2 | 0,984 | 0,2516 | 0,4890 | −18,1e-3 |

![Chexal na reversão do líquido](../validation/diagnostics/ss1_mesh_20261123/evidence/r15/fig/chexal_reversal.png)

- C₃ da Eq. 3-34 vale 2 em j_l = 0. O da Eq. 3-36 vale cerca de 1 para qualquer |Re_f| de uso prático. Os dois só se encontram em |Re_f| → 0 por causa dos termos |Re_f|^0,03 e |Re_f|^0,001: a transição ocupa |j_l| < 1e-3 m/s e passa por um máximo de 2,56 em |j_l| ≈ 1e-30 m/s.
- Entre U₃ = 1,586e-3 e 0,691e-3 (56 % do valor na reversão) o líquido fica com |u_l| < 2e-4 m/s enquanto u_g cai 45 %. A sensibilidade ∂j_l/∂U₃ cai a 8e-8 da do escoamento normal em j_l = −1e-12 m/s.
- Entre U₃ = 1,586e-3 e 2,03e-3 a recuperação tem três raízes (uma cocorrente e duas com |j_l| < 1e-14 m/s).
- **O mesmo acontece no tubo vertical**, que é o ramo publicado: a transição de C₃ não depende da inclinação.

A continuação do código EPRI não é uma extensão publicada e, além disso, não é utilizável num solver conservativo com Newton: a recuperação fica mal condicionada e multivalorada exatamente onde o SS1 precisa passar.

**Gate P0.2: PASS** (causa raiz comprovada, fixture reproduzível, referência identificada).

## 4. P0.3 — `CHEXAL_FULL_RANGE`: não criado

A condição do pedido era "ramos originais aplicáveis ausentes". O §2 mostra que não há. O único ramo de contracorrente da fonte é o vertical, já disponível nos IDs 6 e 7. A catenária não tem trecho vertical (o topo chega a 76,5° da horizontal).

- Chamar de FULL_RANGE a continuação do código EPRI violaria a instrução de não dar esse nome a uma extrapolação não publicada.
- IDs, decks e comportamento padrão ficam como estavam.

**Gate P0.3: BLOCKED** para contracorrente inclinada, por restrição da fonte. Nenhum código de fechamento foi escrito no solver.

## 5. P0.4 — Qualificação matemática do fechamento

Derivação conferida: com Δρ = ρ_l − ρ_g e U₃ = ρ_l j_l + ρ_g j_g,

U₃ = ρ_l j − Δρ j_g = [ρ_l − α C₀ Δρ] j − α Δρ V_gj, H(j) = ρ_l j − α Δρ u_g(j) − U₃.

Como C₀ e V_gj dependem de (j_l, j_g) e estes de u_g, a derivada total é

du_g/dj = [C₀ + j ∂C₀/∂j_l + ∂V_gj/∂j_l] / {1 − α [j (∂C₀/∂j_g − ∂C₀/∂j_l) + (∂V_gj/∂j_g − ∂V_gj/∂j_l)]}, ∂H/∂j = ρ_l − α Δρ du_g/dj.

| Verificação (`chexal_qualification.py`, 30 dígitos) | Resultado |
|---|---|
| Fórmula acima contra derivada numérica de u_g(j) | diferença relativa ≤ 2,3e-19 |
| Unicidade da raiz cocorrente ascendente: mínimo de (∂H/∂j)/ρ_l em 41 estados (α de 0,05 a 0,9; j de 0,3 a 2,5 m/s; três inclinações) | 0,172, em α = 0,72 e j = 2,5 m/s perto da horizontal; sempre positivo |
| Limite α → 1⁻ em j fixo | C₀ − 1 = 0,79 (1 − α); V_gj ∝ (1 − α)^0,5; u_g − j → 0. **O gás puro é recuperado** (o Bendiksen não o recupera) |
| Limite α → 0⁺ | C₀ ∝ α^0,45 → 0; V_gj → 0,377 m/s em j = 0,6 m/s; u_g finito |
| Hiperbolicidade do sistema completo (EOS do deck), 40 estados | 40 de 40 com três autovalores reais (parte imaginária < 1e-41) |
| λ₂ − u_g | de −26,6 a +3,2 m/s: o campo cinemático **não** é linearmente degenerado |
| Quina em α = 0,7330 (L da Eq. 3-7 atinge 1), a 17,25° da vertical, j_l = 0,2 m/s | λ₂ salta de 4,72 para 2,82 m/s com u_g contínuo (4,53 m/s) |
| Quina em \|Re\| = 83 178 (B₁ = 0,8 e C₃ = 0,5; j_l = 1,41 m/s) | salto de λ₂ de 4e-7 m/s: desprezível |
| Continuidade na reversão do líquido | não há, para fins práticos (§3.3) |

- A quina de α = 0,733 fica na faixa que a expulsão do gás atravessa. Um salto de 40 % na velocidade característica é um ponto em que um esquema de Roe precisa de cuidado (onda composta, perda de monotonicidade). Não foi exercitado: nenhuma corrida chega lá.
- Os autovetores, o Jacobiano do fluxo e a dissipação de Roe já são testados no solver pelos 31 programas Fortran (PASS, §11). Não foram reauditados nesta rodada.

**Gate P0.4: PASS no domínio cocorrente ascendente**, com duas ressalvas registradas: a quina de α = 0,733 e a ausência de continuação utilizável na reversão.

## 6. P0.5 — Coeficientes médios de Nemoto (diagnóstico)

**Procedimento na fonte (Nemoto, §3.4, p. 20–21).** Cada nó do riser tinha C_d e U_d próprios. As "pequenas descontinuidades" entre nós impediam a convergência. Interpolações lineares e de Lagrange não resolveram. A solução foi usar o **valor médio sobre os nós do riser, atualizado a cada iteração**. O texto não dá pesos nem diz se a média inclui os nós só com líquido; a leitura adotada aqui é a média aritmética simples.

**Protótipo independente** (`chexal_qualification.py`; nada entra no solver):

| Estado | Chexal local | Coeficientes médios |
|---|---|---|
| Estacionário do riser, SS1, 51 nós: faixa de C₀; de V_gj (m/s) | 0,569–0,597; 0,326–0,392 | 0,578; 0,352 (17 iterações) |
| Pressão na base (Pa) | 296 302 | 296 227 (−75 Pa) |
| Fração de vazio média; maior diferença local de α | 0,0880 | 0,0882; 0,0072 |
| Transiente congelado em 64,49 s: faixa de C₀; de V_gj | 0,371–1,183; 0,404–0,522 | 1,107; 0,479 |
| Maior diferença de u_g recuperado do mesmo estado | — | 0,40 m/s |
| Menor u_l do riser | 1,1e-8 m/s | 1,75e-4 m/s; nenhuma célula negativa |

![Coeficientes locais e médios](../validation/diagnostics/ss1_mesh_20261123/evidence/r15/fig/chexal_qualification.png)

- No estacionário a variação espacial é pequena (5 % em C₀) e a média quase não muda nada.
- No transiente C₀ varia por um fator 3 ao longo do riser. A média deixa de ser uma aproximação e passa a ser outro fechamento, não local.
- **A média não elimina a reversão.** No mesmo estado conservado a célula crítica fica com u_l = +1,75e-4 m/s em vez de +1e-8: o limiar se desloca, não desaparece.
- Leitura provável da dificuldade de Nemoto (não demonstrada): no blowdown o líquido de alguns nós reverte e C₃ troca de ramo de um nó para o outro (§3.3). A média esconde essa troca.

**Gate P0.5: diagnóstico PASS.** Corrida transiente com o fechamento médio dentro do solver: **NOT_IMPLEMENTED**. Não é candidato a solução.

## 7. P1.1 — O que acontece na frente H7 com Bendiksen

### 7.1 A frente é o alagamento da última célula

Do registro por passo da fase H7 (`PRIMS_SEAL_LAX_OUT` da rodada 14; `front_analysis.py`). Se a parte ainda estratificada da última célula mantém α_S = 0,559, o comprimento alagado é x_f = Δs (1 − α/α_S).

| Tempo depois do selo (s) | x_f em N101 (m) | x_f em N51 (m) |
|---|---|---|
| 0,5 | 0,022 | 0,025 |
| 1,0 | 0,075 | 0,080 |
| 1,5 | 0,155 | 0,160 |
| 2,0 | 0,255 | 0,260 |
| 2,5 | 0,366 | 0,372 |
| 3,0 | 0,476 | 0,490 |

| No instante da recusa | N51 (Δs = 1,125 m) | N101 (Δs = 0,568 m) |
|---|---|---|
| tempo depois do selo | 5,26 s | 3,08 s |
| α médio da última célula | 0,0746 | 0,0749 |
| fração alagada da célula | 86,7 % | 86,6 % |
| comprimento alagado | 0,975 m | 0,492 m |
| s do solver = u_g da média da célula | −4,87 m/s | −4,96 m/s |
| velocidade da frente pelo balanço, s α/α_S | −0,65 m/s | −0,66 m/s |
| \|u_g\| sobre o limite de estratificação, Eqs. (53)–(54) | 7,8 | 7,9 |

![Frente de acumulação](../validation/diagnostics/ss1_mesh_20261123/evidence/r15/fig/front_analysis.png)

- **A posição física da frente não depende da malha.** O instante da recusa depende: a malha fina recusa antes, porque a sua célula enche antes.
- O "−4,9 m/s" é a velocidade do gás que o fechamento estratificado atribui a um filme de 7 % da seção, que é a **média** de uma célula com 87 % de líquido e 13 % de escoamento estratificado normal. Nenhuma parte do escoamento anda a essa velocidade. Pelo balanço de líquido a frente anda a 0,65 m/s.
- A margem de Lax vai a zero no ponto em que u_g(α) do fechamento estratificado tem derivada nula. É propriedade da lei avaliada na média, não do escoamento.
- A partir de 57–60 % de alagamento o estado médio já viola o critério de estratificação de Burr. Com a Eq. (15) como impressa (ρ_l e perímetro molhado) o limite é 0,014 m/s; com a forma das Eqs. (53)–(54) é 0,63 m/s. A divergência entre as duas formas já estava registrada em `BURR15_SOURCES.md`.

### 7.2 Existe solução admissível

Existe, e é conhecida: a frente de acumulação que entra no oleoduto. No modelo de 2010 ela é a variável x(t) das Eqs. (1)–(4), e no caso SS1 chega a 2,92 m. No PRIMS-F a frente H7 foi construída presa à face da junção. Isso vale enquanto s ≈ 0, que é o que acontece com Chexal (s = −0,002 m/s; α fica entre 0,557 e 0,560). Quando o riser aceita menos líquido do que o oleoduto entrega, a frente tem de andar e o esquema não tem como representá-la além de uma célula.

**Correção da rodada 14:** não falta uma configuração de onda "transônica" na face. Não se deve derivar uma H8. Relaxar o teste de Lax continua errado: ele está recusando um estado que não representa o escoamento.

**Gate P1.1:** solução admissível identificada e inexistência **dentro da representação atual** demonstrada: **PASS** no diagnóstico. Curvas de Hugoniot e integrais do problema de Riemann completo **não foram construídas**; a conclusão vem da independência de malha da posição da frente, não de uma prova pelo critério de Liu.

## 8. P1.2 — Interface conservativa: projeto, sem implementação

Duas formas de deixar a frente andar, ambas conservativas e dentro do modelo de Burr:

1. **Troca de regime no oleoduto pela Eq. (15) de Burr.** O texto de Burr (Seção 2) prescreve deriva (Bhagwat–Ghajar, Eq. 14) quando o estratificado deixa de valer. Na deriva u_g fica limitado quando α → 0, a célula que enche expulsa o gás com velocidade finita e a frente passa de célula em célula pelo próprio esquema de volumes finitos. O detector já existe (`pipe_regime_mode='AUTO_BURR15'`, só diagnóstico) e o ID de fechamento já é escolhido por célula (`cell_closure`). Faltam: critério com velocidade de qualquer sinal (o detector atual só aceita velocidades não negativas), a decisão entre as duas formas da Eq. (15), o fluxo numa face interna entre células de fechamentos diferentes e a regra de retorno.
2. **Reconstrução da frente dentro da célula.** A célula mista é tratada como um trecho estratificado com o estado da vizinha e um trecho só líquido, com a fração dada pela massa de gás. A face H7 passa a usar o estado estratificado, não a média.

A primeira é a recomendada: está na fonte, não cria estado auxiliar e reaproveita o que existe. Nenhuma foi implementada, e o protótipo de comparação com T1/H4/H7 pedido no item não existe.

**Gate P1.2: NOT_IMPLEMENTED.**

## 9. P1.3, P1.4, P2 e P3

| Item | Status | Observação |
|---|---|---|
| P1.3 `CHEXAL_MODIFIED` | **BLOCKED / não iniciado** | não há, nos materiais lidos, medida de fração de vazio em contracorrente inclinada, ar–água, D ≈ 50 mm. Kinoshita trata feixes de varetas e modifica Clark et al.; seus coeficientes não foram usados. O §3.3 define o requisito mínimo de qualquer candidato: V_gj contínuo e com derivada limitada em j_l = 0 |
| P1.4 globalização de Newton (U₂ ≈ 1e-21) | **NOT_IMPLEMENTED** | diagnóstico da rodada 14 inalterado |
| P1.4 reinício do BDF2 | **NOT_IMPLEMENTED** | — |
| P2 campanhas SS1 e casos A–E | **BLOCKED; nenhuma corrida nova** | Chexal para na recusa 1071; Bendiksen para na frente de acumulação. Nenhum ciclo, nenhuma comparação com 85,6 s e 0,51 bar |
| P3 MUSCL | preservado, sem alteração | — |

## 10. Proveniência da rodada 13

Os dois despejos `r13/p03/OP_STALL_h1e-7.csv` e `OP_STALL_h1e-5.csv` (cópias `.gz` em `evidence/r13/p03/`) foram gerados com o binário intermediário r13d e o manifesto de outra corrida. Ficam **INVALID por proveniência**, registrados em `evidence/r15/invalidated_r13.json` e marcados no diretório de resultados. Não são um experimento que falhou; são evidência sem manifesto válido. Nenhuma conclusão da rodada 13 dependia deles (rodada 14, §1).

## 11. Regressões

Nenhum arquivo de `scr/` mudou. Verificado:

| Verificação | Resultado |
|---|---|
| `git diff 39ba635 HEAD -- scr Makefile` | vazio |
| build release do HEAD | `ea3fddf7f606f8350f7cb8f615cda1fef7987628cd01768ce9bdcff486c10e1b`, igual ao binário final da rodada 14 |
| `make test` | 31 de 31 programas Fortran PASS |
| testes Python (`PYTHONPATH=scripts`) | Ran 123 tests in 0.284s: OK |
| testes de deck | Ran 22 tests in 1.937s: OK (skipped=1) |

Com o binário idêntico, as regressões da rodada 14 (default byte-idêntico, 11 opções, CLI, preflight, cache) valem sem nova execução; **não foram refeitas**. O build `check_all` também não foi refeito (`62a49068…` é o da rodada 14).

## 12. Matriz de status

| Item | Status |
|---|---|
| Referências: Burr, Chexal 1992, Nemoto 2008, Kinoshita 2019, Baliño 2010 | lidas (PASS) |
| Referências: dissertação, Ozaki 2015, Montgomery 2002; Malekzadeh 2012 além da p. 9 | NOT_VERIFIED nesta rodada |
| P0.1 auditoria Chexal | PASS |
| P0.2 diagnóstico 1071 | PASS |
| P0.3 `CHEXAL_FULL_RANGE` | BLOCKED (fonte); não criado |
| P0.4 qualificação matemática | PASS no cocorrente ascendente; quina em α = 0,733 e reversão registradas |
| P0.5 `CHEXAL_NEMOTO` | diagnóstico PASS; transiente no solver NOT_IMPLEMENTED |
| P1.1 transmissão T1/H4/H7 | diagnóstico PASS; Hugoniot/Liu NOT_IMPLEMENTED |
| P1.2 interface generalizada | NOT_IMPLEMENTED (projeto no §8) |
| P1.3 `CHEXAL_MODIFIED` | BLOCKED |
| P1.4 Newton e reinício BDF2 | NOT_IMPLEMENTED |
| P2 ciclos e comparação experimental | BLOCKED |
| Bendiksen contra Baliño et al. (2010) | PASS; contra Bendiksen (1984) NOT_VERIFIED |
| Invalidação dos dois despejos da rodada 13 | feito |
| Visualizações | três figuras (§3.3, §6, §7); sem animações novas |
| Regressões | PASS por identidade do binário, mais 31/31 Fortran |

## 13. Ferramentas, comandos e evidência

Em `validation/diagnostics/ss1_mesh_20261123/`:

| Arquivo | Função |
|---|---|
| `chexal_ref.py` | duas referências independentes: `paper_eval` (artigo) e `pclv_nemoto` (listagem EPRI-PCLV) |
| `chexal_probe.f90` | driver de leitura do módulo (coeficientes, recuperação, CCFL) |
| `chexal_reference_compare.py` | grade de 34 244 estados, P0.1 |
| `chexal_reversal.py` | varredura da reversão no estado da recusa, P0.2 |
| `chexal_qualification.py` | derivadas, limites, hiperbolicidade e coeficientes médios, P0.4/P0.5 |
| `front_analysis.py` | frente de acumulação nas corridas Bendiksen, P1.1 |

```sh
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r15; D=validation/diagnostics/ss1_mesh_20261123
gfortran -std=f2018 -O2 -J$Q/build -c scr/mod_kinds.f90 -o $Q/build/mod_kinds.o
gfortran -std=f2018 -O2 -J$Q/build -I$Q/build -c scr/module_chexal_1992.f90 -o $Q/build/module_chexal_1992.o
gfortran -std=f2018 -O2 -J$Q/build -I$Q/build $D/chexal_probe.f90 $Q/build/mod_kinds.o $Q/build/module_chexal_1992.o -o $Q/build/chexal_probe
python3 $D/chexal_reference_compare.py $Q/build/chexal_probe $Q/p01/chexal_reference_compare.json $D
python3 $D/chexal_reversal.py $Q/build/chexal_probe $Q/p02/chexal_reversal.json $Q/fig/chexal_reversal.png $D
python3 $D/chexal_qualification.py ~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r14/runs/A14_C2_CPL_N51/fields.csv $Q/p04/chexal_qualification.json $Q/fig/chexal_qualification.png $D
python3 $D/front_analysis.py ~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r14 $Q/p11/front_analysis.json $Q/fig/front_analysis.png
```

Nenhuma corrida do solver foi lançada nesta rodada; por isso não há manifestos novos. As análises leem corridas da rodada 14 com manifesto (`A14_C2_CPL_N51`, `LAX_BEN_N51`, `B14_BEN_N101`). Os PDFs de terceiros não acompanham o repositório.

## 14. Próximos passos, na ordem

1. **Troca de regime no oleoduto pela Eq. (15) de Burr**, por célula, como opção experimental: decidir a forma do critério, tratar a face interna entre fechamentos e qualificar com o fixture `U_ben_fail_old`. Critério de sucesso: a frente passa da última para a penúltima célula com a posição independente da malha.
2. Com a frente andando, repetir SS1 com Bendiksen até o primeiro blowdown. É o primeiro teste em que um ciclo é possível.
3. Só então voltar ao Chexal: a reversão do líquido precisa de um fechamento contínuo em j_l = 0 e de dado de contracorrente inclinada. Sem o dado, fica BLOCKED.
4. Globalização de Newton com fase evanescente e reinício do BDF2.
5. Obter Bendiksen (1984) e decidir, com o autor do modelo, entre o salto impresso em Fr = 3,5 e a interpolação do código original.

# Família A — transição de Bendiksen em Fr_j = 3,5 (P2)

## Resumo

| Pergunta | Resposta | Grau |
|---|---|---|
| A correlação usada é a de Bendiksen (1984)? | É a forma impressa por Baliño, Burr & Nemoto (2010), Eqs. (32)–(36): C_d = 1,05 + 0,15 sen θ, U_d = √(gD)(0,35 sen θ + 0,54 cos θ) para Fr_j = \|j\|/√(gD) < 3,5; C_d = 1,2, U_d = 0,35√(gD) sen θ acima. **Conferida no original** (§ 1): v_B = C₀v_L + v₀, Fr = v_L/√(gD), limiar 3,5, ramo alto e U_d do ramo baixo coincidem; divergem a forma angular de C₀ no ramo baixo (original: **sen²θ**, Fig. 11) e a natureza da transição (original: v_B **contínuo**, troca recomendada em Fr ≈ 2,3 para θ ≤ 30°); ramo alto e transição medidos só em D ≤ 2,42 cm | BBN 2010: **PROVEN** (código = Eqs. 32–36); original: **VERIFIED** (3 divergências, § 1) |
| A forma impressa tem solução em toda parte? | não: em Fr_j = 3,5 há uma faixa de U₃ em que nenhum ramo é consistente (R14/R26) — **limitação matemática da correlação descontínua**; o original afirma que a transição **não** é uma descontinuidade física (p. 477) | PROVEN (R26) + fonte primária |
| A transição `LINEAR` (código dos autores, Fr 3,495–3,505) é consistente? | sim: recuperação única para α < α_c (prova R26), hiperbólica (R26), derivadas exatas na faixa (320 verificações). A continuidade de v_B tem respaldo físico no original; a **largura** 0,01 em Fr não (transição medida em ~3,2–4,0, Fig. 12) | PROVEN (matemática); largura NOT_SUPPORTED |
| Por que as reexecuções LINEAR da R26 paravam (9214)? | **falha do localizador escalar da recuperação**, não ausência de raiz: as raízes ficam a ≤ 5·10⁻⁶ de uma quina da faixa; a derivada por diferenças atravessa a quina, o colchete colapsa em xtol com \|f\| ~ 10⁻¹²–10⁻¹⁰ > ftol, embora \|f\| ~ 10⁻¹⁵ seja atingível na raiz representável | **PROVEN** (18 de 18 falhas registradas em 4 casos) |
| Correção | `recovery_root_test='BRACKET'` (opt-in): ao atingir xtol sem \|f\| ≤ ftol, bisseção até \|f\| ≤ ftol ou floats adjacentes, com verificação de continuidade (um salto nunca é aceito como raiz) | implementada; teste 35 verificações PASS |
| Efeito | o 9214 some nas fixtures (5/5); T3C11 e T3C06 atravessam a transição e completam +30 s; T3C05 e T3C08 param depois, por **refluxo no topo do riser** (3132); T4C01 chega a α > α_c − 0,02 (validade da bolha longa) | ver campanha |
| Fora da faixa de validade | estados de blowdown com α ≥ α_c = 1/C₀ = 0,833 (ramo de alto Froude): a forma de bolha longa não vale (α_c < 1); a recuperação fica quase singular (1 − C₀α ≈ 0) | **MODEL_LIMITATION** |

## 1. Correlação publicada × implementada (P2.1) — conferida no original

Lido em BBN 2010 (PDF local, p. 647 da revista; índice 5 do PDF): Eqs. (32)–(36) como acima, Fr_j com |j| total. O
código (`scr/module_closure_law.f90`, `drift_coefficients_si`) é idêntico à forma impressa (R15: PASS; reconferido na R27).
Montgomery (2002), Eq. (5.43), dá C₀(θ) = C₀ᴴ + (C₀ⱽ − C₀ᴴ) sen²θ e Eq. (5.45) Fr com U_SL — outra variante, disponível
no PRIMS-F como `closure_riser=4` e **não misturada** com a 2 (`docs/IMPLEMENTATION_PHYSICS.md` § 179–181).

**Original lido após o fechamento da rodada** (PDF fornecido pelo usuário em 2026-11-30,
`Documents/Leonardo/multiPhaseFlow/bendiksen1984.pdf`, SHA-256 `cf04580790813522b2e1c31e89b7a2f668d4202723d8688fb327828377a5f0ff`;
não versionado, por direitos autorais). Páginas da revista; números recalculados em
`evidence/bendiksen1984/bendiksen_check.txt`.

### 1.1 Conferência item a item

| Item | Original (página) | BBN 2010 / código | Conclusão |
|---|---|---|---|
| Relação de deriva | v_B = C₀v_L + v₀, v_L = velocidade média do líquido à frente da bolha (Eq. 1; ajuste por intervalos de v_L, Tabela 1, p. 472) | u_g = C₀ j + V_gj | CONSISTENT (no golfão o líquido à frente da bolha escoa com j) |
| Número de Froude | Fr = v_L/√(gD) (p. 472) | Fr_j = \|j\|/√(gD) | CONSISTENT; a variante com U_SL (Montgomery, `closure_riser=4`) não é a do original |
| Limiar | transição ao C₀ mais alto em Fr ≈ 3,5 para D = 1,92 e 2,42 cm, pouco dependente de θ (p. 472; Fig. 12, p. 475) | 3,5 para todo θ | CONSISTENT, com as ressalvas das três últimas linhas |
| Ramo alto | C₀ → 1,19–1,20 para θ ≥ 0 (p. 472, Fig. 11); v₀ → v∞ sen θ, v∞ = 0,350 (Eq. 5, p. 477; Eqs. 11–12, p. 479) | C₀ = 1,2; U_d = 0,35√(gD) sen θ | CONSISTENT |
| U_d do ramo baixo | v₀ = v₀ʰ cos θ + v₀ᵛ sen θ (Eq. 10, p. 479); v₀ʰ de Benjamin (0,54√(gD) sem tensão superficial), v₀ᵛ = 0,35√(gD) | √(gD)(0,35 sen θ + 0,54 cos θ) | CONSISTENT (limite Σ → 0) |
| C₀ do ramo baixo | tabelado por D, θ e intervalo de v_L (Tabela 1); interpolação angular **C₀(θ) = C₀(0°) + [C₀(90°) − C₀(0°)] sen²θ** (legenda da Fig. 11, p. 475, D = 2,42 cm); C₀(0°) = 1,009 (D 2,42 cm), 1,045 (D 1,92 cm), 1,00 (D 5,00 cm); C₀(90°) = 1,196 | 1,05 + 0,15 **sen θ** | **DISCREPANCY**: a forma angular do original é sen²θ (a mesma de Montgomery, Eq. 5.43); os coeficientes 1,05/0,15 não aparecem como recomendação no original |
| Natureza da transição | o aumento de v_B "é muito menor, e contínuo"; a abruptez vem do deslocamento radial do nariz da bolha num intervalo estreito de v_L, "e não de descontinuidades físicas" (p. 477). Para θ > 30° os valores baixos podem ser usados até Fr = 3,5; para θ ∈ [0°, 30°] há um intervalo intermediário em Fr ∈ [2,3; 3,3] e o original **recomenda** os valores do ramo alto desde Fr ≈ 2,3 (p. 476) | salto em Fr = 3,5 para todo θ (`STEP`) ou faixa 3,495–3,505 (`LINEAR`) | **DISCREPANCY**: o salto de v_B da forma impressa não é físico; para θ ≤ 30° (base do riser) o ponto de troca do original é Fr ≈ 2,3 |
| Faixa de dados | D = 1,92; 2,42; 5,00 cm; transição medida só em D = 1,92 e 2,42 cm (Fig. 12); D = 5,00 cm só em θ = 0° e −5° com v_L ≤ 1,15 m/s (**Fr ≤ 1,64**, Tabela 1); valores recomendados para Re ∈ [3·10⁴, 10⁵] (p. 476) | riser D = 52,54 mm; Fr_j > 3,5 nos blowdowns | **EXTRAPOLATION**: ramo alto e transição sem medição em D ≈ 5 cm |
| Escoamento descendente | −30° < θ < 0: v₀ ≈ −\|v₀(+θ)\| (p. 471); C₀ = 0,98 e v₀ da Fig. 7 recomendados abaixo da velocidade crítica de virada v_L^c (p. 476); para θ ≤ −30° a bolha se fragmenta, mudança de regime (p. 475, p. 482); virada da bolha se F_B > 1 (Eq. 17, p. 480) | \|j\| com os mesmos coeficientes (extensão R26 § 3.5) | PARTIALLY SUPPORTED (§ 1.3) |

### 1.2 Salto de v_B em Fr = 3,5 (D = 52,54 mm)

| θ | forma BBN (sen θ) | forma angular do original (sen²θ), mesmos extremos |
|---|---|---|
| 2,33° (base) | −0,85 % | −0,37 % |
| 30° | −4,69 % | −1,69 % |
| 45° | **−5,13 %** | −2,68 % |
| 60° | −4,43 % | **−3,08 %** |
| 90° | 0 | 0 |

Incerteza de v_B declarada pelo original: 2–4 % (p. 471). Na base do riser o salto da forma BBN fica dentro da incerteza;
entre 22,2° e 64,6° passa de 4 % (acima de 2 % entre 8,3° e 79,3°). Na forma sen² o salto nunca passa de 4 % (acima de
2 % só entre 34,4° e 77,8°). O ponto em que os dois ramos dão o mesmo v_B é Fr = 3,6 cos θ/(1 − sen θ) na forma
BBN (3,75 na base; 6,2 em 30°) e 3,6/cos θ na forma sen² (3,60 na base; 4,16 em 30°). A recomendação Fr ≈ 2,3 do
original vale com os coeficientes **medidos** em D = 2,42 cm (salto +1,5 % em θ = 0°); com os coeficientes de BBN
(v₀ʰ = 0,54√(gD), limite Σ → 0) a troca em 2,3 daria −7,1 %. Isto é, Fr = 3,5 é o ponto de troca coerente com os
coeficientes arredondados de BBN em θ pequeno, mas não com os coeficientes medidos.

Consequência para a família A: a lacuna sem solução da forma `STEP` (R14/R26) é **artefato da correlação ajustada por
trechos**, não um fenômeno físico — o original o diz explicitamente. Uma transição contínua (como `LINEAR`) tem, portanto,
fundamento físico em princípio; a largura 0,01 em Fr não tem (Fig. 12: barras de ~3,2 a ~4,0).

### 1.3 Escoamento descendente: corroboração do limite da junção

Tabela 1, D = 5,00 cm, θ = −5° (líquido descendo): C₀ = 0,98 ± 0,02, v₀ = −0,41 ± 0,03 m/s → a bolha longa fica parada
em v_L0 = −v₀/C₀ = **0,418 m/s** (caixa de 1σ: 0,380–0,458). A extensão de BBN com |j| no mesmo D e ângulo dá
C₀ = 1,063 (+8 %), v₀ equivalente = −V_gj = −0,398 m/s (dentro de 0,4σ do medido) e **j* = 0,3745 m/s** (−10,5 %, logo
abaixo da caixa de 1σ). Na base do riser (D = 52,54 mm, θ = 2,334°) o limite de admissibilidade da junção é
j* = −0,37647 m/s (`JUNCTION_WAVE_CURVES.md` § 4). Conclusão: o limite λ₂ = 0 corresponde a um fenômeno medido (bolha
longa estacionária no líquido descendente) e sua magnitude concorda com a medição mais próxima em ~10 %. Fora do suporte:
(a) v_L > v_L^c (Fig. 13, ~1–3 m/s), quando a bolha vira e passa a C₀ > 1, v₀ > 0 — não representado; (b) inclinação
local acima de 30° com líquido descendo (parte íngreme do riser, até θ ≈ 70°): a bolha longa se fragmenta e a forma de
deriva de bolha longa não se aplica — reforça a classificação MODEL_LIMITATION do refluxo no topo (§ 5).

### 1.4 Ramo baixo em D = 5,00 cm

Tabela 1, θ = 0°: C₀ = 1,00 ± 0,04 e v₀ = 0,33 ± 0,02 m/s; a forma BBN no mesmo D dá 1,05 (+1,3σ) e 0,378 m/s (+14,6 %,
+2,4σ). O 0,54√(gD) é o valor de Benjamin sem tensão superficial; em D = 5 cm a deriva horizontal medida é menor.

### 1.5 Decisão da R27

Nenhuma mudança de código. (i) `closure_riser=2` reproduz o modelo de BBN 2010, referência das simulações dos 41 casos;
trocar para sen²θ, mudar o ponto de troca ou os coeficientes altera o modelo de referência, não corrige um erro de
implementação. (ii) Mudar coeficientes depois de ver os resultados é vedado pelas regras da rodada. Opções para decisão do
usuário (fora da R27): manter a forma impressa como referência de reprodução; criar uma variante opt-in "Bendiksen
original" (sen²θ e troca dependente de θ, com qualificação própria); ou substituir a faixa de 0,01 por uma transição
contínua no intervalo medido. Sinais e unidades: U_d em m/s com √(gD), D = 52,54 mm; θ medido da horizontal (positivo no
riser); fluxo reverso: Fr com |j| e os mesmos coeficientes (extensão da R26 § 3.5, agora parcialmente corroborada, § 1.3).

## 2. Diagnóstico da falha LINEAR (P2.2)

Fixtures: o `restart.dat` do último estado aceito de cada reexecução LINEAR da R26 (`M26L_*`) reproduz a parada no
primeiro passo (9214 em `PREPARE_DISSIPATION`, ou seja, num nó da quadratura do caminho de Roe entre duas células aceitas).
Binário diagnóstico (`prims_f_r27_recdiag`, cópia com despejo) grava, para cada recuperação Bendiksen que termina em
`PRIMITIVE_ROOT_SEARCH_FAILURE`, o estado, o colchete, as tolerâncias e 2 × 4001 avaliações do resíduo escalar.

| Caso | Despejos | Etiqueta (2 = colchete em xtol, 3 = iterações esgotadas) | Fr_j da raiz | α | inclinação faixa / ramo |
|---|---|---|---|---|---|
| T3C11 | 1 | 2 | 3,504998 | 0,711 | ~11 / ~3 |
| T3C05 | 8 | 2 (6), 3 (2) | 3,4950–3,5050 | 0,796–0,836 | 60–120 / 2,4 (ou ~0 com α ≥ α_c) |
| T3C06 | 1 | 2 | 3,495003 | 0,721 | ~9 / ~4,5 |
| T4C01 | 8 | 2 (6), 3 (2) | 3,4950–3,5050 | 0,836 | ~2,4 / ~0,1–0,5 |

Em todos: **uma única troca de sinal**, a raiz a ≤ 5·10⁻⁶ de uma quina, e |f| ≤ 2·10⁻¹⁴ no float mais próximo da raiz.
A falha é do critério de parada: com a inclinação da faixa 20–100× maior, |f| ≤ ftol exige |x − x*| ≲ 10⁻¹⁴ relativo,
abaixo de xtol = 10⁻¹⁰(1 + |x|); e a diferença central (h ≈ 6·10⁻⁶|x|) atravessa a quina, de modo que o Newton
salvaguardado vira bisseção e o colchete atinge xtol antes de |f| ≤ ftol. Classe: **IMPLEMENTATION_ERROR** (critério
de parada do localizador), não CLOSURE_ERROR nem LOSS_OF_HYPERBOLICITY.

As raízes se acumulam nas quinas por uma razão dinâmica: dentro da faixa LINEAR o Fr_j quase não varia enquanto U₃
varia muito (a faixa em U é larga), então o estado "desliza" ao longo de Fr_j ≈ 3,5 e as recuperações dos nós de Roe e
das células caem repetidamente nas quinas de entrada e saída.

## 3. Correção (P2.3)

`recovery_root_test='BRACKET'` (`scr/module_find.f90`, opt-in; padrão `'RESIDUAL'` = legado bit a bit):

1. depois de 30 iterações, o colchete precisa cair à metade a cada duas iterações (senão, bisseção);
2. quando o colchete atinge xtol sem |f| ≤ ftol, a bisseção continua até |f| ≤ ftol ou até os extremos serem floats
   adjacentes; aceita-se o extremo de menor |f| **somente se** o resíduo for contínuo no último intervalo:
   |f(x_lo) − f(x_hi)| ≤ max(16 ftol, 10⁴·inclinação média do colchete inicial·(x_hi − x_lo), 1024 ε max(1, |x|)).

Um salto do resíduo (forma STEP em Fr_j = 3,5, tamanho √(gD)|0,525(1 − sen θ) − 0,54 cos θ| ≥ 0,1√(gD) para θ < 85°)
fica ~10¹¹ vezes acima desse limite: **nenhuma raiz é inventada**. Recuperações que convergem normalmente seguem o caminho
legado bit a bit (a salvaguarda só entra após 30 iterações ou quando o legado falharia).

Teste `tests/test_recovery_bracket.f90` (35 verificações, PASS):

- os 6 estados despejados: legado → status 4 (reproduz); BRACKET → status 0, resíduo do fechamento recalculado
  independentemente ≤ 5·10⁻¹⁴, momento da mistura reproduzido, raiz na quina (Fr_j 3,4950–3,5050);
- varredura STEP de 401 pontos atravessando Fr_j = 3,5: 162 recusas na lacuna com os dois critérios, **0 raízes
  inventadas**, 239 sucessos bit a bit iguais;
- varredura LINEAR: 12 falhas do legado → 0 com BRACKET; sucessos bit a bit iguais.

Tratamento semissuave (P2.3): as derivadas na faixa são exatas e as quinas são recusadas pelo jacobiano (como no salto
original). O jacobiano generalizado de Clarke nas quinas é o fecho convexo das derivadas laterais; a R27 não implementou
um Newton semissuave no passo implícito (ver § 5).

## 4. Hiperbolicidade e velocidades características (P2.4)

Ver `HYPERBOLICITY_ANALYSIS.md`. Resumo (R26, 40 dígitos, mantido): LINEAR hiperbólica em 75/75 estados; dentro da faixa
as velocidades acústicas da mistura caem até ~15× (efeito local da regularização dos autores); STEP sem recuperação em
Fr = 3,500 (15/15).

## 5. Fixtures com a correção (P2.5)

Restart no último estado aceito das reexecuções LINEAR da R26, +30 s, binário r27e, `bendiksen_transition='LINEAR'`,
`junction_seal_flux_scale='ACOUSTIC'`, `domain_monitor='WARN'`:

| Caso | legado (`RESIDUAL`) | `BRACKET` | eventos de domínio (WARN) |
|---|---|---|---|
| T3C11 (SS3 exp.) | 9214 em 99,42 s | **completa +30 s** | Fr_j, refluxo no topo, contracorrente |
| T3C06 (SS3 exp.) | 9214 em 128,54 s | **completa +30 s** | Fr_j, refluxo no topo, contracorrente |
| T3C05 | 9214 em 34,70 s | 6000 em 38,72 s: propostas recusadas no **contorno de saída** (3132), j_l no topo −0,28 m/s | Fr_j, refluxo no topo, margem da junção, contracorrente |
| T3C08 | 9214 em 87,92 s | 6000 em 90,09 s: idem (3132) | idem |
| T4C01 | 9214 em 109,54 s | 8011 em 128,64 s, com **α > α_c − 0,02** | todos os 5 |

Leitura: removida a falha numérica da recuperação, a família A atravessa a transição; o próximo limite é físico/de
modelagem — o líquido do riser cai de volta após o blowdown e o topo passa a exigir entrada de gás do separador
(mesmo mecanismo de T4C06, `FAMILY_B_SEAL_REFLUX.md` § 4), e o estado ultrapassa α_c da forma de bolha longa.

## 6. Campanha dos 13 casos (P2.6) — PARTIAL

Conjunto R27 desde t = 0 (decks efetivos da R26, binário r27e), interrompido por limite de recurso:

| Caso | R26 | R27 |
|---|---|---|
| T3C12 (SS3 exp.) | parada B em 149,6 s (LINEAR) | **completa 1500 s** (retomada): SS1, T = 111,0 s, A = 0,659 bar, L_s = 18,9 m, perda 65 %; conservação PASS; fora do domínio (transição Fr_j e refluxo no topo a cada blowdown) |
| T3C01 (OSC exp.) | 9214 em 123,5 s | chegou a 1053 s sem parada do solver; interrompida pela guarda de disco |
| T3C13 (OSC exp.) | 9214 em 196,6 s | chegou a 524 s sem parada do solver; interrompida pela guarda |
| T3C05–T3C11, T4C01, T4C05, T4C17 | paradas A | fixtures: T3C11 e T3C06 completam +30 s; T3C05/T3C08 param no topo (3132); T4C01/T4C05 em α > α_c (8011); campanha completa não executada |

**FAMILY_A = PARTIAL**: a falha numérica de recuperação está eliminada; as paradas restantes são de modelo (refluxo no
topo, perda de hiperbolicidade acima de α_c); a travessia da faixa LINEAR é numericamente robusta mas não qualificada
fisicamente — o original confirma que v_B é contínuo na transição, mas a mede só em D ≤ 2,42 cm e num intervalo de Fr bem
mais largo que a faixa de 0,01 (§ 1.2).

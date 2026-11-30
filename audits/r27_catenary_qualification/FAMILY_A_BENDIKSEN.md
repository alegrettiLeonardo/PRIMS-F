# Família A — transição de Bendiksen em Fr_j = 3,5 (P2)

## Resumo

| Pergunta | Resposta | Grau |
|---|---|---|
| A correlação usada é a de Bendiksen (1984)? | É a forma impressa por Baliño, Burr & Nemoto (2010), Eqs. (32)–(36): C_d = 1,05 + 0,15 sen θ, U_d = √(gD)(0,35 sen θ + 0,54 cos θ) para Fr_j = \|j\|/√(gD) < 3,5; C_d = 1,2, U_d = 0,35√(gD) sen θ acima. Montgomery (2002, p. 151, Eqs. 5.43–5.48) atribui a Bendiksen C₀ = 1,05 + 0,15 sen²θ com Fr na velocidade superficial do líquido. O artigo original não pôde ser lido (registro UiO 10852/48939: HTTP 403; Elsevier sem acesso) | BBN 2010: **PROVEN** (código = Eqs. 32–36); original: **NOT_VERIFIED** |
| A forma impressa tem solução em toda parte? | não: em Fr_j = 3,5 há uma faixa de U₃ em que nenhum ramo é consistente (R14/R26) — **limitação matemática da correlação descontínua** | PROVEN (R26) |
| A transição `LINEAR` (código dos autores, Fr 3,495–3,505) é consistente? | sim: recuperação única para α < α_c (prova R26), hiperbólica (R26), derivadas exatas na faixa (320 verificações) | PROVEN |
| Por que as reexecuções LINEAR da R26 paravam (9214)? | **falha do localizador escalar da recuperação**, não ausência de raiz: as raízes ficam a ≤ 5·10⁻⁶ de uma quina da faixa; a derivada por diferenças atravessa a quina, o colchete colapsa em xtol com \|f\| ~ 10⁻¹²–10⁻¹⁰ > ftol, embora \|f\| ~ 10⁻¹⁵ seja atingível na raiz representável | **PROVEN** (18 de 18 falhas registradas em 4 casos) |
| Correção | `recovery_root_test='BRACKET'` (opt-in): ao atingir xtol sem \|f\| ≤ ftol, bisseção até \|f\| ≤ ftol ou floats adjacentes, com verificação de continuidade (um salto nunca é aceito como raiz) | implementada; teste 35 verificações PASS |
| Efeito | o 9214 some nas fixtures (5/5); T3C11 e T3C06 atravessam a transição e completam +30 s; T3C05 e T3C08 param depois, por **refluxo no topo do riser** (3132); T4C01 chega a α > α_c − 0,02 (validade da bolha longa) | ver campanha |
| Fora da faixa de validade | estados de blowdown com α ≥ α_c = 1/C₀ = 0,833 (ramo de alto Froude): a forma de bolha longa não vale (α_c < 1); a recuperação fica quase singular (1 − C₀α ≈ 0) | **MODEL_LIMITATION** |

## 1. Correlação publicada × implementada (P2.1)

Lido em BBN 2010 (PDF local, p. 647 da revista; índice 5 do PDF): Eqs. (32)–(36) como acima, Fr_j com |j| total. O
código (`scr/module_closure_law.f90`, `drift_coefficients_si`) é idêntico à forma impressa (R15: PASS; reconferido na R27).
Montgomery (2002), Eq. (5.43), dá C₀(θ) = C₀ᴴ + (C₀ⱽ − C₀ᴴ) sen²θ e Eq. (5.45) Fr com U_SL — outra variante, disponível
no PRIMS-F como `closure_riser=4` e **não misturada** com a 2 (`docs/IMPLEMENTATION_PHYSICS.md` § 179–181).
A diferença sen θ × sen²θ na base do riser (θ = 2,3°) é 0,0057 em C₀; no topo (θ ≈ 70°) é 0,0085. A R27 **não**
troca a variante: sem o original, qualquer escolha seria calibração. Sinais e unidades: U_d em m/s com √(gD), D = 52,54 mm;
θ medido da horizontal (positivo no riser); fluxo reverso: Fr com |j| e os mesmos coeficientes (extensão sem dados,
já registrada na R26 § 3.5).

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
fisicamente.

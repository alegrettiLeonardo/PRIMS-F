# R27.1 — Mapas de admissibilidade por variante e replay dos estados 8011

## 1. Método

Script `evidence/scripts/hyp_map.py` (espelho Python do fechamento verificado contra o Fortran a 4,4·10⁻¹⁶; feixe
`(M, B)` da derivação simbólica). Malha: p = 2 bar, 7 inclinações × 99 valores de α (0,01–0,99) × 281 valores de
`Fr = j/√(gD)` (escoamento ascendente e descendente) = 194 733 estados por variante. Classes: STRICTLY_HYPERBOLIC,
NON_HYPERBOLIC (par complexo), ILL_CONDITIONED, SINGULAR_TRANSFORMATION, DEFECTIVE. Dados: `evidence/maps/map_summary.csv`,
`recovery_monotonicity.csv`; matrizes completas (`map_<variante>.npz`, 37 MB) ficam fora do repositório em
`~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r271/maps/`. Não foram geradas figuras nesta rodada; só uma pressão foi
mapeada (o limite `α_c` depende de p apenas por `ρ_g/ρ_l`: 0,8343 a 1 bar, 0,8353 a 2 bar no ramo `C0 = 1,2`).

## 2. Resultado (p = 2 bar)

| variante | estritamente hiperbólico | não hiperbólico | mal cond. | fração não hip. ascendente | descendente | menor α não hip. | vel. acústica mín. (m/s) |
|---|---|---|---|---|---|---|---|
| BBN / STEP | 168 301 | 26 432 | 0 | 0,139 | 0,131 | 0,84 | 29,1 |
| BBN / LINEAR (R26) | 167 803 | 26 929 | 1 | 0,138 | 0,139 | 0,01 | 3,9 |
| BBN / WLINEAR | 164 887 | 29 622 | 224 | 0,133 | 0,178 | 0,26 | 16,3 |
| BBN / SMOOTH | 165 073 | 29 469 | 191 | 0,134 | 0,175 | 0,20 | 13,5 |
| BBN / VBHERM | 165 132 | 29 407 | 194 | 0,133 | 0,175 | 0,20 | 13,5 |
| BBN_SIN2 / STEP | 170 261 | 24 472 | 0 | 0,130 | 0,120 | 0,84 | 29,0 |
| BBN_SIN2 / LINEAR | 169 742 | 24 984 | 7 | 0,129 | 0,127 | 0,01 | 5,0 |
| BBN_SIN2 / WLINEAR | 166 172 | 28 395 | 166 | 0,127 | 0,171 | 0,23 | 19,9 |
| BBN_SIN2 / SMOOTH | 166 422 | 28 155 | 156 | 0,128 | 0,167 | 0,17 | 17,0 |
| BBN_SIN2 / VBHERM | 166 515 | 28 060 | 158 | 0,127 | 0,167 | 0,17 | 17,0 |
| B1984 / STEP | 170 485 | 24 064 | 184 | 0,128 | 0,117 | 0,84 | 28,3 |
| B1984 / LINEAR | 171 539 | 22 914 | 280 | 0,122 | 0,112 | 0,01 | 6,6 |
| B1984 / WLINEAR | 167 041 | 27 468 | 224 | 0,127 | 0,161 | 0,22 | 24,9 |
| B1984 / SMOOTH | 167 339 | 27 179 | 215 | 0,127 | 0,156 | 0,17 | 21,7 |
| B1984 / VBHERM | 167 323 | 27 199 | 211 | 0,127 | 0,156 | 0,17 | 21,7 |
| **B1984 / SMOOTH / DOWN** | **179 028** | **14 167** | 1 538 | 0,127 | **0,000** | **0,76** | 21,7 |

Leitura:

1. **Nenhuma variante é hiperbólica em todo o domínio.** Em todas, os estados com `α ≳ 0,84` são não hiperbólicos
   (12–14 % da malha em escoamento ascendente). É propriedade dos ramos (`C0 > 1` constante), não da transição.
2. Para STEP o conjunto não hiperbólico é exatamente `{ε < 0}` na malha (`nonhyp_with_eps_pos = 0`,
   `hyp_with_eps_neg = 0`). Para as demais variantes há no máximo 2 estados com `ε > 0` e par complexo (faixa `ε*` do
   § 3 da derivação) e 1 com `ε < 0` classificado hiperbólico (VBHERM, autovalores a 10³ m/s; classificação no limite
   de tolerância).
3. As transições contínuas **reduzem** a fração não hiperbólica em escoamento ascendente (0,139 → 0,133 em BBN) e
   **aumentam** em escoamento descendente (0,131 → 0,175) quando combinadas com a extensão `ABS`: o intervalo espelhado
   em `j < 0` tem `dg/dj` grande e `α_c` cai para 0,17–0,26 (`CONSTITUTIVE_TRANSITION_AUDIT.md` § 4).
4. Com a regra descendente de Bendiksen (`C0 = 0,98`) não resta nenhum estado não hiperbólico em `j < 0`; os 14 167
   restantes estão em `j > 0`, α ≥ 0,76. É a variante com maior domínio hiperbólico (91,9 % da malha contra 86,4 %
   de BBN/STEP). Os 1 538 estados "mal condicionados" ficam junto à quebra em `j = 0` e à superfície `α_c`.
5. A rampa LINEAR da R26 tem velocidade acústica mínima de 3,9–6,6 m/s e estados não hiperbólicos a partir de α = 0,01
   dentro da rampa: é a pior das transições neste critério.
6. `max |λ₂ − u_g|`: 4·10⁻⁵ m/s (BBN/STEP) e 2,6·10⁻⁴ m/s (B1984/STEP). Dentro dos intervalos de transição a
   identificação de `λ₂` pela ordenação dos autovalores deixa de ser confiável (velocidades acústicas de poucos m/s ou
   divergentes) e a diferença tabulada (50–74 m/s; 1 093 m/s em um estado de VBHERM) **não** mede a onda de vazio; não
   foi analisada além disso.

Monotonicidade da recuperação (`recovery_monotonicity.csv`, 672 linhas): `min (∂U₃/∂j)/ρ_l` por variante, θ e α, número
de células não monótonas, lacuna sem raiz e sobreposição em kg m⁻² s⁻¹. Para STEP a recuperação tem até 3 trocas de sinal
em qualquer α (salto), como esperado.

## 3. Replay dos estados 8011 (`evidence/scripts/replay8011.py`)

Leitor próprio do `checkpoint.dat` (texto, 17 algarismos = dupla exata), inversão própria da EOS, raízes de
`U₃(j)` por varredura em `j ∈ [−60, 60] m/s` (unicidade reportada, não assumida), autovalores de `A = B M⁻¹` por célula e
da matriz de caminho de Gauss–Legendre de 3 pontos por face (a quadratura de `calculate_roe_matrix`).

| | FA2_T4C01_BRACKET | FA2_T4C05_BRACKET |
|---|---|---|
| último estado aceito | t = 128,640 s, passo 2092 | t = 184,077 s, passo 3040 |
| células bifásicas do riser | 47 | 46 |
| células com `ε < 0` | célula 100: α = 0,83947, α/α_c = 1,00001, ε = −1,35·10⁻⁵ | célula 100: α = 0,83955, α/α_c = 1,00012, ε = −1,17·10⁻⁴ |
| autovalores da célula 100 | par complexo, Im = 4,8·10³ m/s | par complexo, Im = 1,6·10³ m/s |
| células complexas com `ε > 0` | nenhuma | nenhuma |
| vizinhas (99, 101–103) | α/α_c = 0,9973–0,9999, reais, |λ| = 340–1880 m/s | α/α_c = 0,994–0,9994, reais, |λ| = 230–760 m/s |
| `Fr_j` da célula 100 | 0,36 (ramo baixo, θ = 75,2°) | 0,79 (ramo baixo) |
| velocidades na célula 100 | `u_l = −1,79`, `u_g = +0,65 m/s` (contracorrente) | `u_l = −1,78`, `u_g = −0,34 m/s` |
| faces com matriz de caminho complexa | nenhuma com a seleção de raiz do replay | face 100–101 (nó 1 complexo), Im = 1,1·10³ m/s |
| células com mais de uma raiz de recuperação | 95–104 (2–3 raízes) | 95–104 (2–3 raízes) |

Conclusões do replay:

- A hipótese `α C0 > 1` está **confirmada na forma exata**: nos dois casos o último estado aceito já contém uma célula
  com `ε < 0` (α acima de `α_c` por 1·10⁻⁵ e 1,2·10⁻⁴), no ramo baixo, a 75° — topo do riser, líquido descendo a
  1,8 m/s. O primeiro evento causal é a **célula aceita** cruzar `α_c`; o 8011 é levantado no passo seguinte, na
  autoestrutura da face que envolve essa célula.
- Não há estado complexo com `ε > 0`: o 8011 não é um artefato da quadratura de caminho nesses estados (embora Romate
  1998 mostre que poderia ser, em geral).
- O Newton **aceitou** o passo que levou a célula 100 a `ε < 0` (o solver não verifica hiperbolicidade do estado
  aceito, só a da face no passo seguinte): convergência não é admissibilidade.
- Limitação do replay: nas células 95–104 a recuperação tem 2–3 raízes com a rampa LINEAR (α ≈ 0,84, rampa estreita);
  o replay escolhe a de menor `|j|`, o solver usa a história. Em T4C01 isso basta para a face 100–101 sair real no replay
  e complexa no solver. A identificação da face exata do 8011 em T4C01 fica **não reproduzida**; a causa (célula com
  `ε < 0`) é a mesma.
- Jacobiano em precisão quádrupla: **não refeito nesta rodada**. A auditoria da R27 (`MUSCL_JACOBIAN_QUAD_AUDIT.md`,
  incluindo `U₃` da célula 64) continua sendo a evidência disponível; as transições novas têm `dg/dj` analítico
  verificado contra diferença finita no teste unitário, não contra precisão quádrupla.

## 4. Fixtures 8011 por variante (ver `CLOSURE_ABLATION.csv`)

| fixture | BBN LINEAR (R27) | BBN SMOOTH | BBN_SIN2 SMOOTH | B1984 SMOOTH | B1984 SMOOTH + descendente | B1984 VBHERM |
|---|---|---|---|---|---|---|
| T4C01 (+30 s) | 8011 em 128,64 s | 8011 em 127,18 s | 6000 em 127,61 s (Newton; α a 2,3 % de α_c) | 3623 na junção em 109,60 s | 3623 na junção em 109,60 s | concluído; 86 passos na faixa de aviso de α_c |
| T4C05 (+30 s) | 8011 em 184,08 s | 8011 em 184,08 s (idêntico) | 8011 em 184,59 s | concluído; 131 passos na faixa de aviso | concluído; **0** passos na faixa de aviso | concluído; 131 passos na faixa de aviso |

- Em T4C05 a trajetória nunca entra no intervalo de transição: SMOOTH, LINEAR e a variante sem BRACKET dão o **mesmo**
  8011 no mesmo instante. A transição é irrelevante para esse 8011.
- `B1984` (`ABS`) conclui porque `C0L(75°) = 1,187` contra 1,195 de BBN, isto é `α_c = 0,844` contra 0,839: a célula
  crítica (α = 0,8395) fica 0,5 % abaixo do limite. **Não é a remoção do mecanismo**; é uma margem de 0,005 em α.
  Concluir a janela de 30 s não qualifica a variante.
- A célula crítica de T4C05 está em escoamento **descendente** (`j = −0,57 m/s`, líquido e gás descendo); a de T4C01
  em `j = +0,26 m/s` (contracorrente com `j > 0`). Com a regra descendente de Bendiksen (`C0 = 0,98` em `j < 0`)
  `α C0 < 1` para todo α: em T4C05 o monitor não registra nenhum passo na faixa de `α_c`. Aqui o mecanismo **é**
  removido — mas a regra `C0 = 0,98` vem de dados em −30° < θ < 0 e está sendo usada a 75° de inclinação, onde o
  original não tem dados (a bolha se desfaz em inclinações negativas fortes). É extrapolação constitutiva, não
  qualificação.
- Em `j > 0` (T4C01) nenhuma variante implementada remove `α_c`. A configuração `B1984` + `VBHERM` + descendente (V6)
  conclui T4C01 com 14 passos na faixa de aviso, na célula de saída (α = 0,828 contra o limite de aviso 0,841).
- **Todas** as janelas concluídas, com qualquer variante, têm líquido entrando pelo contorno do topo
  (`TOP_BOUNDARY_QUALIFICATION.md` § 2.1): a composição no topo do riser nessas janelas é em parte imposta pelo
  contorno, e com ela a distância a `α_c`. Os resultados desta tabela não são previsões físicas.
- Os estados de partida foram gerados com o fechamento BBN; reiniciar com outro fechamento muda as velocidades
  recuperadas no primeiro passo (o 6000 de B1984/SMOOTH em T4C01 ocorre 0,07 s após o restart). A comparação "com tudo o
  mais congelado" é válida para o código e as opções, não para o estado inicial.

`HYPERBOLICITY = PARTIAL`: derivação fechada e confirmada por três fontes; mapa e replay concordam; a perda de
hiperbolicidade **permanece** em todas as variantes implementadas.

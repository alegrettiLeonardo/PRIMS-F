# Família B — formação do selo com refluxo do riser (P1)

## Resumo

| Pergunta | Resposta | Grau |
|---|---|---|
| Causa raiz das paradas 1623/1624/3623/9623/9624 | critério de parada inatingível do Newton interno da face da junção (configuração de selo com líquido à esquerda): o resíduo de vazão de líquido é medido relativo a \|F₁\|, que passa por zero quando o líquido da junção inverte; o piso de arredondamento absoluto de F₁ (≈ a·ulp(ρ_l)) fica acima de 10⁻¹¹\|F₁\| | **PROVEN** (5 de 5 casos de junção) |
| A face tem solução nesses estados? | sim: raiz única, interseção transversal, número de condição 19–450 | **PROVEN** |
| T4C06 | outro mecanismo: inversão do escoamento no **topo** do riser (contorno de saída, status 3132 BC_DATA_REQUIRED); a junção resolve G_l* = −255 kg m⁻² s⁻¹ | **SUPPORTED** (1 caso) |
| Correção | `junction_seal_flux_scale='ACOUSTIC'` (opt-in): r₁ medido na escala P/c_l, a mesma precisão relativa em pressão de r₂; `junction_seal_face_tol` inalterado | implementada, teste 464 verificações PASS |
| A junção admite formação, ruptura e recessão do selo com refluxo de líquido? | admite o refluxo de líquido pela junção enquanto a onda de vazio do riser segue para cima (λ₂ > 0, j no traço > −V_gj/C₀ = −0,376 m/s); além disso não há configuração admissível (arraste de gás para o oleoduto) | PROVEN (limite) / campanha em andamento |

## 1. Reprodução (P1.1)

Fixtures determinísticas: o `restart.dat` gravado no término de cada corrida R26 (último estado aceito) foi copiado para
`r27/decks/FB_<caso>.restart_source.dat` (e para o backup R27). Reiniciar desse arquivo com o deck efetivo da R26
reproduz a parada no primeiro passo, com o mesmo status e o mesmo instante, em duas execuções independentes:

| Caso | Instante | Status R26 | Etapa | Reprodução (2×) |
|---|---|---|---|---|
| T3C03 | 83,342 s | 9624 | PREPARE_DISSIPATION | idêntica |
| T3C04 | 56,232 s | 9623 | PREPARE_DISSIPATION | idêntica |
| T4C02 | 94,058 s | 9623 | PREPARE_DISSIPATION | idêntica |
| T4C04 | 97,150 s | 3623 | ASSEMBLY (Newton) | idêntica |
| T4C09 | 104,477 s | 9623 | PREPARE_DISSIPATION | idêntica |
| T4C06 | 95,726 s | 6000 (propostas 3132 na face 104) | Newton | idêntica |

9623/9624 = 8000 + 1623/1624: a dissipação defasada é recalculada no **estado já aceito** e a face da junção falha; a
corrida não pode recuar o passo. 3623 = 2000 + 1623: a mesma falha numa proposta do Newton.

## 2. Primeiro estado problemático (P1.2)

Binário diagnóstico (`prims_f_r27_t1diag`, cópia com despejo; a árvore de trabalho não foi alterada para isso): no primeiro
1623/1624 grava os estados das células (x = traço do oleoduto, y = célula da base do riser), o iterado q = (p_L*, p_M), o
resíduo, as escalas, o jacobiano por diferenças, a busca linear (51 passos 2⁻ᵏ) e quatro varreduras 2-D do resíduo
(61 × 61, semilarguras 2|Δq|, 10⁻⁹, 10⁻⁶ e 10⁻³ relativas). Todos os casos estão na configuração 8 (líquido à esquerda,
frente rastreada no oleoduto), contexto `prepare` e Newton.

| Caso | F₁ (kg m⁻² s⁻¹) | α na base do riser | r₁ absoluto | r₁/\|F₁\| | r₂ relativo | σ_min / σ_max (escalados) | cond |
|---|---|---|---|---|---|---|---|
| T3C03 | −0,219 | ~6·10⁻¹⁰ | 6,1·10⁻¹³ | 3,6·10⁻¹⁰ (40 it. → 1624) | 5,9·10⁻¹³ | 1,415 / 561 | 397 |
| T3C04 | +0,413 | ~1·10⁻⁷ | 2,3·10⁻¹³ | 7,2·10⁻¹¹ | 2,1·10⁻¹³ | 1,411 / 591 | 419 |
| T4C02 | −6,70 | ~4·10⁻⁹ | 6,6·10⁻¹³ | 1,3·10⁻¹¹ | 1,1·10⁻¹⁴ | 1,415 / 27,0 | 19 |
| T4C04 | +2,55 | ~6·10⁻⁸ | 1,1·10⁻¹² | 5,7·10⁻¹¹ | 3,9·10⁻¹⁶ | 1,415 / 119 | 84 |
| T4C09 | +6,61 | ~6·10⁻⁵ | 1,3·10⁻¹² | 2,5·10⁻¹¹ | 2,4·10⁻¹⁶ | 1,079 / 486 | 450 |

Leitura:

- o jacobiano é bem condicionado e as varreduras mostram r₁ e r₂ trocando de sinal no centro: **a raiz existe, é única e
  o iterado já está nela** dentro do arredondamento;
- a busca linear não reduz r₁ porque, abaixo de ~10⁻¹² em valor absoluto, F₁ é ruído de arredondamento: a onda acústica do
  líquido calcula m* = U₃ + (u − a)(ρ_l(p) − ρ), com a = 11 523 (unidades adimensionais) multiplicando uma diferença de
  densidades quantizada em ulp(1) = 2,2·10⁻¹⁶ ⇒ piso ≈ 2,5·10⁻¹²;
- o critério antigo exige |r₁| ≤ 10⁻¹¹·max(|F₁|, 10⁻⁸): só é atingível se |F₁| ≳ 0,25 (≈ 32 kg m⁻² s⁻¹). Os casos de
  vazão baixa chegam a F₁ → 0 justamente na formação do selo, quando o líquido do riser começa a cair (inversão);
- dois casos já têm F₁ < 0 (T3C03, T4C02): o refluxo de líquido pela junção **é resolvido** pela configuração; só o teste
  de parada falha.

Classificação: **IMPLEMENTATION_ERROR** (critério de parada mal escalonado), não JUNCTION_ERROR de existência, não
CLOSURE_ERROR, não perda de hiperbolicidade. A contracorrente do riser (Bendiksen recupera j < 0 de forma única) não é a
causa.

## 3. Correção (P1.4–P1.5)

Derivação: pela onda acústica do líquido, um erro δp na pressão do traço produz δF₁ = δp/a e δF₃ = π_P δp. Medir r₂ na
escala P = π_P p_L* (como já era) e r₁ na escala P/a dá **a mesma precisão relativa em pressão às duas condições**. A
opção `junction_seal_flux_scale='ACOUSTIC'` usa sc₁ = max(|F₁|, P/a) só na configuração 8 (líquido à esquerda), onde a
derivação é exata (traço monofásico). H4/H7 inalteradas. `junction_seal_face_tol` = 10⁻¹¹ inalterado. Padrão `FLUX` =
comportamento anterior, byte a byte. Precisão absoluta resultante em F₁: ≤ 10⁻¹¹·P/a ≈ 1,2·10⁻¹¹ (≈ 1,6·10⁻⁹ kg m⁻² s⁻¹),
irrelevante para a conservação (a face devolve um único vetor de fluxo para as duas células).

Não é afrouxamento de tolerância após observar resultados: o valor de tolerância não muda; muda a escala do resíduo de uma
equação, que no critério anterior degenerava para 10⁻⁸ e exigia precisão abaixo da representável.

Teste `tests/test_junction_seal_flux_scale.f90` (464 verificações, PASS):

- varredura de 81 pontos da inversão (F₁ de +4,3 a −4,6 kg m⁻² s⁻¹): `ACOUSTIC` resolve todos; `FLUX` falha em 30
  (sempre 1623/1624), reproduzindo o defeito;
- verificação independente do fluxo aceito pela onda do líquido recalculada a partir de p_L* (desvio ≤ 0,14 da
  tolerância); fluxo de gás exatamente zero; F₁ monótono com uma única troca de sinal;
- onde `FLUX` converge, os dois critérios dão o mesmo fluxo dentro da tolerância;
- limite de admissibilidade (λ₂ = 0) detectado com status 1621 e localizado em j_traço = −0,37647 m/s = −V_gj/C₀
  (ver `JUNCTION_WAVE_CURVES.md`).

Fixtures com o binário r27b (+20 s após o instante de falha):

| Caso | `FLUX` (padrão) | `ACOUSTIC` |
|---|---|---|
| T3C03 | 9624 em 83,342 s | completa (103,34 s) |
| T3C04 | 9623 em 56,232 s | completa (76,23 s) |
| T4C02 | 9623 em 94,058 s | completa (114,06 s) |
| T4C04 | 3623 em 97,150 s | completa (117,15 s) |
| T4C09 | 9623 em 104,477 s | completa (124,48 s) |
| T4C06 | 6000 em 95,726 s (saída, 3132) | 6000 em 95,726 s (inalterado: outro mecanismo) |

## 4. T4C06 e o refluxo na saída (P1.6)

No último estado aceito de T4C06 a coluna inteira do riser desce (G_l* = −255 kg m⁻² s⁻¹ na junção, j ≈ −0,26 m/s, dentro
do limite de admissibilidade da junção) e o escoamento no topo inverte. O contorno padrão de saída (`outlet_backflow=
'REFUSE'`) recusa um estado com duas características entrando (3132, dado de contorno necessário); o passo cai até
6,4·10⁻⁸ s e a globalização esgota. `RESERVOIR` (R22) exige a composição α_res ∈ (0, 1) do fluido que entra pelo topo; o
separador fornece gás (α → 1), que o fechamento Bendiksen não representa (α < α_c ≈ 0,84). Escolher α_res seria impor um
dado de contorno sem fonte. Classificação: **MODEL_LIMITATION / condição de contorno** (refluxo de gás do separador para
o riser). Não resolvido nesta rodada; ver STATUS para o teste exploratório, se executado.

## 5. Campanha da família B (P1.7) — PARTIAL

Decks efetivos da R26 (mesma física, N51, Euler/Roe, Δt_max 0,0625 s, mesmas opções), classificador congelado.

| Caso | R26 | só `ACOUSTIC` (B27, binário r27b) | conjunto R27 (ACOUSTIC + LINEAR + BRACKET, r27e) |
|---|---|---|---|
| T3C03 | 9624 em 83,3 s | — | **completa 4270 s** (retomada após a parada de disco): ciclos SS1 de T = 353,5 s, A = 0,557 bar, L_s = 79 m, perda de 54 % do líquido do riser; conservação PASS (3,4·10⁻⁹ kg); **fora do domínio**: refluxo de líquido no topo ~30 s por ciclo (evento 2) |
| T3C04 | 9623 em 56,2 s | passa a junção; pára em 468 s com 9214 (transição Fr_j na forma STEP = família A) | não executado (recurso) |
| T4C02 | 9623 em 94,1 s | passa a junção; pára em 236 s com 3004 na face de saída (lacuna STEP, família A) | não executado |
| T4C09 | 9623 em 104,5 s | ciclos de T ≈ 517 s até 2131 s, interrompida pela guarda (recurso) | não executado |
| T4C04 | 3623 em 97,2 s | fila (cancelado) | não executado |
| T4C06 | 6000 em 95,7 s (topo, 3132) | — | não executado |

Leitura: com a correção da junção, nenhum caso da família B volta a parar na junção. Os casos de vazão baixa revelam o
mecanismo seguinte (transição Fr_j no blowdown, que a forma STEP não resolve) e, com o conjunto R27, o refluxo de líquido
no topo durante o blowdown. Formação, crescimento, refluxo pela junção e recessão do selo são exercitados repetidamente
(contagem nos registros do solver):

| Corrida | selos formados / desfeitos | registros da junção com G_l* < 0 | episódios de refluxo | menor G_l* (kg m⁻² s⁻¹) |
|---|---|---|---|---|
| R27_T3C03_R (1601–4270 s) | 12 / 12 | 2,3 % | 28 | −61,0 |
| B27_T4C09 (0–2131 s) | — | 7,0 % | 12 | −212,2 (j ≈ −0,21 m/s, dentro do limite −0,376 m/s) |
| R27_T3C12_R (801–1500 s) | 14 / 13 | 3,3 % | 21 | −86,6 |

**FAMILY_B = PARTIAL**: falha numérica eliminada e refluxo pela junção resolvido de forma conservativa; qualificação física
bloqueada pelo contorno do topo e pela campanha incompleta.

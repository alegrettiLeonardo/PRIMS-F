# Comparação R26 × R27

Fontes: `R26_CATENARY_BASELINE.json` (congelado), `R27_CASE_MATRIX.csv` (mesmo classificador congelado, critérios R27 de
conservação e domínio fixados antes do mapa), regressão `evidence/regression/final27_summary.txt`.

Conjunto R27 = opções do mapa R26 + `junction_seal_flux_scale='ACOUSTIC'` + `bendiksen_transition='LINEAR'` +
`recovery_root_test='BRACKET'` + `domain_monitor='WARN'`; mesmos decks (física, malha N51, Euler/Roe, Δt 0,0625),
binário de campanha `prims_f_r27e` (= código final exceto a inicialização de `bdf_reason`, que só afeta
`restart_step0.dat` de corridas BDF2).

## Execução do mapa R27 (limite de recurso)

O mapa de 41 casos com o conjunto R27 foi lançado às ~09:00 e **interrompido duas vezes por falta de disco causada fora do
WSL** (08:38 e 11:31: o pagefile do Windows cresceu de 14,9 para 32,4 GB com a memória comprometida do sistema a
~51/54 GB); uma terceira parada preventiva (13:29, memória comprometida 54,2/54,6 GB) interrompeu o caso 2. Após a
decisão do usuário de finalizar a rodada, só as corridas mais informativas foram completadas. Resultado: 4 casos
completos, 5 interrompidos (`RESOURCE_LIMIT`, restart preservado, nenhuma parada do solver), 32 não executados.

## Indicadores

| Indicador | R26 | R27 | Variação |
|---|---|---|---|
| Casos executados (mapa) | 38 de 41 | 9 de 41 (4 completos, 5 interrompidos por recurso) | mapa R27 **incompleto** |
| Casos numericamente concluídos | 19 (19 paradas do solver) | 4 de 4 que rodaram até o fim; **0 paradas do solver** nas 9 corridas R27 | ver nota 1 |
| Casos fisicamente qualificados (critério R27) | não avaliável (sem monitor de domínio) | 2 (T3C21, T4C15); T3C02 idêntico bit a bit à R26 nos 912 s executados | — |
| Regimes corretamente classificados (× experimento) | 9/19 | T4C15 e T3C21 iguais à R26; T3C03 SS1 = exp. SS1; T3C12 SS1 × exp. SS3 | amostra pequena |
| Família B qualificada | 0/6 completa | fixtures 5/5 passam o ponto de falha; T3C03 completa (fora do domínio: refluxo no topo); T4C09 só-ACOUSTIC chegou a 2131 s (interrompida); T3C04/T4C02 só-ACOUSTIC param depois na família A (forma STEP) | PARTIAL |
| Família A qualificada | 0/13 completa | fixtures: 2/5 completam +30 s; T3C12 completa (fora do domínio: transição Fr_j e refluxo no topo); T3C01 e T3C13 passaram muito além das paradas R26 (1053 s × 123,5 s; 524 s × 196,6 s) até a interrupção por recurso | PARTIAL |
| SS1 qualificados | 6 válidos (sem critério de domínio) | 1 (T3C21) + T3C02 idêntico à R26 em 912 s (sem completar) | — |
| SS2 qualificados | 0 (6 reproduzidos, sem convergência) | 0 (não executados) | — |
| SS3 qualificados | 0 | 0 | — |
| Violações conservativas | 0 (pior 4,2·10⁻⁶ kg) | 0 (pior 3,4·10⁻⁹ kg líquido, T3C03) | — |
| Falhas temporais (globalização sem causa constitutiva) | incluídas nas 19 | 0 nas corridas R27 | — |
| Falhas de junção (1623/1624/3623/9623/9624) | 6 (família B) | 0 nas corridas R27 | corrigido (opt-in) |
| Falhas de recuperação (9214/3004 com raiz existente) | 7 (LINEAR) | 0 com `BRACKET` (18/18 estados recuperados no teste) | corrigido (opt-in) |
| Regressões | — | 0: caminho padrão e opções R13–R26 bit a bit; casos R26 do mapa reexecutados com o conjunto R27 dão os mesmos T e A em todos os algarismos (T3C21, T4C15, T3C02) | — |
| Tempo N401 | ≈ 37 h para 650 s (estimativa, 0,0049 s/s) | medido: 178 s de CPU por s simulado ⇒ ≈ 32 h; 64 % na face da junção | perfil, sem otimização |
| Pico de memória N401 | não medido | 19,1 MB (RSS) | memória não limita |

Nota 1: "numericamente concluído" = corrida que chegou a `time_dim` sem parada do solver. Nas R27, as paradas que restam
nas fixtures/corridas exploratórias são de **modelo**, não do solver: refluxo no topo que exige dado do separador (3132) e
perda de hiperbolicidade acima de α_c (8011).

## Casos (detalhe em `R27_CASE_MATRIX.csv`)

| Caso | Família | Exp. | R26 | R27 | T (s) R26 → R27 | A (bar) R26 → R27 | Status R27 |
|---|---|---|---|---|---|---|---|
| T3C02 | — | SS1 | SS1 | interrompida em 912,6 s (recurso); monitor, conservação, junção e frentes **idênticos bit a bit** à R26 até lá | 77,81 → (idem) | baseline → (idem) | RESOURCE_LIMIT |
| T3C21 | — | OSC | SS1 | SS1 | 35,875 → 35,875 | 0,0775 → 0,0775 | QUALIFIED |
| T4C15 | — | OSC | STABLE | STABLE | — | — | QUALIFIED |
| T3C03 | B | SS1 | NUMERICAL_FAILURE (83,3 s) | SS1 | — → 353,5 | — → 0,557 | SS1_OUTSIDE_DOMAIN (refluxo no topo ~30 s por ciclo) |
| T3C12 | A | SS3 | NUMERICAL_FAILURE (149,6 s) | SS1 | — → 111,0 | — → 0,659 | SS1_OUTSIDE_DOMAIN (transição Fr_j e refluxo no topo a cada blowdown) |
| T3C01 | A | OSC | NUMERICAL_FAILURE (123,5 s) | interrompida em 1053 s (recurso) | | | RESOURCE_LIMIT |
| T3C13 | A | OSC | NUMERICAL_FAILURE (196,6 s) | interrompida em 524 s (recurso) | | | RESOURCE_LIMIT |
| T3C18 | — | OSC | SS2 | interrompida em 19 s (recurso) | | | RESOURCE_LIMIT |
| T4C08 | — | SS1 | não executado | interrompida em 1384 s (recurso) | | | RESOURCE_LIMIT |
| demais 32 | | | | não executados | | | NOT_RUN |

## Comparação física dos novos ciclos

| Caso | Exp. (BBN 2010) | Modelo BBN 2010 | PRIMS-F R27 | perda de líquido do riser por ciclo |
|---|---|---|---|---|
| T3C03 | SS1, T = 228 s, ΔP = 0,74 bar | T = 397 s, ΔP = 0,59 bar, x_max 8,75 m | T = 353,5 s (−11 % do modelo BBN; +55 % do exp.), A = 0,557 bar | 54 % |
| T3C12 | SS3, T = 94,6 s, ΔP = 0,83 bar | T = 120 s, ΔP = 0,70 bar | T = 111,0 s (−7,5 % do modelo BBN; +17 % do exp.), A = 0,659 bar | 65 % |

Os dois casos de vazão baixa, que a R26 não completava, dão a maior amplitude e a maior perda de líquido do mapa (54–65 %
contra ~20 % no caso 2), mais perto do comportamento experimental de blowdown profundo. São resultados **não convergidos**
(N51 Euler) e **fora do domínio qualificado** (refluxo no topo; T3C12 também atravessa a transição Fr_j).

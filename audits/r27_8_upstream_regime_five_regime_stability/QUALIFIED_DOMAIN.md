# R27.8 — P6.8 Domínio qualificado

Configuração: **K_R** (`prims_f_r278_k`, BE, N51, Δt_max = 0,0625 s, J3 ADJACENT_CELL + FLOW_RATES, INTEGRAL M = 2,
eventos FROZEN, NATURAL, REFINE). O domínio é a interseção dos oito domínios de P6.8. Cada linha diz o que foi medido e
onde, e se aquele domínio limita os casos BBN 2010.

## 1. Interseção

| domínio | o que limita | evidência | situação |
|---|---|---|---|
| experimental | P_s 1,7–4,2 bar abs, j_g0 0,03–1,9 m/s, j_l0 dos casos BBN 2010 (Tabelas 3 e 4); 54 casos no universo, 41 prioritários | [EXPERIMENTAL_UNIVERSE_41_54.csv](EXPERIMENTAL_UNIVERSE_41_54.csv) | definido |
| constitutivo | estratificado no oleoduto, deriva de Burr (Bendiksen, perfil de Shi no limite de gás) no riser, seleção dinâmica Taitel–Dukler | [UPSTREAM_REGIME_SELECTION_DERIVATION](UPSTREAM_REGIME_SELECTION_DERIVATION.md), [TAITEL_DUKLER_LIQUID_LEVEL_AUDIT](TAITEL_DUKLER_LIQUID_LEVEL_AUDIT.md) | **limita**: o fechamento estratificado deixa de ter raiz H4 na rarefação profunda do lado do oleoduto da junção (T3C11 97,10 s; T3C17 260–285 s) |
| hiperbólico | espectro real do fechamento estratificado; a banda de mistura de u_i (Re 2000–2200) é a causa provada de não hiperbolicidade (R27.6) | `domain_events.csv` (ALPHA_CRITICAL, RISER_COUNTERCURRENT), CRITICAL_FAILURES §3.8 (código 13 / −7) | eventos de fronteira presentes em todas as corridas cíclicas (`domain_monitor = WARN`), sem término |
| característico | a conexão acústica H4 da junção exige a curva integral da onda 1 dentro do domínio estratificado | [CHARACTERISTIC_REGIME_SELECTION](CHARACTERISTIC_REGIME_SELECTION.md), CRITICAL_FAILURES §3.6/§3.9 | **limita** (o mesmo limite da linha constitutiva) |
| recuperação admissível | busca de raiz primitiva com peças congeladas (códigos 13/14) | CRITICAL_FAILURES §3.7, §3.10 | **limita**: a estagnação do gás na junção (Re_g → 0 num sub-passo) derruba o `prepare` em T4C07 com Δt/4 (§3.10). A causa está provada: é a localização do evento sem contração. A correção opt-in CONTRACT foi verificada no reprodutor, mas não faz parte de K_R |
| positividade | fluxo de gás LIMITED, líquido BOUND, ACTIVE_SET, FACTORED | `run_status.txt` (`gas_flux_positivity = LIMITED`, massa limitada ≤ 1e-14 kg) | PASS em todas as corridas K_R |
| estabilidade | estacionário linearizado (J_FULL), par dominante convergido com a malha | [GLOBAL_EIGENVALUE_ANALYSIS.csv](GLOBAL_EIGENVALUE_ANALYSIS.csv), [plots/spectrum_mesh.png](plots/spectrum_mesh.png) | T4C20 estável (σ < 0) e T3C17 instável (σ > 0), coerentes com o transiente; o ciclo-limite não é coberto pela análise linear |
| convergência numérica | T4C07: as malhas N51/N101/N201 convergem monotonicamente (GCI de r 0,38 %, todas SS1); os passos Δt e Δt/2 dão a mesma classe, com r a menos de 0,5 %; Δt/4 falha | [SS2_T4C07_CONVERGENCE](SS2_T4C07_CONVERGENCE.md) §4 | malha PASS, tempo PARTIAL (DT4 FAIL) |

**Conservação:** em todas as corridas K_R, max |ΔM|/M ≤ 7,5e-12 por fase
([FIVE_REGIME_VALIDATION_MATRIX.csv](FIVE_REGIME_VALIDATION_MATRIX.csv)). Nas 10 corridas K_R com `run_status.txt`, o resíduo convergido
da quantidade de movimento da mistura fica em ≤ 3,8e-6 Pa, e o salto RH da frente em ≤ 5,0e-7 Pa
([KR_momentum_pressure.txt](../../validation/diagnostics/ss1_mesh_20261123/evidence/r278/resources/KR_momentum_pressure.txt)).

## 2. O domínio qualificado, em termos dos casos

O modelo K_R fica dentro de todos os domínios durante a corrida inteira quando o **lado do oleoduto da junção não sofre
rarefação profunda nem estagnação de gás**. Medido nesta rodada:

- dentro: T4C20 (STABLE), T3C02 (SS1), T4C03 (SS2), T4C07 N51/N101/DT2 (SS1 contra SS2 experimental: dentro do
  domínio, mas com erro de regime), T3C12 (INDETERMINATE em 600 s), T4C18 (SS2 contra OSC experimental);
- fora: T3C11 (SS3 experimental, parada em 97 s) e T3C17 (OSC experimental, parada quando a oscilação crescente
  atinge ~0,1 bar de amplitude, entre 260 e 285 s).

As duas saídas de domínio ocorrem nos regimes que exigem **reabertura rápida da base do riser** com gás chegando
pelo oleoduto (SS3) ou **oscilação crescente da junção** (OSC). Nos dois casos, a onda acústica do oleoduto chega ao
limite do fechamento estratificado.

`QUALIFIED_DOMAIN = PARTIAL`: o domínio está delimitado pelos casos medidos, mas a fronteira em (P_s, j_g0, j_l0) não
foi mapeada. Mapeá-la exigiria parte da campanha, que não foi autorizada.

## 3. Limitações registradas

- **Condição superior.** Saída GAS_RESERVOIR com perfil de limite de gás (R27.2), sem separador. A geometria do topo
  do rig continua sendo decisão pendente do usuário (R27.1).
- **Contracorrente.** `COUNTERCURRENT_APPLICABILITY = PARTIAL` (TAITEL_DUKLER §): sem raiz contracorrente, a célula fica
  em deriva; eventos RISER_COUNTERCURRENT aparecem em `domain_events.csv` sem término.
- **Transições constitutivas.** A comutação laminar/turbulenta de Re_g na curva acústica é tratada por eventos
  FROZEN localizados (§3.4/§3.5). Quando a solução cruza a comutação em direção a u_g → 0 dentro de um sub-passo, a
  peça congelada não é avaliável na localização do evento. A causa está provada, e a correção opt-in CONTRACT, fora de K_R, foi verificada no reprodutor (§3.10).
- **Limite do fechamento estratificado** (MODEL_DOMAIN_LIMIT, T3C11 e T3C17): decisão de modelagem do usuário.
  Opções registradas:
  1. junção crítica/sônica;
  2. transição constitutiva quando a onda atinge o limite estratificado;
  3. extensão do domínio do fechamento.

# R27.6 — Estados críticos T3C11 102,404 s, T3C05 41,084 s, T3C05/BDF2 44,703 s

Fonte dos estados: `last_rejected_state.dat` das corridas R27.5 (`r275/runs/A_T3C11`, `A2_T3C11`, `X_T3C05_IM`,
`X_T3C05_H2M`): para cada célula, `Uold` (último passo aceito) e `Utrial` (último iterado de Newton recusado).
Saídas completas: `evidence/p1/states_*.tsv.gz`.

**Proveniência (verificada nesta rodada).** `A_T3C11` e `A2_T3C11` foram interrompidas ("Terminated") e usaram
binários intermediários da R27.5; os estados são estados reais visitados pelo solver e a análise do fechamento abaixo
vale para eles, mas **não** marcam uma parada do código final: com f6309fa (e com o binário R27.6) a mesma janela
completa 130 s (`FLOW_REGIME_TRANSITION_CRITERION.md` §2). T3C05 41,084 s e 44,703 s são paradas reais, reproduzidas
com o binário final.

## 1. Células (todas as células do oleoduto, 51 por estado)

| corrida | t (s) | estado | células não hiperbólicas | raízes múltiplas | célula 53 (junção): α, u_l, u_g (adim.), λ₁/λ₂/λ₃ |
|---|---|---|---|---|---|
| A_T3C11 | 102,404 | aceito | 0 | 0 | 0,704, 2,175, 2,686; −549,7 / 3,02 / 554,4 |
| A2_T3C11 | 102,404 | iterado recusado | 0 | 0 | 0,681, 2,073, **−6,872**; −271,5 / 2,72 / 268,7 |
| X_T3C05_IM | 41,084 | aceito | 0 | 0 | 0,873, 5,637, 1,247; −2132 / 8,08 / 2135 |
| X_T3C05_IM | 41,084 | iterado recusado | 0 | 0 | 0,850, 5,357, **−32,57**; −1229 / 7,66 / 1205 |
| X_T3C05_H2M (BDF2) | 44,703 | aceito / recusado | 0 / 0 | 0 / 0 | 0,867 / 0,844; u_g 1,34 / −28,6 |

Nenhum estado aceito, nenhum iterado de Newton e nenhum estado de célula reconstruído é não hiperbólico.
(MUSCL: as corridas críticas usam `spatial_reconstruction='NONE'`; não há estado reconstruído a classificar.)

## 2. Primeiro estado não hiperbólico

É um **estado intermediário da curva integral da onda 1 do oleoduto**, avaliado pela junção (candidato de junção):

| ponto de partida | primeira perda (p adim.) | Re_l no ponto | u_l (adim.) | IKH (m²/s²) | X_TD | classe |
|---|---|---|---|---|---|---|
| T3C11 célula 53 aceita | 2,5302 | **2000,0000000014** | −0,094 | −0,023 | 1,91 | fora do domínio estratificado |
| T3C11 célula 53 iterado | 2,4717 | **2199,999999999** | 0,099 | −0,034 | 2,03 | fora do domínio estratificado |
| T3C05 célula 53 aceita | 2,0473 | **2199,9999999996** | 0,638 | +0,031 | 0,68 | **faixa de mistura do fechamento** |
| T3C05 célula 53 iterado | 2,0354 | 1950 → 2607 no passo (estágio RK4 na faixa) | −0,51 → −0,68 | +0,027 | 0,89 | **faixa de mistura do fechamento** |
| T3C05/BDF2 célula 53 aceita | 2,0427 | **2199,9999999997** | 0,62 | — | — | faixa de mistura |

Categoria (P1.2): **intermediário da curva integral / candidato de junção**. Não é estado aceito, não é reconstrução
MUSCL, não é intermediário de Hugoniot e não é iterado de Newton recusado.

## 3. Mecanismo (PROVEN)

* Em todos os cinco casos a perda ocorre **exatamente** ao entrar na faixa 2000 < Re_l < 2200, onde o fator da
  velocidade interfacial passa linearmente em Re_l de 1,8 (laminar) a 1,0 (turbulento):
  u_i = f(Re_l) u_l, f = [1,8(2200 − Re_l) + (Re_l − 2000)]/200, logo
  ∂u_i/∂u_l = f + Re_l f′(Re_l) = f − 0,004 Re_l ≈ **−6,2 a −7,0**: a velocidade da interface **diminui** quando o
  líquido acelera.
* Varredura dedicada (`r276_band_scan.py`, 18 valores de α × raízes de u_g, ±u_l, nas pressões 2,45 e 2,00):
  Re_l = 1000, 1900, 1990, 2201, 2250, 2290, 2310, 3000 → **0** estados não hiperbólicos; Re_l = 2001 … 2199 →
  **16–17 de 18** não hiperbólicos. A faixa de atrito de parede 2000–2300 (C⁰) **não** causa perda.
* Com os ramos de Reynolds **congelados** no estado inicial (diagnóstico), a curva integral permanece hiperbólica até
  p = 3,03 (T3C11; a junção pedia ≈ 2,89) e em todo Δp = 0,3 (T3C05).
* A afirmação da R27.5 "perda de hiperbolicidade sob compressão forte = limite físico do regime estratificado" fica
  **parcialmente refutada**: a perda matemática é causada pela faixa de mistura da velocidade interfacial; o limite
  físico (KH) existe e, em T3C11, é atingido antes (ver `INTERFACIAL_STABILITY_AUDIT.md`).

## 4. T3C05/BDF2 44,703 s (9624)

9624 = 8000 + 1624: `prepare_dissipation` (dissipação de Roe defasada no estado aceito) com a face da junção sem
convergência (1624). A corrida `X_T3C05_H2M` usou `junction_t1_acoustic_curve='PIECEWISE'`. Teste em curso nesta
rodada: mesma janela com `INTEGRAL` (`K_T3C05_H2M_IN`) — ver `ERROR_9624_ROOT_CAUSE` em `P3_P6_STATUS.md`.

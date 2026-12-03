# R27.7 — P3: falhas críticas 9623, 9624, 9621 e a pressão anômala de T3C11

Binário final `prims_f_r277_c` (sha256 `1b2d23d8…`, fontes do commit `6b17a6c`). Variante:
`closure_selection='DYNAMIC_BURR'`, `burr_criterion='TAITEL_DUKLER'`, `closure_pipe_drift=2` (Bendiksen),
`junction_trace_regime='BURR_TD'`. Cada janela parte do mesmo reinício e do mesmo deck da baseline correspondente,
alterando só essas chaves. Os códigos 96xx são 8000 + o código interno da junção, em `prepare_dissipation` do
**estado aceito** no início de uma tentativa: 1623 é "T1 sem passo amortecido admissível", 1621 é "refluxo na
junção", 1627 é "H4 sem raiz isolada", e 1624 é a falha H4 equivalente com o histórico BDF2.

## Resumo

| Janela | Baseline (R27.6) | Variante R27.7 | Conservação (variante) | Leitura |
|---|---|---|---|---|
| T3C05 BE (`X_T3C05_IM`, 34,76 → 64,70 s) | 9623 em 41,0844 s | **completa 64,70 s**; 4 trocas, 14 novas tentativas, 0 passos inconsistentes, 329 passos com traço em deriva, 1 recurso na dissipação | \|Δm_l\| ≤ 2,4e-12 kg, \|Δm_g\| ≤ 1,3e-13 kg, resíduo de momento convergido ≤ 3,5e-7 Pa | **PARCIAL**, ver §1 |
| T3C05 BDF2 (`K_T3C05_H2M_IN`, 34,76 → 64,70 s) | 9624 em 44,7030 s | **completa 64,70 s**; traço em deriva desde 40,991 s (sonda do estado aceito, logo após a reabertura em 40,945 s), 396 passos | \|Δm_l\| ≤ 2,5e-12 kg | **RESOLVIDO na janela** (§2) |
| T3C11 BE (`D_T3C11_330`, 102,2 → 330 s) | 9621 em 258,570 s, p_rb 0,095 bar | **completa 330 s**; traço em deriva desde 102,41 s, 3657 passos; p_rb ∈ [2,243; 2,853] bar, nunca abaixo de P_sep = 2,010 bar | \|Δm_l\| ≤ 1,3e-10 kg, \|Δm_g\| ≤ 3,5e-12 kg | **RESOLVIDO com pressão admissível**; o regime muda (§3) |
| fixture sem traço (`F_D111_T3C05_IM`, B2 e B3) | — | 9623 em 41,0844 s, idêntico | — | as correções C/F não atuam sobre a falha |
| binário b (`J_T3C05_IM_B3`/`_B2`) | — | 9627 em 40,83 s / 9621 em 40,88 s | — | defeito da nova tentativa, corrigido no binário c |

## 1. T3C05 aos 41,084 s (BE) — PARCIAL

- O último estado aceito da baseline em 41,0844 s não admite solução T1 com o traço estratificado (1623). A R27.6 já
  havia mostrado que os candidatos estratificados do traço (α ≈ 0,165, u_g ≈ 68 m/s, IKH −48,8, X_TD 599) estão muito
  fora da estabilidade de Kelvin–Helmholtz.
- Com a variante, a trajetória é **idêntica** à da baseline até 40,89 s (`monitor.csv` bit a bit até 40,9 s). A
  partir daí as novas tentativas alteram a sequência de Δt, e o estado de 41,0844 s nunca é aceito. No passo 716
  (41,079 s), o traço alternou quatro vezes (`regime_max_updates`) e o passo foi aceito com o traço estratificado
  confirmado. O traço passa a deriva somente em **44,534 s** e permanece em deriva até o fim.
- **Conclusão:** a travessia de 41,084 s nesta janela não prova que o fechamento não estratificado recupere uma raiz
  admissível *naquele* estado. Ela resulta de outra sequência de passos, todos com o resíduo completo satisfeito,
  sem inconsistência e com conservação exata. O que está provado é que, quando o traço estratificado deixa de
  existir (44,534 s), o traço em deriva existe, é confirmado pelo estado convergido e mantém a execução até
  64,70 s. A raiz em deriva *no estado aceito de 41,0844 s* não foi isolada: `ERROR_9623 = PARTIAL`. Não se concluiu
  a existência de raiz não estratificada a partir da inexistência da estratificada.
- Ablação com Bhagwat (`closure_pipe_drift=3`, `JC_T3C05_IM_B3`, binário c): a execução também chega a 64,70 s, mas
  com **0 passos** de traço em deriva. As 151 novas tentativas com o traço de Bhagwat falharam, houve 7 recursos de
  dissipação, Δt desceu a 2,2e-4 s, e foram 6 859 passos e 22 min de parede, contra 7 min e 329 passos de traço em
  deriva confirmados com Bendiksen. O domínio implementado de Bhagwat exige j > 0, e o traço tem j < 0 na reabertura.
  A ablação confirma a seleção de Bendiksen e reforça que, nesta janela, a travessia de 41,084 s depende da
  sequência de passos, não do traço em deriva.

## 2. T3C05 BDF2 aos 44,703 s — causa e resolução

- 9624 é independente de 9623: com BDF2 a trajetória já se afasta antes de 41 s (histórico de dois níveis,
  dissipação extrapolada, 78 recursos de dissipação BDF2), e a base reabre em 40,945 s em vez de 41,140 s.
- Na variante, a **sonda do estado aceito** pede o traço em deriva já em 40,991 s, 46 ms após a reabertura, sem
  depender de rejeição. A janela termina em 64,70 s sem nenhuma inconsistência. A falha 1624 é a mesma família da
  1623 (traço estratificado sem solução após a reabertura). O BDF2 apenas a antecipa ou desloca, por usar outra
  trajetória e uma dissipação extrapolada. **Causa: SUPPORTED** (o mecanismo é demonstrado pela troca no estado
  aceito; o estado de 44,703 s da baseline não foi refeito com o traço em deriva).
- Ordem efetiva: 162 passos BDF2 e 342 BE (recuos por positividade 347, por evento 4, por falha 2). A precisão de
  segunda ordem não é demonstrada nesta janela.

## 3. T3C11: pressão de 0,095 bar e código 9621

**O que é o valor.** É a pressão **absoluta** da célula da base do riser (`p_riser_base_Pa` = 9 483,6 Pa) no último
estado **aceito** (258,570 s). Não é um traço da junção nem uma pressão manométrica (a EOS isotérmica
ρ_g = p/c_g² está em Pa absolutos, P_sep = 2,010 bar). O passo anterior (258,553 s) tinha p_rb = 2,264 bar e
α_rb = 0,0065. Em um único passo de 17 ms, α_rb sobe para 0,111 com a massa de gás da célula praticamente
inalterada (U₂: 0,0175 → 0,0125 kg/m³) e a base bloqueada ao gás (ṁ_g,base = 0). O líquido sai da célula, nenhum
gás entra, e o gás existente expande isotermicamente até ocupar o volume. É uma **rarefação de separação de
coluna** na base: a coluna de líquido em *fallback* (j_trace ≈ −1,12 m/s) é drenada pela junção mais depressa do
que é reposta, com a face de gás selada. No ciclo 1, o mesmo mecanismo levou p_rb a 1,314 bar (180,30 s, 131 kPa)
e se recuperou em cerca de 0,1 s, quando o gás voltou a entrar (ṁ_g,base > 0 em 180,40 s).

**Origem (lista A–L de P3.3).** Os itens são D (mudança de configuração da junção, com o selo mantido durante o
refluxo de líquido) e E (fechamento estratificado inadequado no traço). Com o traço estratificado, a solução T1
mantém a configuração selada (α* = 0) enquanto o líquido reflui. Com o traço em deriva, a mesma janela não sela:
desde 102,48 s o gás passa continuamente pela base (nenhum evento de bloqueio até 330 s). A curva acústica (A), a
seleção de choque ou rarefação (B), o critério da face selada em si (F), a discretização (H), o passo (I) e a
condição de contorno (L) não mudaram entre as duas execuções. **Causa: SUPPORTED**: a ablação de um único fator
(o fechamento do traço) elimina a rarefação e mantém p_rb ≥ 2,243 bar, mas não houve refinamento espacial e
temporal dirigido nesta rodada.

**Admissibilidade.** Na variante, p_rb mínima é 2,243 bar, e nenhuma amostra fica abaixo de P_sep (contra 2
amostras na baseline). A travessia de 258,570 s ocorre com pressão admissível e conservação exata. Não houve piso,
clipping ou alteração de j*. `ERROR_9621 = RESOLVED` nesta janela; `PRESSURE_ADMISSIBILITY = PASS` nesta janela.

**Critério da face selada (P3.5).** O critério u_g(U_M) ≥ 0 não foi alterado. O excesso de bloqueio do gás em T3C11
(SS1 simulado contra SS3 experimental) desaparece quando o traço deixa de ser estratificado: com o traço em
deriva, não há nenhum evento de bloqueio da base entre 102,48 e 330 s. Hipótese de mecanismo, não verificada face a
face: a velocidade de deslizamento de Bendiksen, definida também para j < 0, dá u_g > u_l no traço, o que afasta o
estado do selo. O bloqueio excessivo, portanto, não vem do critério da face selada. Vem da hipótese estratificada
aplicada a um traço que não é estratificado-estável. `SEALED_FACE_CRITERION = PARTIAL`: a redução
escalar original não foi rededuzida para o sistema completo nesta rodada.

**Regime.** Na janela de 102,2 a 330 s com a variante, o primeiro ciclo após a reabertura tem amplitude de
0,104 bar (2,705–2,809 bar), sem bloqueio, com 13 % de líquido do riser expelido. Em seguida a oscilação decai
(p-p 0,047 → 0,027 bar entre os dois últimos quartos). O classificador congelado retorna INDETERMINATE (um ciclo na
janela). Pelos indicadores, a tendência é OSC ou STABLE, não o SS3 experimental (ΔP 0,86 bar, T 76 s). A
execução completa desde t = 0 (`V5_T3C11_SS3`) é a evidência decisiva (ver FIVE_REGIME_QUALIFICATION).

## 4. Itens não executados nesta rodada (P3)

- Jacobiano global em precisão quádrupla para os ramos novos (P3.6): **NOT_RUN**. Os Jacobianos dos ramos
  existentes (estratificado e Bendiksen) foram qualificados em rodadas anteriores. O traço em deriva usa as mesmas
  rotinas de face, sem derivadas novas, mas a verificação não foi refeita.
- Refinamento espacial e temporal dirigido dos eventos: **NOT_RUN**.

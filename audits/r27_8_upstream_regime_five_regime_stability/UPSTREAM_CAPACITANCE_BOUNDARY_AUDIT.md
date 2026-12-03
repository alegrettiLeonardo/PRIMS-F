# R27.8 — Capacitância a montante e contornos (P3.5)

## 1. Medida consistente com as hipóteses do solver

Hipóteses efetivamente usadas: gás isotérmico ideal, ρ_g = p/C_g² (`gas_eos='ISOTHERMAL'`, C_g ≈ 289 m/s recuperado
dos estados), líquido levemente compressível (desprezado na capacitância), vazões mássicas impostas na entrada
(sem volume a montante, sem válvula), separador a P_s com `outlet_backflow='GAS_RESERVOIR'` no topo.

  m_g,oleoduto = Σ α_i ρ_g(p_i) A Δx   ⇒   C_congelada = ∂m_g/∂p |_α = V_g / C_g² = m_g,oleoduto / p̄.

Com α fixo, essa é uma cota inferior. O nível estratificado também se desloca com p, e o gás expulso para o riser
reduz o volume disponível. Valores no estacionário (t = 0) das corridas de controle (`r278_capacitance.py`,
[UPSTREAM_CAPACITANCE_BOE.csv](UPSTREAM_CAPACITANCE_BOE.csv)):

| caso | regime exp. | p entrada (bar a) | α médio | V_g oleoduto (L) | C (kg/Pa) | ṁ_g (kg/s) | τ_1m = C ρ_l g / ṁ_g (s) | Π de Bøe |
|---|---|---|---|---|---|---|---|---|
| T4C20 | STABLE | 3,62 | 0,376 | 46,8 | 5,63e-7 | 3,32e-4 | 16,6 | 0,024 |
| T3C17 | OSC | 2,89 | 0,376 | 46,8 | 5,59e-7 | 1,20e-3 | 4,6 | 0,138 |
| T3C02 | SS1 | 2,94 | 0,560 | 69,7 | 8,30e-7 | 2,87e-4 | 28,3 | 0,075 |
| T4C07 | SS2 | 3,49 | 0,709 | 88,2 | 1,06e-6 | 7,83e-4 | 13,2 | 0,32 |
| T3C11 | SS3 | 2,71 | 0,723 | 90,0 | 1,07e-6 | 1,25e-3 | 8,4 | 0,94 |

τ_1m é o tempo que a vazão de gás de entrada leva para elevar a pressão do oleoduto em uma coluna de 1 m de líquido.
Ordena os casos de forma coerente com a intensidade da golfada esperada: SS1 é o mais lento, depois STABLE, SS2, SS3
e OSC. STABLE vem antes de SS2 porque o T4C20 tem a maior vazão de líquido, e a estabilização vem do riser, não da
capacitância.

## 2. Critério de Bøe

Π_B = u_gs ρ_l g α_p L_p / (p u_ls) < 1 prevê golfada severa. **Os cinco casos dão Π < 1**, inclusive STABLE e OSC.
O critério de Bøe, que só compara a taxa de pressurização com a de acumulação de líquido, não separa os regimes
desses casos. É conhecido como conservador e ignora a expansão do gás no riser e a fricção, que estabilizam STABLE/OSC.
O critério não é usado como hipótese de correção.

## 3. Volume a montante e contorno de topo

- Nenhum volume equivalente, reservatório ou controlador foi acrescentado (proibido sem fundamento experimental).
- Conclusões anteriores de contorno, preservadas: um volume de alimentação entre a válvula estrangulada e o oleoduto
  alonga o período (R25). O período de T3C17 já está longo (+10 % linear, +14,7 % no ciclo limite). Acrescentar
  capacitância a montante iria, portanto, na direção errada para T3C17. **Hipótese C (capacitância inadequada como
  causa do SS2 em T3C17): não sustentada.**
- Topo gasoso (`GAS_RESERVOIR`): mantido como cenário prioritário. A geometria física do topo experimental continua
  sem confirmação. A análise modal (§4) mostra que o autovalor dominante de T3C17 é pouco sensível
  ao contorno de topo: 2 % da densidade de sensibilidade está nos 10 % superiores do riser. A conexão submersa
  (`LIQUID_RESERVOIR`) fica só como sensibilidade, não executada nesta rodada.

## 4. Localização modal (autovetores direito e esquerdo)

`r278_modal_sens.py` sobre J_FULL e J_LAG (`linmap/L8S2_*.sens.json`). As frações são somas por região de |x_i|²
(direito: forma do modo), de |y_i|² (esquerdo: receptividade, onde uma perturbação excita o modo) e da densidade de
sensibilidade do autovalor s_i = |y_i||x_i| / Σ|y_j||x_j|. Resíduo relativo dos pares ≤ 6e-18; κ = 1/|yᴴx| ≈ 3–6e3 nas
variáveis do solver, cuja escala não é uniforme. A medida de Henrici em variáveis brutas é dominada por essa escala e
não é informativa.

| caso, malha | λ dominante (1/s) | T (s) | direito: oleoduto / base 10 % / meio / topo 10 % | esquerdo: oleoduto | sensibilidade: oleoduto / base / meio / topo | junção (2 células) |
|---|---|---|---|---|---|---|
| T3C17 N51 | +1,170e-2 | 23,87 | 0,00 / 0,02 / 0,77 / 0,21 | 0,98 | 0,10 / 0,08 / 0,79 / 0,02 | 0,021 |
| T3C17 N101 | +1,346e-2 | 23,94 | 0,00 / 0,02 / 0,76 / 0,21 | 0,98 | 0,10 / 0,09 / 0,79 / 0,02 | 0,011 |
| T4C20 N51 | −4,09e-3 | 24,55 | 0,00 / 0,02 / 0,77 / 0,21 | 0,98 | 0,09 / 0,08 / 0,81 / 0,02 | 0,020 |
| T3C11 N51 | +7,42e-2 | 49,15 | 0,00 / 0,04 / 0,79 / 0,17 | 0,96 | 0,03 / 0,09 / 0,86 / 0,03 | 0,019 |

Leitura:

- O modo de ~24 s de T3C17 e o de T4C20 têm **a mesma estrutura**: oscilação distribuída na coluna do riser,
  receptiva a perturbações do oleoduto (inventário de gás). Muda só o sinal de σ.
- O autovalor é sensível sobretudo ao operador do **corpo do riser** (79–86 %), que é o fechamento drift-flux de
  Bendiksen, a fricção e a gravidade da mistura. A sensibilidade ao oleoduto é de 10 %, à junção de 1–2 % e ao topo de
  2 %. O contorno de topo e a capacitância do oleoduto têm papel secundário na posição do autovalor.
- A estrutura é idêntica em N51 e N101, e a mudança de σ com a malha (+15 %) não altera a localização.

## 5. Status

`UPSTREAM_CAPACITANCE_AUDIT = PARTIAL`: medida derivada e calculada, Bøe avaliado. Nenhuma sensibilidade de volume a
montante foi simulada: não há dado experimental do volume de alimentação dos casos BBN, e acrescentá-lo sem esse dado
seria calibração. Sensibilidade ao topo: modal apenas.

# R27.8 — Critério da face selada u_g(U_M) ≥ 0 (P2.4)

## 1. O que o código faz

`seal_riser_ok` (`scr/module_simulate_pipe_riser.f90`) decide se o lado do riser de uma face selada (fluxo de gás nulo,
traço do riser com α = 0 ligado ao estado U_M pela onda cinemática) é admissível:

- teste legado: λ₂(U_M) > 0;
- R27.3/27.4, só com `junction_gas_reversal` ativo e a família Bendiksen/SHI_PROFILE: se o teste legado falha,
  aceita-se u_g(U_M) ≥ 0.

Se o gás do traço do riser desce (u_g(U_M) < 0) e `MIRROR_H7R` está ativo, a face vai para H7R (ponte líquida aerada
por penetração reversa; `t1s_h7r`, 6 incógnitas, Rankine–Hugoniot completo das três equações na frente e continuidade
dos três fluxos na junção).

## 2. Redução escalar e suas hipóteses

Na onda cinemática do riser, a j (fluxo volumétrico da mistura) fixo, α_t + f(α)_s = 0 com f(α) = α u_g(α, j). A onda
que liga α = 0 (traço selado) a α_M:

- se f é côncava em [0, α_M], a ligação admissível (Oleinik) é um choque de velocidade
  s = (f(α_M) − f(0))/(α_M − 0) = u_g(U_M);
- a onda sai da junção para dentro do riser (s ≥ 0) exatamente quando u_g(U_M) ≥ 0. Em u_g(U_M) = 0, o fluxo de gás é
  nulo nas duas configurações (selada e reversa), e a passagem é contínua no fluxo.

Hipóteses, cada uma com o seu estado:

| hipótese | estado |
|---|---|
| j constante através da onda cinemática (limite incompressível da mistura) | aproximação; o gás é compressível, mas a onda cinemática é lenta frente às acústicas, e o erro não foi quantificado |
| f côncava em α a j fixo | **amostrada**, não demonstrada: côncava em 16,2 milhões de pontos para Bendiksen + SHI_PROFILE (R27.4); não côncava em 21,7 % dos pontos para SHI2005, que mantém o teste legado |
| riser em fechamento de deriva (não estratificado) | sim: `closure_riser = 2` em todas as corridas K |
| Rankine–Hugoniot do sistema completo de 3 equações na face selada | **não derivado nesta rodada** (o H7R resolve o RH completo, mas a equivalência entre o teste escalar e o RH completo no limite u_g → 0⁻ só foi verificada pelo código, não por derivação) |

## 3. Evidência da R27.8

| pergunta | evidência | conclusão |
|---|---|---|
| Formação do selo (OSC/T3C17) | em todos os intervalos de gás nulo há uma frente de acumulação H7 viva na célula do oleoduto junto à junção (`front.csv`; a face usa o ramo `t1s_liquid_left`, registrado como configuração 7); nasce com g0 ≈ 0 e s ≈ 0, com margem de Lax ≥ +1,39 m/s; o riser está cheio (24–27 kg) | o selo é a resposta admissível da junção ao enchimento do riser, não uma decisão espúria da face ([OSC_T3C17_ROOT_CAUSE](OSC_T3C17_ROOT_CAUSE.md) §3.1) |
| Formação, ruptura e recessão (SS1/T3C02) | J0/J3/K: o selo forma em todos os ciclos, rompe e retrocede; ciclo SS1 com L_s ≥ s_t | sem falha da face no ciclo |
| Reabertura (T3C11, K8) | em 572,15 s, g(z) < 0 em todo z (não há raiz H4) e a face escolhe H7; o Newton H7 falha porque o resíduo é descontínuo em p_L1 (curva INTEGRAL), não pelo critério | a falha não é do critério u_g ≥ 0 ([CRITICAL_FAILURES](CRITICAL_FAILURES_9621_9623_9624.md) §3) |
| Penetração contínua (SS3) | K8_T3C11 tem ~43 s de gás nulo por ciclo: o modelo bloqueia em T3C11 (SS3 experimental) | o bloqueio excessivo vem do estado simulado (riser enche até 27,1 kg); a rodada não isolou se o critério contribui para isso |

## 4. Status

`SEALED_FACE_CRITERION = PARTIAL`: o critério é coerente com a redução escalar sob concavidade amostrada, e nenhuma
falha da R27.8 foi atribuída a ele. Faltam a derivação do RH completo no limite u_g(U_M) → 0 e a quantificação do erro
da hipótese j constante. O selo não foi enfraquecido para obter OSC ou SS3 (proibido).

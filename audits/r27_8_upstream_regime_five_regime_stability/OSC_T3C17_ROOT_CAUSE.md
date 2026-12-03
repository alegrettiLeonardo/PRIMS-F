# R27.8 — T3C17 (OSC experimental, SS2 simulado): causa raiz

## 1. Fatos reproduzidos das corridas existentes (sem nova simulação)

Histórico de 600 s = `C5_T3C17_OSC` (controle, 0–300 s) + `V5X_T3C17_OSC_600` (300–600 s, restart exato de V5, que é
idêntico ao controle porque a variante não atua). Extração: `evidence/r278/tools/r278_osc_events.py`, resultados em
`r278/osc/*.json`. Ciclo = intervalo entre máximos sucessivos de p na base do riser.

| fase | t (s) | período (s) | amplitude p-p na base (bar) | gás nulo na base por ciclo (s) | M_l no riser (kg) |
|---|---|---|---|---|---|
| crescimento linear | 0–300 | 23,9–24,0 | 0,009 → 0,100 (envoltória ~e^{0,0084 t}) | 0 | 23,8–24,0 → 22,7–25,2 |
| primeiro bloqueio | 324,5–348,5 (gás nulo a partir de 340,87 s) | 24,0 | 0,20 | 4,5 | 21,5–26,6 |
| saturação | 397–600 | 25,0 | 0,2518 → 0,2526 | 9,75 (39 % do período) | 20,5–27,1 |

No intervalo de gás nulo (ex.: 512–521 s): o traço da junção dos dois lados é **líquido puro**
(α_traço = 0). A célula final do oleoduto ainda tem gás (α = 0,21–0,37, frente líquida dentro da célula), o riser
enche de líquido (α na base → 1e-17), e a vazão de líquido na base continua (1,7–1,9 kg/s). `junction_transmission.csv`
registra a configuração 7 (H7, a solução selada da junção) em todas as amostras do intervalo. O bloqueio é,
portanto, o selo da face da junção (H7), formado quando o riser enche de líquido: M_l no riser chega a 27,1 kg, o
mesmo máximo do riser cheio de T3C11. Observação: a coluna `blocking_active` do `monitor.csv` vale 0 também nos
ciclos SS1 de T3C02. Ela não indica o selo H7 nesta configuração e não pode ser usada como evidência de ausência de
selo. A vazão de gás na base nunca fica
negativa: o classificador não está lendo refluxo como bloqueio.

Período: linear 23,9 s (J_FULL N51), transiente 24,0 s, ciclo limite 25,0 s; experimento 21,8 s (+9,6 % / +14,7 %).

## 2. Hipóteses e testes discriminantes (definidos antes das novas corridas)

| ID | hipótese | teste discriminante (definido a priori) | resultado | status |
|---|---|---|---|---|
| A | instabilidade global incorreta | sinal de σ do J_FULL e do transiente P8; o experimento OSC exige estacionário instável | ver §3 | — |
| B | bloqueio indevido pela face selada | configuração da junção nos intervalos de gás nulo; estado do riser quando o selo se forma | configuração 7 (H7) em 100 % das amostras; o selo só aparece quando a oscilação cresce até o riser encher de líquido (M_l = 27,1 kg) | **mecanismo imediato SUPPORTED; "indevido" NOT_PROVEN**: o selo é consequência do enchimento do riser, não uma decisão espúria da face |
| C | capacitância pneumática inadequada | capacitância ∂m_g/∂p do oleoduto (sem volume extra), número de Bøe e sensibilidade modal do oleoduto; sem acrescentar volume | C = 5,6e-7 kg/Pa; sensibilidade do autovalor ao oleoduto 10 %; volume a montante alongaria o período, que já está longo | **NÃO SUSTENTADA** ([UPSTREAM_CAPACITANCE_BOUNDARY_AUDIT](UPSTREAM_CAPACITANCE_BOUNDARY_AUDIT.md)) |
| D | contorno inadequado | densidade de sensibilidade do autovalor (autovetores esquerdo/direito) nos 10 % superiores do riser | 2 % (N51 e N101); topo pouco influente | **NÃO SUSTENTADA** (modal); sensibilidade por simulação NOT_RUN |
| E | dissipação numérica | σ com N51 → N201; amplitude de saturação com N101 e Δt/2 (F8_*) | — | — |
| F | correlação constitutiva | sensibilidade do autovalor por região | 79 % no corpo do riser (fechamento de Bendiksen, atrito e gravidade da mistura), 10 % no oleoduto, 1–2 % na junção | **SUPPORTED** como localização: o crescimento é governado pelo riser drift-flux; nenhuma correlação foi alterada (seria calibração sem dado) |
| G | classificação inadequada | a física simulada tem bloqueio real (gás nulo, riser cheio)? | sim: 9,75 s de gás nulo por ciclo, com a junção em H7 e o riser cheio; SS2 descreve a trajetória simulada | **REFUTADA** (o classificador lê corretamente a simulação) |
| H | dependência da discretização | regime final em N101 e em Δt/2 com o mesmo horizonte de 600 s | — | — |

A BURR_TD não atuou na corrida original e não é hipótese aqui. Com a regra J3, `regime_flow_rates.csv` de
F8_T3C17_* mostra se alguma célula chega a ser instável pelas vazões.

## 3. Resultados das novas análises

### 3.1 Frente E: formação do traço líquido e bloqueio do gás (corrida V5X_T3C17_OSC_600, sem nova simulação)

Fontes: `monitor.csv`, `junction_transmission.csv` e `front.csv`. Extração em `evidence/r278/tools/r278_osc_front.py`.

**Correção do §1.** `blocking_active = 0` não diz nada sobre o selo. O registro "configuração 7" de
`junction_transmission.csv` também é impreciso: ele vale 7 tanto para o H7 da face quanto para o ramo
`t1s_liquid_left` (configuração interna 8), em que o lado do oleoduto é a parte líquida da célula que contém a frente
rastreada. Em todos os intervalos de gás nulo de T3C17, `front.csv` mostra uma frente de acumulação viva na célula do
oleoduto adjacente à junção (`front_cell_from_junction = 1`). O bloqueio é portanto essa frente, criada pela solução
H7 da junção. A conclusão de que "a face selada não atua" valia só para `blocking_active` e fica retirada.

**Primeira formação (340,809 s).** A cadeia causal, verificada passo a passo:

1. **Topo.** Entre 328 e 340 s, a fração de vazio da célula de saída sobe de 0,04 para 0,25, e a vazão de líquido na
   saída cai de 2,49 para 1,21 kg/s. Essa vazão fica abaixo da vazão de entrada na base (1,81 kg/s), e o riser acumula
   líquido: M_l passa de 21,5 para 24,0 kg.
2. **Base.** A pressão na base sobe 6,6 kPa (284,0 → 290,6 kPa). Sob H4, a raiz da face desce continuamente:
   α_R* = 0,227 → 0,0004. O fluxo de gás Gg* cai quase linearmente, cerca de 0,006 kg/m²s a cada 0,125 s, até
   0,0015 kg/m²s em 340,75 s. Nesse intervalo, g0 = 0,040 kg/m²s.
3. **Nascimento.** No passo seguinte, g0 cruza zero e a face passa ao H7. A frente nasce na célula 1 com velocidade
   s ≈ 0, e a margem de Lax é +1,63 m/s. A entrada é contínua no fluxo de gás, dentro do incremento de um passo
   (0 contra a tendência de 0,0015 − 0,006 < 0).

Nada na formação é ativado por limiar ou por fallback. O fluxo de gás chega a zero pela solução H4, e o H7 começa
onde H4 e H7 dão o mesmo fluxo (g0 = 0, s = 0).

**Manutenção.** A frente avança no oleoduto até x_max e volta à face. Em todos os ciclos, a margem de Lax mínima é
≥ +1,39 m/s (admissível) e o resíduo de split é ≤ 1e-14.

| ciclo | nascimento–morte (s) | duração (s) | x_max (m) | s na morte (m/s) | Gg* antes do nascimento | Gg* após a morte | α ρ_g s na morte (estimado) |
|---|---|---|---|---|---|---|---|
| 1 | 340,809–345,309 | 4,50 | 0,047 | 0,062 | 0,0015 | 0,098 | ≈ 0,08 |
| 2 | 363,121–371,621 | 8,50 | 0,322 | 0,221 | 0,0090 | 0,333 | ≈ 0,30 |
| 4–11 (saturação) | 412,1–596,8 | 9,69–9,75 | 0,520–0,525 | 0,287–0,291 | 0,0035–0,012 | 0,414–0,438 | ≈ 0,39 |

(ρ_g ≈ p/C_g² ≈ 3,6 kg/m³ a 3,0 bar, α_S = 0,376.)

**Liberação.** Quando a frente volta à face, morre, e a face retorna ao H4. O fluxo de gás salta de 0 para 0,10–0,44
kg/m²s. O salto corresponde ao fluxo de gás que a frente carrega atrás de si (Rankine–Hugoniot do gás,
G_g = α_S ρ_g s), com diferença de 10–25 %. A diferença vem do estado do riser, que entra no H4 e não entra na
estimativa. É a chegada do gás à junção, e não um salto da escolha constitutiva.

**Hipótese "bloqueio produzido pela solução constitutiva da junção".** A formulação foi refinada para que o teste seja
falsificável. O bloqueio é a solução H7 da junção: a frente de acumulação no oleoduto. A pergunta aberta é se essa
solução está correta.

| sub-hipótese | teste | resultado | status |
|---|---|---|---|
| E1: a entrada no H7 é uma troca espúria, por limiar, tolerância ou fallback | continuidade de Gg* e de g0 no nascimento; s no nascimento | Gg* → 0 sob H4; nascimento com s ≈ 0 e g0 ≈ 0 | **REFUTADA** |
| E2: a frente é inadmissível (onda não-Lax) | margem de Lax em todos os registros da frente | mínimo +1,39 m/s | **REFUTADA** |
| E3: a liberação cria um salto não físico | Gg* após a morte × α_S ρ_g s | mesma ordem, 10–25 % | **REFUTADA** como artefato; o salto é a chegada do gás |
| E4: o bloqueio é causado pela dinâmica do topo, via enchimento do riser | sequência topo → M_l → p_base → α_R* → g0 | a ordem temporal confirma (passos 1–3) | **SUPPORTED** (causalidade temporal, não intervenção) |
| E5: o selo existe porque a amplitude da oscilação cresce demais (crescimento ou saturação incorretos) | σ e amplitude de saturação com outra malha e outro Δt (q10/q11) | — | **OPEN** (frente D) |

Conclusão da frente E: a junção não cria o bloqueio por um artefato numérico detectável. O bloqueio é a resposta
admissível da junção a um riser que enche até 24–27 kg. Se OSC deveria ter gás contínuo, como no experimento, o
erro está na amplitude da oscilação (crescimento e saturação, frente D), não na escolha da face. A alternativa de a
física da face estar certa, mas o modelo 1-D não representar a penetração parcial de gás através de uma frente de
4,7–52 cm, não é testável sem mudar o modelo, o que está fora do escopo autorizado. Fica registrada como limitação.

### 3.2 Frentes A e D (q10/q11)

(completado após q10/q11)

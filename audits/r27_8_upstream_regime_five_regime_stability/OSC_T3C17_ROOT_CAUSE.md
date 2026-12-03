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
| A | instabilidade global incorreta | sinal de σ do J_FULL e do transiente P8; o experimento OSC exige estacionário instável | J_FULL σ = +0,0117 (N51) → σ_∞ = +0,0153; P8 σ = +0,00959 = σ_BE previsto (+0,6 %), linear em ε | **REFUTADA** (instabilidade linear correta e verificada; a divergência é de saturação) |
| B | bloqueio indevido pela face selada | configuração da junção nos intervalos de gás nulo; estado do riser quando o selo se forma | configuração 7 (H7) em 100 % das amostras; o selo só aparece quando a oscilação cresce até o riser encher de líquido (M_l = 27,1 kg) | **mecanismo imediato SUPPORTED; "indevido" NOT_PROVEN**: o selo é consequência do enchimento do riser, não uma decisão espúria da face |
| C | capacitância pneumática inadequada | capacitância ∂m_g/∂p do oleoduto (sem volume extra), número de Bøe e sensibilidade modal do oleoduto; sem acrescentar volume | C = 5,6e-7 kg/Pa; sensibilidade do autovalor ao oleoduto 10 %; volume a montante alongaria o período, que já está longo | **NÃO SUSTENTADA** ([UPSTREAM_CAPACITANCE_BOUNDARY_AUDIT](UPSTREAM_CAPACITANCE_BOUNDARY_AUDIT.md)) |
| D | contorno inadequado | densidade de sensibilidade do autovalor nos 10 % superiores do riser; localização |x|² com a malha; dλ/dε e ±5 % das linhas da célula de saída (§3.2.2) | sensibilidade 2 %; |x|² nos 10 % superiores 0,21 constante, na última célula 0,043 → 0,011 (∝ h); linhas de saída 0,2–0,4 % de σ, ±5 % → 2,5e-6 1/s | **REFUTADA** |
| E | dissipação numérica | σ com N51 → N201; amplitude de saturação com N101 e Δt/2 (F8_*) | σ 0,0117/0,0135/0,0144 1/s, 1ª ordem (p = 0,98), σ_∞ = 0,0153 ± 0,0012: o refinamento **aumenta** o crescimento. A dissipação não cria a instabilidade de T3C17; ela é o que torna T4C20 estável (σ_∞ ≈ 0, [GLOBAL_STABILITY_DERIVATION](GLOBAL_STABILITY_DERIVATION.md) §5). Amplitude de saturação: KE_T3C17_N101/_DT2 (q17) | **REFUTADA para T3C17** (linear); **SUPPORTED como fonte da margem de T4C20**; saturação pendente |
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

#### 3.2.1 Pré-registro da validação modal-transiente (escrito em 2026-12-03 15:45, antes de q10 iniciar)

Os transientes P8 integram com BE e Δt = 0,0625 s (o Δt aceito em 180 de 182 passos de C5_T3C17_OSC; o
`time_scheme` é BE). O BE amortece um modo oscilatório: a taxa discreta não é Re λ, e sim
σ_BE = ln|1/(1 − λΔt)|/Δt. Com o λ de J_FULL N51 (`r278/logs/bepred.py`):

| caso | λ J_FULL N51 (1/s) | σ_BE Δt = 0,0625 | Δt/2 | Δt/4 | BDF2 Δt = 0,0625 | T_BE (s) |
|---|---|---|---|---|---|---|
| T3C17 | +0,011704 + 0,26319i | **+0,00954** | +0,01062 | +0,01116 | +0,01170 | 23,86 |
| T4C20 | −0,004095 + 0,25596i | **−0,00614** | −0,00512 | −0,00461 | −0,00409 | 24,56 |

Critério fixado agora:
- o ajuste de P8 valida a linearização se σ_fit estiver a ±10 % de σ_BE (e não de Re λ), se T estiver a ±1 %, e se
  ε = 1e-3 e ε = 1e-4 derem o mesmo σ a ±5 % (regime linear);
- a envoltória e^{0,0084 t} de C5 (§1) mede 0–300 s com amplitude crescente até 0,1 bar e inclui a saturação
  inicial. A diferença para 0,0117 se explica, em primeiro lugar, pelo amortecimento do BE (0,0117 → 0,0095) e, o
  restante, pela não linearidade, a ser medida com P8.

Consequência imediata e independente de P8: a taxa de crescimento das corridas de produção (BE, Δt = 0,0625 s, N51)
é ~0,0095 1/s, e não 0,0117 1/s. As duas dissipações, a espacial (§E, GLOBAL_STABILITY_DERIVATION §5) e a temporal
(BE), reduzem σ. O σ do modelo contínuo (σ_∞ = 0,0153 1/s) é 1,6 vez o σ efetivo das corridas.

#### 3.2.1b Resultado da validação P8 (q10, `prims_f_r277_c`, controle C5, N51, BE Δt = 0,0625 s, 300 s)

Ajuste A e^{σt} cos(ωt + φ) + c da pressão na base do riser (`r278_modal_fit.py`, `r278/osc/P8_*_fit_*.json`).
Janelas: 60–300 s (principal), 30–300 s e 60–200 s (sensibilidade).

| caso | ε | σ_fit (1/s) | σ_BE pré-registrado | erro | T_fit (s) | T_BE | erro | resíduo rms / sinal | amplitude em 60 s (Pa) |
|---|---|---|---|---|---|---|---|---|---|
| T3C17 | 1e-3 | +0,00959 | +0,00954 | +0,6 % | 23,857 | 23,858 | −0,004 % | < 0,0005 | 1,68 |
| T3C17 | 1e-4 | +0,00959 | +0,00954 | +0,6 % | 23,857 | 23,858 | −0,004 % | < 0,0005 | 0,17 |
| T4C20 | 1e-3 | −0,00612 | −0,00614 | +0,3 % | 24,554 | 24,556 | −0,01 % | 0,001 | 0,62 |
| T4C20 | 1e-4 | −0,00612 | −0,00614 | +0,3 % | 24,554 | 24,556 | −0,01 % | 0,001 | 0,06 |

As três janelas dão o mesmo σ e o mesmo T, até a 5ª casa. A figura está em [plots/growth_decay_P8.png](plots/growth_decay_P8.png).

- **Critério pré-registrado: PASS nos dois casos.** σ fica a ±10 % de σ_BE (erro de 0,3–0,6 %), T a ±1 % (0,01 %) e
  os dois ε dão o mesmo σ (diferença < 1e-5 1/s, regime linear; amplitudes na razão 10).
- A linearização J_FULL do estado estacionário de Newton descreve quantitativamente o transiente do integrador real.
  O par instável de T3C17 e o par estável de T4C20 são os modos do solver, e não artefatos do operador linearizado.
- A discrepância 0,0084 (envoltória de C5) contra 0,0117 (Re λ) está explicada. (i) O BE reduz σ para 0,0095: isso foi
  previsto e confirmado a 0,6 %. (ii) Os 0,0011 restantes vêm da não linearidade de C5, cuja amplitude inicial é de
  900 Pa p-p, contra 1,7 Pa aqui, e que cresce até 0,1 bar antes de 300 s.
- **Hipótese A (instabilidade global incorreta): REFUTADA como erro do solver.** O estacionário de T3C17 é instável,
  e isso é propriedade do modelo semidiscreto, confirmada por dois métodos independentes. Se é instável também no
  experimento, o OSC observado é coerente com isso, porque o OSC exige um estacionário instável. O que diverge é a
  saturação (§1: selo H7 → SS2), não a estabilidade linear.

#### 3.2.2 Contorno superior (frente D)

Linearização J_FULL do controle C5 (`lin8t.sh` + `r278_top_boundary.py`, `r278/linmap/L8T_T3C17_N*.top.txt`).

| malha | fração de |x|² na última célula | nas 2 últimas | nos 10 % superiores do riser | dλ/dε das linhas da célula de saída (1/s) | Re(dλ/dε)/σ | ±5 % nas linhas de saída: ΔRe λ |
|---|---|---|---|---|---|---|
| N51 | 0,043 | 0,087 | 0,210 | +4,96e-5 + 2,09e-4i | +0,004 | −2,6e-6 / +2,4e-6 (1ª ordem ±2,5e-6) |
| N101 | 0,022 | 0,045 | 0,213 | −2,11e-5 + 9,59e-5i | −0,002 | +1,1e-6 / −1,0e-6 (1ª ordem ±1,1e-6) |
| N201 | 0,011 | 0,023 | 0,215 | −2,24e-5 + 4,59e-5i | −0,002 | +1,2e-6 / −1,1e-6 (1ª ordem ±1,1e-6) |

Leitura:
- A fração nos 10 % superiores do riser é constante com a malha (0,210/0,213/0,215). É um modo físico distribuído no riser, não
  um modo de contorno. A fração na última célula cai à metade a cada refinamento (0,043 → 0,022 → 0,011), como esperado de
  uma célula que ocupa metade do comprimento. Não há acumulação de energia no contorno.
- A sensibilidade do autovalor às linhas da célula de saída (Jacobiano da saída: fluxos de contorno e separador)
  é 0,2–0,4 % de σ nas três malhas. Com ±5 % nessas linhas, σ muda em 2,5e-6 1/s (0,02 %), linear em ε. A estimativa de 1ª ordem
  dλ/dε coincide com a perturbação finita. O sinal de Re dλ/dε muda entre N51 e N101/N201, e |dλ/dε| cai com a malha:
  é uma contribuição nula no limite, não uma tendência.
- Características que entram no domínio pelo topo: com o separador a pressão imposta, a saída tem uma
  característica entrante (onda acústica de retorno). Sua influência no modo está contida nas linhas da célula de
  saída medidas acima. Reflexões no separador: o coeficiente de reflexão de pressão imposta é −1, mas a fração de
  |x|² do modo na célula de saída é ≤ 4,3 % (cai com a malha) e a sensibilidade é ≤ 0,4 % de σ. A reflexão não
  governa o crescimento.
- T4C20 (STABLE), mesma análise (`L8T_T4C20_N51/N101`): |x|² nos 10 % superiores 0,213/0,218, na última célula
  0,041/0,022; Re dλ/dε das linhas de saída 2,1 %/0,5 % de |σ|; ±5 % → ΔRe λ = 4,3e-6/4,9e-7 1/s. Mesma
  conclusão. Ressalva: como σ_∞(T4C20) ≈ 0 (≤ 3e-5 1/s, GLOBAL_STABILITY_DERIVATION §5), variações de 5 % no
  modelo de saída têm a mesma ordem de σ_∞. O contorno não decide a estabilidade de T4C20 em malhas práticas,
  mas no limite de malha nenhum detalhe do modelo pode ser descartado como irrelevante para o sinal.
- **Hipótese D (contorno inadequado): REFUTADA** pelos dois testes (localização com a malha e sensibilidade das
  linhas de saída). O modo instável não foi eliminado nem alterado.

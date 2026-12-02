# R27.6 — Critério físico de transição, correção da transição de u_i, fechamento intermitente, estratégia C

(Consolida `FLOW_REGIME_TRANSITION_CRITERION.md`, `INTERMITTENT_CLOSURE_IMPLEMENTATION.md`, `STRATEGY_C_DECISION.md`
e `CONSERVATIVE_TRANSITIONS.md`.)

## 1. Critério físico (não espectral)

Validade do fechamento estratificado num estado (α, p, u_l, u_g), avaliada pelas margens de `stratified_kh_margins`:

* **estratificado** se IKH > 0 **e** X_TD < 1 (Barnea 1991a via B&T 1992 p. 828; Taitel & Dukler 1976 eq. (25));
  dentro dele, VKH < 0 indica ondas de rolo (h_L/D < 0,5) ou golfada incipiente (h_L/D > 0,5);
* **não estratificado / intermitente** se IKH ≤ 0 ou X_TD ≥ 1; u_l < 0 (B&T p. 826) e ∂F/∂R_L < 0 (eq. [17]) são
  indicadores adicionais registrados.

O critério **não** usa autovalores: a perda de hiperbolicidade foi provada ser um artefato da faixa de u_i (seção 2), e
o enunciado proíbe trocar de regime por espectro complexo. Implementado como diagnóstico em
`stratified_stability='BARNEA1991'` (registra cada candidato de curva de junção com espectro complexo, com as margens e
a classe: 1 = fora do domínio estratificado, 2 = faixa de transição de u_i, 3 = outro; a solução não muda).

## 2. Correção fundamentada: transição monótona da velocidade interfacial (`interfacial_velocity_transition`)

**Causa (PROVEN, `HYPERBOLICITY_DOMAIN_MAP.md`)**: na faixa 2000 < Re_l < 2200, u_i = f(Re_l) u_l com f linear de 1,8
a 1,0 dá ∂u_i/∂u_l = f − 0,004 Re_l ≈ −6,2…−7: a interface desacelera quando o líquido acelera. Isso não tem base
física (a interpolação é um artifício numérico entre dois valores publicados) e é a única fonte de espectro complexo
encontrada.

**Variante `'MONOTONE'`** (opt-in, experimental; padrão `'LINEAR'` bit a bit): u_i mantido no valor-limite laminar
1,8 u_2000 (u_2000 = velocidade do líquido com Re_l = 2000 no mesmo α e ρ_l) até que a lei turbulenta o alcance:

    f = 1,8                Re_l ≤ 2000
    f = 3600/Re_l          2000 < Re_l < 3600     (u_i = 1,8 u_2000, ∂u_i/∂u_l = 0)
    f = 1                  Re_l ≥ 3600

Contínua nas duas extremidades, u_i não decrescente em u_l, **sem parâmetro livre** (3600 = 1,8 × 2000 decorre dos dois
valores publicados; é a menor faixa compatível com monotonia). Não altera equações de conservação, inércia, atrito de
parede, f_i, nem a lei nas faixas laminar/turbulenta. Implementação: `scr/module_closure_law.f90`
(`ui_transition_id`, `ui_re_upper`, resíduo e derivadas analíticas), indicadores de comutação de Re_l em
`module_matrix_roe.f90`/`module_simulate_pipe_riser.f90` e atalho de raiz única em `module_steady_state.f90` usando
`ui_re_upper()` (= 2200 no padrão, mesmo valor de antes).

Qualificação:

| verificação | resultado |
|---|---|
| `tests/test_interfacial_transition.f90`: derivadas analíticas (5 parciais) × diferenças centrais em Re_l = 1500…4500, ambos os sinais; continuidade em 2000/2200/3600; ∂u_i/∂u_l = 0 na faixa; padrão = LINEAR | **406/406 PASS** |
| varredura de hiperbolicidade (ferramenta independente, mesma lei) Re_l = 1000…3000, 18 α, ±u_l, T3C11 e T3C05 | **0 não hiperbólicos** (LINEAR: 16–17/18 em 2001–2199) |
| curvas da onda 1 (aceito e iterado, compressão e expansão, T3C11 Δp 0,8 e T3C05 Δp 0,3) | **todas hiperbólicas** até o fim (LINEAR: perda em 2,03–2,53) |
| candidatos de junção com espectro complexo registrados (`BARNEA1991`), LINEAR → MONOTONE | T3C11 BE 45 271 → 1 420; T3C05 BE 112 232 (112 032 na faixa) → 2; T3C05 BDF2 39 102 (37 793 na faixa) → 150 |
| janela T3C11 desde o reinício R27.4 (≈ 102,3 s), BE | **LINEAR e MONOTONE completam 130 s (status 0)**; LINEAR 2227 passos/250 s de parede, MONOTONE 2258 passos/961 s; balanço de massa ≤ 1,4e-12 kg nas duas |
| janela T3C05 FA_T3C05, BE | LINEAR e MONOTONE param no mesmo passo (41,0844 s, 9623 = junção H4 sem passo amortecido admissível); ver §4 |
| janela T3C05 BDF2 | LINEAR (PIECEWISE ou INTEGRAL) e MONOTONE param em 44,703 s (9624) |
| padrões bit a bit | ver `REGRESSION_REPORT.md` |

**Correção de um resultado da R27.5 (PROVEN nesta rodada).** As corridas R27.5 de T3C11 que "travavam em
102,404 s" (`A_T3C11`, `A2_T3C11`) foram **interrompidas** ("Terminated", sem `run_status.txt`) e usaram binários
intermediários (sha256 f935cb49…, 6575f4de…), não o binário final f6309fa. A réplica exata com f6309fa e o deck
original (`R_T3C11_A2_i`) **completa 130 s** e é bit a bit idêntica à réplica com `BARNEA1991` (`K_T3C11_A2`). Em
T3C11, portanto, a junção recusa os candidatos de espectro complexo (código −7) e encontra outra configuração
admissível; a perda de hiperbolicidade não bloqueia essa janela com o código final.

**Conclusão sobre MONOTONE**: elimina o artefato espectral (provado por quatro vias acima), mas **não muda o
desfecho** de nenhuma janela crítica e custa 3,8× em T3C11. Permanece opt-in experimental, não promovida; a decisão
de adotá-la como lei constitutiva é do usuário.

Figura: `plots/T3C11_window_monotone.png`. Nas duas leis, depois de 102,4 s a base do riser fecha (α → 0 em
≈ 104 s) e a pressão na base sobe de 2,26 a 2,73 bar até 130 s: **formação da golfada (líquido acumulado na base, gás
bloqueado)**. A continuação com o padrão (`D_T3C11_330`) completa **dois ciclos SS1** (intervalo de 78,21 s) e para
em 258,570 s por refluxo na junção quando a base reabre; o experimento é SS3 (`P3_P6_STATUS.md`).

## 3. Fechamento intermitente na junção e estratégia C

* Em T3C11 todos os candidatos de junção com espectro complexo são de classe 1 (fora do domínio estratificado:
  IKH ≤ 0 ou X_TD ≥ 1) — com LINEAR, 19 549 dos 20 000 registrados têm 2000 ≤ Re_l < 3000; cada um é recusado
  (código −7) e a solução prossegue com outra configuração admissível. A junção não precisa de estados
  estratificados fisicamente inválidos para avançar nessa janela.
* **Fechamento intermitente explícito na junção: NOT_IMPLEMENTED.** A seleção dinâmica de fechamento existente
  (`DYNAMIC_BURR`) é incompatível com `junction_front='SUBCELL'` (validação do `main.f90`). Necessidade: **não**
  demonstrada em T3C11 depois da correção da seção 2; **demonstrada** em T3C05 (§4). Projeto registrado: aplicar o critério da seção 1 ao
  estado U_L* da onda 1; fora do domínio, trocar o fechamento **da célula de junção do oleoduto** para o de bolha
  alongada (Bendiksen) mantendo U conservativo — sem histerese arbitrária, com troca registrada.
* **Estratégia C: NOT_NEEDED.** O vetor de estado do PRIMS-F já é conservativo, U = ((1−α)ρ_l, αρ_g, U₁u_l + U₂u_g);
  uma troca de fechamento a U fixo preserva massa de cada fase e quantidade de movimento da mistura **exatamente**
  (só a recuperação de primitivas muda). Isso já é exercido pelos remapeamentos conservativos (`restart_closure_change=
  'REPLAY'`, defeito ≤ 3e-15 nesta rodada).
* **Transições conservativas**: PASS por construção (acima) e por medida (balanços globais ≤ 1,4e-12 kg).
* **Contracorrente (u_l < 0)**: o fechamento estratificado é hiperbólico com u_l < 0 fora da faixa de u_i (varredura
  com ambos os sinais); fisicamente, u_l < 0 sinaliza transição para golfada (B&T p. 826) e está incluído na classe 1.

## 4. T3C05 41,084 s (BE) e 44,703 s (BDF2)

Repetição com o binário final (`M2_T3C05_IM`): monitor, campos e propostas recusadas **idênticos** a `M_T3C05_IM`
(a correção do arquivo de eventos não altera a solução). Parada: `MAX_NEWTON` no problema interno da junção H4
(9623), t = 41,0844 s, mesmo passo da R27.5. Eventos de espectro complexo (2, ambos classe 1):

| t (s) | α | p (Pa) | u_l (m/s) | u_g (m/s) | Re_l | h_L/D | IKH (m²/s²) | VKH | X_TD | F_RL |
|---|---|---|---|---|---|---|---|---|---|---|
| 41,1057 | 0,165 | 259 546 | 11,0 | 67,9 | 7,9e5 | 0,78 | −48,8 | −1200 | 599 | +4617 |
| 41,1057 | 0,084 | 297 438 | 9,4 | 44,3 | 6,7e5 | 0,86 | −43,1 | −1086 | 620 | +6250 |

Interpretação (PROVEN para esta janela): com a faixa de u_i corrigida, o espectro complexo remanescente aparece só em
candidatos **muito fora** do domínio estratificado (IKH ≪ 0, X_TD ≫ 1, deslocamento violento de líquido), explorados
pelo Newton da junção H4 que então não encontra passo admissível. Não é artefato constitutivo: é a demonstração de que,
em T3C05, a junção precisa de um estado do oleoduto **intermitente**. Na janela BDF2 (9624, 44,703 s) o quadro é o
mesmo: com MONOTONE restam 150 candidatos complexos, todos de classe 1, e a parada não muda; a curva `INTEGRAL`
também não remove o 9624 (`K_T3C05_H2M_IN`). A necessidade do fechamento intermitente na
junção (§3) fica **demonstrada para T3C05** e não implementada nesta rodada (incompatibilidade
`DYNAMIC_BURR`/`SUBCELL`; mudança de modelo de junção de porte próprio) — principal bloqueio remanescente.

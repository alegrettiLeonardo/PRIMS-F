# R27.7 — P2: DYNAMIC_BURR + SUBCELL, causa raiz, derivação da junção e implementação

Modelo governante inalterado: drift-flux de Burr com inércia completa da mistura, U₁ = (1−α)ρ_l, U₂ = αρ_g,
U₃ = U₁u_l + U₂u_g. Nenhuma equação de conservação foi alterada. O fechamento é apenas a relação algébrica
U ↦ (α, p, u_l, u_g) de cada estado (estratificado: equilíbrio de momento das fases; deriva: C₀, V_gj).

## 1. O que já existia (R16)

`closure_selection='DYNAMIC_BURR'`: `dynamic_regime_probe` avalia o critério de Burr (forma `TAITEL_DUKLER`, auditada
em R16 contra as Eqs. 15 e 53–54 do texto de Burr; fatores exatos √(ρ_l/ρ_g) e √(S_l/S_i), ver
`docs/PRIMSF_R16_DYNAMIC_BURR_MOVING_LIQUID_FRONT_SS1.md` §2) no **estado aceito** no início do passo. O regime fica
congelado dentro do passo, e o estado convergido pode forçar uma nova solução do mesmo passo
(`regime_max_updates` = 4). Não há histerese nem memória: o regime é função do estado aceito, o que torna o
reinício exato. Fase ausente (st = 2) mantém o fechamento estratificado.

## 2. Causa raiz da incompatibilidade com SUBCELL (P2.1, A–G)

| Hipótese | Resultado |
|---|---|
| A. Restrição de qualificação | **Parcial — causa proximal.** `main.f90` exigia `closure_selection='FIXED'` com `junction_front='SUBCELL'`. A guarda protegia de fato um defeito (C), não era arbitrária. |
| B. Ausência de configuração de junção | Não. As configurações T1 (H4/H4R/H7/H7R, selo) recebem `id_left`/`id_right` por célula (`cell_closure`) e já aceitavam o fechamento de deriva. |
| C. Hipótese constitutiva fixa no oleoduto | **Sim — causa raiz (PROVEN).** A reconstrução da frente SUBCELL fixava `closure_id = 1` em `tracked_split` (tipo 1), `front_cell_eval`/`front_cell_jac` do resíduo, verificação FRONT_RANGE, `front_refresh`, `front_update` e balanço global. Uma célula de frente em deriva seria dividida com o fechamento estratificado: a parte bifásica U_S teria primitivas de um fechamento diferente do da célula. |
| D. Incompatibilidade do stencil | Não. A frente é de uma célula; o stencil das faces usa os estados divididos e não depende do fechamento. |
| E. Limitação da frente única | Não para esta integração. A frente única representa a cauda líquida que avança no oleoduto; regiões aeradas extensas não são exigidas pelos casos avaliados (ver §6, estratégia C). |
| F. Inconsistência matemática | Não na forma conservativa (ver §4). Havia inconsistência só no uso de C: o `dynamic_regime_probe` sondava a célula de frente como um todo misto, U = φU_L + (1−φ)U_S, e não a parte bifásica. |
| G. Ausência de fechamento para o estado intermediário | **Sim, na junção (PROVEN pelos replays).** O traço do lado do oleoduto, U_L*, é um estado intermediário do problema de Riemann da junção, que não pertence a nenhuma célula. Até a R27.6, seu fechamento era o da última célula do oleoduto (ou `closure_pipe`). Na reabertura da base após o selo, esse traço pode ser instável no sentido de Burr enquanto a célula ainda é estratificada estável (R27.6: T3C05 com IKH −48,8, X_TD 599 no traço). |

O fixture `F_D111_T3C05_IM` (correções de C e F, sem fechamento do traço, Bhagwat e Bendiksen) parou no **mesmo**
9623 em t = 41,0844 s, sem nenhuma mudança de regime de célula. Isso prova que C/F não são a causa da falha
crítica de T3C05; a causa está em G, no traço da junção.

## 3. Correções C/F (implementadas)

- `front_two_phase_closure()`: o fechamento da parte bifásica da célula de frente é o `dyn_closure` dessa célula
  (1 quando `FIXED`). Ele substitui o `1` fixo em todos os pontos listados em C. Com `FIXED`, o valor é 1 e o código
  é bit a bit o anterior (comprovado na regressão legada).
- `dynamic_regime_probe`: células além da frente (líquido rastreado) não são sondadas. Para a célula de frente, o
  critério é aplicado à parte bifásica U_S de `front_split` (mesmo `front_alpha_s` do resíduo), não ao estado misto.
  O argumento opcional `u1_lo` passa o limite inferior de U₁ por célula, como no resíduo.
- A guarda de `main.f90` passa a exigir só o que a compatibilidade exige: `junction_seal='LIQUID_BRIDGE'`, Jacobiano
  do selo `IMPLICIT` e `closure_pipe=1` (o fechamento de base do oleoduto). A guarda não foi removida: foi substituída
  pela condição que a implementação agora satisfaz.

## 4. Derivação conservativa nos quatro casos (P2.2)

Notação: F(U_L, U_R) é o fluxo numérico da face, avaliado com os fechamentos id_L e id_R dos dois lados. A
atualização de volumes finitos é
U_i^{n+1} − U_i^n + (Δt/Δx)[F_{i+1/2} − F_{i−1/2}] = Δt S_i. Ela conserva massa e quantidade de movimento sempre que
cada face tem **um único** fluxo, usado com sinais opostos pelas duas células vizinhas. Isso vale para qualquer escolha
de fechamento, porque o fechamento entra apenas no cálculo de F e de S, nunca na definição de U.

1. **Mudança constitutiva temporal dentro de uma célula.** U não muda quando o fechamento muda: a transição se dá
   a U fixo, e só as primitivas (α, u_l, u_g) são recalculadas. Não há remapeamento de estado e, portanto, nenhuma
   massa é criada. O regime é congelado dentro do passo, decidido no estado aceito e confirmado no convergido; um
   passo é aceito somente com o resíduo completo do conjunto de regimes em uso.
2. **Interface espacial entre fechamentos.** A face entre uma célula estratificada e uma em deriva usa o fechamento
   de cada lado para obter as primitivas dos estados de face. O fluxo é único, logo conservativo. A consistência
   F(U, U) = f_id(U) vale quando os dois lados têm o mesmo fechamento.
3. **Frente móvel (SUBCELL).** A célula de frente é dividida em U = φU_L + (1−φ)U_S, com U_L líquido e U_S bifásico
   (`front_split`/`front_split_rh` com Rankine–Hugoniot completo). O remapeamento de `front_update` conserva
   U_i, e agora U_S usa o fechamento da célula (§3). O fluxo da face da frente continua único.
4. **Junção geométrica estacionária.** A solução T1 da junção determina traços U_L* (oleoduto) e U_R* (riser). O
   fluxo da junção é avaliado nos traços e é único para as duas células adjacentes, logo conservativo. A única
   escolha constitutiva é o fechamento de U_L*. **Arquitetura selecionada (B):** com
   `junction_trace_regime='BURR_TD'`, o fechamento de U_L* é decidido pelo critério de Burr aplicado ao próprio
   traço. Toma-se o candidato estratificado de U_L* = ((1−α*)ρ_l(p*), α*ρ_g(p*), G_l* + G_g*) e, se o candidato for
   instável no sentido de Taitel–Dukler ou não existir, usa-se `closure_pipe_drift`. A decisão segue a regra das
   células: estado aceito no início do passo, confirmação no estado convergido (nova solução do passo, se divergir),
   sem histerese.

### Arquiteturas comparadas (P2.7)

| Arquitetura | Avaliação |
|---|---|
| A. DYNAMIC_BURR só nos traços | Insuficiente sozinha: a célula adjacente e a parte bifásica da frente permaneceriam estratificadas mesmo quando instáveis. |
| **B. Traços + célula adjacente + frente** (selecionada) | Combina a regra das células (R16), a frente com o fechamento da célula (§3) e o traço com seu próprio critério (§4.4). Extensão mínima. |
| C. DYNAMIC_BURR distribuído nas células do oleoduto | Já é o comportamento de R16 para as células. Não altera a junção, que é onde ocorre a falha (fixture F_D111). |
| D. Estratégia C (regiões aeradas explícitas) | Não implementada. Sua necessidade só pode ser demonstrada se B falhar fisicamente (ver relatório de falhas críticas e matriz de cinco regimes). |

## 5. Mecanismo de nova tentativa (implementado em duas etapas)

- **Binário b:** após uma rejeição do Newton, o mesmo passo (mesmo Δt) é tentado uma vez com o outro fechamento
  do traço. O resultado só é mantido se o traço convergido confirmar esse fechamento.
- **Defeito encontrado no fixture J (binário b).** Tanto a parada 9623 de T3C05 quanto as rejeições ocorrem
  primeiro em `prepare_dissipation` do **estado aceito** (dissipação defasada no início de cada tentativa), que
  terminava a execução antes de qualquer rejeição do Newton. No fixture `J_T3C05_IM_B3`, a nova tentativa com o
  fechamento de deriva falhou nesse ponto (H4 sem raiz isolada, 1627) e a execução parou mais cedo (9627 em 40,83 s).
- **Binário c (final):** quando `prepare_dissipation` falha no estado aceito, (i) com o fechamento do início do
  passo, o outro fechamento é tentado uma vez sobre o mesmo estado aceito, que não é modificado; (ii) com o
  fechamento alternativo de uma nova tentativa, o código volta ao fechamento do início do passo e segue o caminho
  ordinário de rejeição (Δt menor). Uma nova tentativa que falha no Newton também retorna ao fechamento do início
  do passo. Contadores em `run_status.txt`: `junction_trace_regime_switches`, `_retries`,
  `_inconsistent_steps`, `_drift_steps` e `_dissipation_fallbacks`. Registro por passo em
  `junction_trace_regime.csv`.

Nenhum desses caminhos altera o estado, a tolerância ou a equação. O passo aceito é sempre o que satisfaz o
resíduo completo com os fechamentos em uso, e o traço convergido confirma o fechamento do traço (ou o passo é
contado como inconsistente, como as células em R16).

## 6. Arquivos

| Arquivo | Alteração |
|---|---|
| `scr/module_simulate_pipe_riser.f90` | `front_two_phase_closure`; sonda da frente; `jt_cid`/contadores; `jt_probe`; nova tentativa na rejeição e em `prepare_dissipation`; registro e status |
| `scr/module_config.f90` | `junction_trace_regime` (padrão `'OFF'`) |
| `scr/main.f90` | chave no namelist, validação (`OFF`/`BURR_TD`; `BURR_TD` exige `DYNAMIC_BURR` e junção T1), guarda SUBCELL revista, linha de contrato |

Padrões inalterados: `closure_selection='FIXED'`, `junction_trace_regime='OFF'`.

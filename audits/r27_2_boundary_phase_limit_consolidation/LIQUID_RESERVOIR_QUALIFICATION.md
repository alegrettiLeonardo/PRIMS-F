# R27.2 — Reservatório líquido (conexão submersa) — cenário de sensibilidade

`LIQUID_RESERVOIR = QUALIFIED` como operador e como cenário de sensibilidade; **não** é reprodução comprovada da bancada
BBN (a altura da conexão e o nível do separador não são conhecidos).

## 1. Definição

`outlet_backflow='LIQUID_RESERVOIR'`; estado externo líquido puro (α_R = 0) à pressão `P_s + ρ_l g h`
(`outlet_liquid_head_m`, padrão 0: conexão no nível do líquido); reservatório ideal (inventário ilimitado, hipótese
explícita); estado termodinâmico do líquido pela EOS do caso. Fluxo de gás `f* = max f` em `[0, α_c]` ≥ 0: gás do
separador não entra; líquido pode entrar quando o problema de acoplamento o pede.

## 2. Resultados (`ABLATION_MATRIX.csv`)

| configuração | janelas concluídas | líquido que entrou pelo topo / alimentação do oleoduto (janelas concluídas) | substituições do candidato na face |
|---|---|---|---|
| V6 sem limite gasoso, contorno legado (C000V) | 10/10 | 122,9 / 98,1 kg | — |
| V6 sem limite gasoso + LIQUID_RESERVOIR (C010L) | 10/10 | 122,9 / 98,1 kg (idêntico) | 0 |
| V6 + SHI_PROFILE + LIQUID_RESERVOIR (C110SL) | 10/10 | 97,1 / 98,1 kg | 16 021 (mistura) + 260 (líquido puro) só em T4C06; dezenas de milhares nos fixtures da família A |

- Sem limite gasoso, o reservatório líquido **não muda nada** nessas janelas: o candidato nunca é substituído (o máximo
  de `f` está sempre em α_c); o contorno legado já se comportava como uma conexão submersa — esse era o reservatório
  implícito identificado na R27.1.
- Com limite gasoso, o contorno passa a impedir a entrada de gás e seleciona estados de mistura com mais líquido; o
  líquido que entra pelo topo cai 21 % (122,9 → 97,1 kg).
- Conservação: balanço de massa ≤ 10⁻¹¹ kg em todas as corridas.

## 3. Leitura

Com a conexão submersa, todas as janelas críticas da R27.1 são atravessadas com o fechamento de limite gasoso —
inclusive T4C06 (`λ₂ = 0` no topo) e os dois 8011 (T4C01, T4C05). Mas o resultado é o de uma bancada cujo separador
alimenta o riser com líquido ilimitado. Se isso é a bancada, só a geometria do separador dirá
(`FINITE_INVENTORY_SEPARATOR.md`).

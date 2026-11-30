# R27.2 — Reservatório gasoso (conexão exposta ao gás do separador)

`GAS_RESERVOIR = PARTIAL`: implementado e qualificado como operador de contorno (unidade, característica, conservação);
nas corridas, atravessa o ponto em que o contorno legado parava, mas toda janela para quando a célula do topo esvazia de
líquido — um problema do solver (desaparecimento de fase), não do contorno.

## 1. Operador (ver `TOP_BOUNDARY_CONTRACT.md`)

Chave `outlet_backflow='GAS_RESERVOIR'`; exige limite gasoso do fechamento. Unidade: `test_kinematic_reservoir`
(870 339 verificações, PASS): nenhum líquido entra em nenhum estado da malha; fluxo de gás igual ao mínimo exato de `f`;
candidato preservado quando é o mínimo; contínuo através de `λ₂ = 0`.

## 2. Janelas críticas da R27.1 (`ABLATION_MATRIX.csv`, configuração C110S = V6 + SHI_PROFILE + GAS_RESERVOIR)

| fixture | regime exp. | parada | após | estados de gás puro escolhidos na face |
|---|---|---|---|---|
| T4C06 | SS2 | 3090 (Jacobiano do contorno) | +0,6 s | 3 417 |
| T3C04 | SS1 | 3090 | +0,6 s | |
| T3C03 | SS1 | 3090 | +1,1 s | |
| T3C05 | SS1 | 6000 | +4,6 s | |
| T4C09 | SS1 | 3090 | +2,4 s | |
| T4C01 | SS3 | 3090 | +3,5 s | 3 125 |
| T4C05 | SS2 | 6000 | +0,6 s | 2 444 |
| T3C08 | SS3 | 3090 | +2,4 s | 2 903 |
| T3C11 | SS3 | 3090 | +3,4 s | |
| T3C12 | SS3 | 6000 | +0,5 s | |

Em todas: (i) o contorno escolhe gás puro na face (gás do separador entra, líquido não) — o comportamento físico da
conexão exposta; (ii) líquido entrando pelo topo = 0 kg (contra 0,5–2,4 × a alimentação na R27.1); (iii) a célula do topo
esvazia (`U₁` cai a 10⁻⁸ … 10⁻⁴⁰ kg/m³ adimensional) e o solver para.

## 3. Diagnóstico da parada (T4C06, corridas DBG1–DBG9)

| etapa | causa demonstrada | tratamento (opt-in, commit `3b9d23d`) | efeito |
|---|---|---|---|
| 3090 | Jacobiano por diferenças finitas do contorno recusa o passo `h ≤ 0,2 U₁` abaixo do piso de arredondamento | derivada unilateral "para mais líquido" quando `U₁ < 10⁻¹²` (análogo da regra da R18 para o gás) | passa |
| α ≥ 1 por arredondamento | `U₂/ρ_g` > 1 com `U₁` minúsculo | α pela restrição de volume `1 − U₁/ρ_l`; abaixo da resolução, forma de gás puro | passa |
| Newton estagnado (λ ~ 10⁻²⁰) | regra de fração-até-a-fronteira sobre `U₁ ≈ 10⁻²²` | `newton_liquid_update='EXPONENTIAL'` | passa |
| resíduo de massa líquida | fluxo de Roe retira líquido de célula vazia | `liquid_flux_positivity='LIMITED'` (limite de célula doadora) | passa |
| restante | face mistura | gás puro (2031/2053), resíduo de quantidade de movimento da célula vazia estagnado em 7·10⁻¹⁰, sistema linear singular (4900) | **não resolvido** |

Com as opções (C110S_LQ) as janelas avançam 0,1–0,2 s a mais e param pelos mesmos motivos.

## 4. Conclusões

- A conexão exposta ao gás é o caso em que a física (não entra líquido) e o solver entram em conflito: o topo esvazia de
  líquido, o que nenhuma configuração anterior permitia (o fechamento sem limite gasoso não representava α → 1, e o
  contorno legado devolvia líquido).
- **A convergência das variantes da R27.1 dependia do retorno de líquido não fundamentado**: com o mesmo fechamento (V6),
  contorno legado e reservatório líquido concluem 10/10 janelas; sem fonte de líquido, 0/10.
- O próximo passo é numérico e bem delimitado: tratamento de célula de gás puro (Jacobiano, matriz de Roe de caminho
  através de uma face mistura | gás puro, Jacobiano do limitador de líquido) — o equivalente para o líquido do que as
  rodadas R18–R24 fizeram para o gás evanescente.

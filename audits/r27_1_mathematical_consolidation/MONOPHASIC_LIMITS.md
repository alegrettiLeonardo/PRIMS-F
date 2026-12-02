# R27.1 — Limites monofásicos e reversão de escoamento do fechamento de deriva

Escopo: o que acontece com `u_g = C0 j + Ud` e com o sistema com inércia quando `α → 0`, `α → 1` e `j → 0⁻`.
Resultado curto: o limite de líquido é regular; o limite de gás **não existe** em nenhuma variante implementada
(`BBN`, `BBN_SIN2`, `B1984`, com qualquer transição); uma extensão do tipo Shi et al. (2005) satisfaz as condições
necessárias e é hiperbólica na malha testada em Python, mas **não foi implementada no Fortran** (variante 5 do pedido).

## 1. Variantes implementadas

| limite | comportamento | veredito |
|---|---|---|
| `α → 0` (só líquido) | `ε → ρ_l > 0`; `U₃ → ρ_l j`; `u_l → j`; `F₃ → ρ_l j² + p`. `u_g` continua definido (velocidade de uma bolha de massa nula). Nos mapas todos os estados com α = 0,01 fora dos intervalos de transição são estritamente hiperbólicos (velocidade acústica até 458 m/s). | regular |
| `α → 1` (só gás) | `(1−α) u_l = j(1 − αC0) − α Ud`. Com `C0 > 1` constante o numerador não se anula em α = 1: `u_l → −∞`, fluxo de quantidade de movimento do líquido `ρ_l (1−α) u_l² → ∞`. Antes disso `ε = ρ_l − α(ρ_l − ρ_g) g_j` troca de sinal em `α_c = 1/((1−r) g_j)` = 0,835 (`C0 = 1,2`, 2 bar). | **não existe**; domínio do modelo é `α < α_c` |
| `j → 0`, `ABS` | nos ramos baixos `C0`, `Ud` não dependem de `Fr`: `g` é suave em `j = 0`; `Ud > 0` (a bolha sobe com `j ≤ 0`). Estagnação do gás em `j* = −Ud/C0`. | regular nos ramos; **irregular** com transição contínua (intervalo espelhado, `CONSTITUTIVE_TRANSITION_AUDIT.md` § 4) |
| `j → 0`, `B1984/DOWN` | `C0` salta de `C0L(θ)` para 0,98 em `j = 0`: `g` contínuo (`C0 j = 0`), `g_j` com quebra. | contínuo, não diferenciável em `j = 0` (1 538 estados mal condicionados no mapa junto à quebra e a `α_c`) |

O limite de gás é o que impede representar o separador (`α → 1`) e o estado de reservatório da saída
(`TOP_BOUNDARY_QUALIFICATION.md`), e é a mesma superfície em que ocorrem os 8011. Fabre et al. (1990) e Evje & Flåtten
(2007) tratam `α > 1/C0` como fora do domínio do modelo de deriva (regime anular); nenhum dos dois oferece extensão.

## 2. Condições necessárias para um limite de gás

Derivadas do sistema (`HYPERBOLICITY_DERIVATION.md`), para `g = C0(α, j) j + Ud(α, j)`:

1. **Velocidade do líquido limitada:** `1 − α C0 → 0` e `Ud → 0` pelo menos como `O(1−α)` quando `α → 1`.
   Isto é: `C0(α→1) = 1`, `Ud(α→1) = 0` ("`α C0` nunca deve exceder 1", Shi et al. 2005).
2. **Transformação regular:** `ε/ρ_l = 1 − α(1−r) g_j > 0` para todo α; no limite `ε → ρ_g` (densidade de quantidade de
   movimento do gás puro).
3. **Onda de vazio bem definida:** com `g_α ≠ 0` a onda cinemática viaja com `∂(α g)/∂α|_j`; Shi et al. exigem
   `∂(αC0)/∂α > 0` e `∂(V_m C0)/∂V_m > 0`, satisfeitas se `B < (2 − A)/A` (`A = 1,2` → `B < 0,667`;
   `A = 1,05` → `B < 0,905`).
4. As três acima são necessárias, não suficientes: o par acústico ainda tem de ser real (verificação numérica abaixo).

## 3. Construção candidata (Shi et al. 2005) e evidência

`C0s = A / (1 + (A − 1) γ²)`, `γ = clip((α − B)/(1 − B), 0, 1)`, `A` = `C0` do ramo de Bendiksen;
`Uds = Ud · (1 − α C0s) / (α C0s √(ρ_g/ρ_l) + 1 − α C0s)`.
Para `α ≤ B` o fechamento é o de Bendiksen sem alteração; para `α → 1`, `C0s → 1` e `Uds → 0`.

Varredura em Python (`evidence/scripts/mono_lim.py`, p = 2 bar, α até 0,999, `|Fr| ≤ 6`, 15°/45°/75°/90°;
`evidence/mono/gas_limit_extension.csv`, `gas_limit_extension_down.csv`):

| base | `B` | estados por ângulo | não hiperbólicos | `min ε/ρ_l` | `max |λ₂ − u_g|` (m/s) |
|---|---|---|---|---|---|
| BBN / STEP (ramos, sem `Fr ≈ 3,5`) | 0,3 | 7 735 | 0 | +0,0029 | 4,7–7,3 |
| BBN / STEP | 0,5 | 7 735 | 0 | +0,0027 | 4,5–6,7 |
| BBN / STEP | 0,6 | 7 735 | 0 | +0,0025 | 4,4–6,2 |
| B1984 / SMOOTH (`ABS`) | 0,3–0,6 | 7 865 | 45–433 (0 em 90°) | < 0 | — |
| B1984 / SMOOTH / DOWN | 0,5 | 7 865 | 0 (coluna `j = 0` sem significado, ver abaixo) | +0,0027 | 5,7–9,2 |
| B1984 / VBHERM / DOWN | 0,5 | 7 865 | 0 (idem) | +0,0027 | 5,7–9,2 |

(`ρ_g/ρ_l` = 0,0024 a 2 bar: `min ε/ρ_l` é o valor do limite de gás, como previsto na condição 2.)

Leitura e limites da evidência:

- Com o limite de gás, **os ramos deixam de ter região não hiperbólica** na malha: a superfície `α_c` desaparece.
- O que sobra com `ABS` é o intervalo de transição espelhado em `j < 0` (o mesmo defeito do § 4 da auditoria da
  transição); com a regra descendente de Bendiksen não sobra nenhum estado não hiperbólico.
- `λ₂ ≠ u_g` por 4–9 m/s para α alto: a onda de vazio não viaja mais com o gás. Toda lógica que usa `λ₂ = u_g`
  (critério de duas ondas da junção, `j*`, contagem de características na saída) teria de ser refeita com
  `∂(α g)/∂α`.
- Para as duas variantes `DOWN` a menor meia-separação entre autovalores é 0,4–0,8 m/s (contra ~28 m/s nas demais).
  Localizados (`evidence/scripts/mono_loc.py`, `evidence/mono/gas_limit_extension_min_spread.csv`): são **todos** os
  estados da coluna `j = 0` (57–61 por ângulo; nenhum outro estado tem meia-separação abaixo de 10 m/s). A causa é uma
  **descontinuidade criada pela combinação**: o fator de redução da deriva de Shi depende de `C0`, e `C0` salta de
  `C0L(θ)` para 0,98 em `j = 0`; logo `u_g` deixa de ser contínuo em `j = 0` para `α > B` (na forma `B1984/DOWN` sem a
  extensão ele é contínuo). A derivada numérica através do salto não tem significado e a contagem "0 não hiperbólicos"
  vale para os ~7 800 estados com `j ≠ 0`. A extensão **não pode ser combinada com a regra descendente como está**;
  seria preciso uma redução da deriva independente de `C0` ou um `C0` contínuo em `j = 0`.
- As linhas `C0s=1 (gamma=1)` dos CSV são o caso `C0 ≡ 1` (sem perfil), não uma base de Bendiksen; servem só como
  controle e não entram na tabela acima.
- Só uma pressão, só Python, sem recuperação conservativa, sem Jacobiano do solver, sem corrida transiente.
- `A`, `B` e a forma de `Uds` vêm de dados de Shi et al. em tubo de 6 pol (parâmetros otimizados lá: `A = 1`,
  `a₁ = 0,06`, `a₂ = 0,21`); enxertá-los nos ramos de Bendiksen é um **modelo híbrido** sem dado constitutivo próprio
  para D = 5 cm. `B` não foi ajustado a nada nesta rodada; os três valores testados só mostram que a conclusão de
  admissibilidade não depende de `B` dentro da faixa permitida pela condição 3.

## 4. Por que a variante 5 não foi implementada no Fortran

O pedido condiciona a extensão a justificativa matemática **e** física. A matemática está acima; a física não:
não há dado de `v_B` para α alto no tubo do caso, e a escolha de `B` muda `C0` em 0,5 < α < 0,83, isto é dentro da
faixa em que os 41 casos operam — é uma mudança de modelo, não uma regularização de borda. Além disso a implementação
toca a recuperação (`g_α` no caminho rápido), o Jacobiano analítico (`∂F/∂α`), o `domain_monitor`, as curvas de onda da
junção e o estado de reservatório, cada um com teste próprio. Fica registrada como **primeiro passo recomendado** da
próxima rodada, como opção experimental (`bendiksen_gas_limit='SHI2005'`, padrão desligado), com decisão do responsável
pelo modelo sobre `B`.

## 5. Conclusão

- `α → 0`: consistente.
- `α → 1`: inconsistente em todas as variantes implementadas; é a causa comum dos 8011, do bloqueio do estado de
  reservatório de gás e do limite `α_c` do domínio.
- Reversão: regular nos ramos; com transição contínua exige a regra descendente `B1984`.
- Extensão candidata identificada, com condições necessárias e evidência numérica parcial; não implementada.

`MONOPHASIC_LIMITS = PARTIAL`.

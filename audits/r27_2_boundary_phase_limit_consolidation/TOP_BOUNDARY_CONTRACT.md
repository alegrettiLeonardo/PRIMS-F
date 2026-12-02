# R27.2 — Contrato físico e característico do contorno superior

## 1. O que se sabe da bancada (BBN 2010, seção 6, Fig. 9; Wordsworth et al. 1998)

| informação | situação |
|---|---|
| separador no topo do riser, gás pelo topo, líquido por válvula atuada na base, controle de nível por pressão diferencial | descrito no artigo |
| altura da conexão riser–separador, nível operacional, dimensões internas, inventário, volume do trecho superior, dinâmica da válvula | **não demonstrado**; relatório CALtec CR 6820 (vol. I–III) **não localizado** nesta máquina (busca em `Documents`, `Downloads`, `multiPhaseFlow`) |

Consequência: não se pode afirmar que a conexão esteja exposta ao gás nem submersa. Os dois casos foram implementados como
**hipóteses explícitas** e comparados (ablação), e nenhum é apresentado como reprodução da bancada.

## 2. Análise característica (saída subsônica, autovalores λ₁ < 0 < λ₃, λ₂ de qualquer sinal)

| configuração | incidentes | dados externos necessários | contorno legado (`REFUSE`) | `RESERVOIR` (R22) |
|---|---|---|---|---|
| saem as duas fases, λ₂ > 0 | 1 (λ₁) | pressão | pressão `P_s`; composição do interior | idem |
| sai gás, volta líquido, λ₂ > 0 | 1 | pressão | aceito: **líquido entra com a composição do interior, sem fonte** | idem |
| λ₂ < 0 (onda de vazio entra) | 2 | pressão + composição | recusa (3132) | composição `α_res` arbitrária |
| λ₂ = 0 | troca de contagem | — | 3132 ao cruzar | indeterminado |
| α → 1 (gás puro no topo) | — | estado de gás | não representável sem limite gasoso | idem |

O defeito da R27.1 (64/64 janelas com líquido entrando pelo topo; 5 corridas concluídas da R26) está na segunda linha: a
contagem de características está correta, mas o estado externo implícito é "mais do mesmo fluido do interior" — uma fonte
de líquido sem inventário.

## 3. Formulação adotada: acoplamento cinemático de Godunov com a fase externa

A face de saída recebe o candidato do interior (pressão imposta pela característica incidente λ₁, α e `U₃` do interior,
velocidades recuperadas pelo fechamento — exatamente o procedimento legado). Com `j` e `p` desse candidato mantidos
(aproximação incompressível da onda de vazio, coerente com a aproximação α-fixa da onda acústica que gera o candidato), o
fluxo volumétrico de gás `f(α) = α u_g(α, j)` obedece a uma lei de conservação escalar. A face é então o problema de Riemann
de fronteira dessa lei com o estado externo `α_R`, resolvido pelo fluxo de Godunov (condição de Bardos–LeRoux–Nédélec):

| conexão | estado externo | fluxo de gás na face | consequência (não imposição) |
|---|---|---|---|
| exposta ao gás (`GAS_RESERVOIR`) | gás puro, α_R = 1 | `f* = min f` em `[α_c, 1]` | com limite gasoso `f(1) = j` ⇒ fluxo de líquido `j − f* ≥ 0`: líquido não entra |
| submersa (`LIQUID_RESERVOIR`) | líquido puro, α_R = 0, pressão `P_s + ρ_l g h` | `f* = max f` em `[0, α_c]` | `f(0) = 0` ⇒ `f* ≥ 0`: gás não entra |

- A mudança do número de características incidentes está contida no extremo: um extremo interior é um ponto sônico
  (`λ₂ = f′ = 0`); o extremo na fronteira α_c é o candidato (λ₂ apontando para fora) — devolvido bit a bit.
- O estado de gás puro exige o limite gasoso do fechamento (`PHASE_LIMIT_DERIVATION.md` § 2): `GAS_RESERVOIR` é recusado
  na partida sem ele (combinação NOT_APPLICABLE, não erro de execução).
- Conservação: um único fluxo por face; o estado devolvido (`Ubc`) é o da face selecionada (fluxo consistente com ele).
- Nada é cortado (`j_l = max(j_l, 0)` não é usado): a não-entrada de líquido sai do problema de acoplamento.

## 4. Verificação (`tests/test_kinematic_reservoir.f90`, 870 339 verificações, PASS)

Para B1984/VBHERM/DOWN + SHI_PROFILE e SHI2005, três inclinações (2,3°, 45°, 76,3°), α_c de 0 a 0,999, `j` de −2 a 4 m/s:
fluxo de líquido ≥ 0 com reservatório gasoso e fluxo de gás ≥ 0 com reservatório líquido em todos os estados; `f*` igual ao
extremo exato (varredura de 4001 pontos, com o limite de Lipschitz da própria varredura nos bicos de SHI2005 em a1, a2);
candidato preservado bit a bit quando é extremal por margem; substituição sempre melhora `f`; `j` preservado; fluxo de
quantidade de movimento consistente com o estado; fluxo contínuo através de `λ₂ = 0` (varredura em `j` por `j*`).

## 5. Limitação física declarada

O acoplamento com `j` fixo não resolve a onda acústica entre o interior e o reservatório (ela continua aproximada como no
contorno legado). O reservatório gasoso é ideal (pressão constante, sem inventário de gás); o líquido que sai não volta —
correto se a conexão estiver acima do nível do separador, que é a hipótese a confirmar com a geometria da bancada.

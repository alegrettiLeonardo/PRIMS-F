# R27.2 — Separador com inventário finito

`FINITE_INVENTORY_SEPARATOR = NOT_RUN`.

## O que a ablação já decide

| contorno | fonte de líquido no topo | resultado nas janelas críticas |
|---|---|---|
| legado (`REFUSE`) | ilimitada, com a composição do interior | conclui (com 0,5–2,4 × a alimentação entrando pelo topo, R27.1) |
| `LIQUID_RESERVOIR` (conexão submersa, reservatório ideal) | ilimitada, líquido puro | conclui |
| `GAS_RESERVOIR` (conexão exposta ao gás) | nenhuma | para quando a célula do topo esvazia |

O inventário finito interpola entre os dois reservatórios: enquanto o nível do separador estiver acima da conexão o
contorno é o líquido (com retirada do inventário), quando cair abaixo é o gasoso. As duas pontas já estão implementadas
(`kinematic_reservoir`, chave `gas_side`), e o separador concentrado da R24/R25 (`separator_model='DYNAMIC'`,
`'CRANFIELD'`) já integra `dM_l/dt`, `dM_g/dt` e a pressão com os fluxos da face de saída.

## Por que não foi implementado

1. Com a conexão exposta ao gás — o arranjo normal de um separador de topo, e o que Fabre et al. (1990) descrevem
   ("projetado para que não ocorra sifonamento") — o inventário do separador **não** alimenta o riser: o modelo reduz-se
   ao `GAS_RESERVOIR`, e o bloqueio está no solver (esvaziamento da célula), não no separador.
2. Com a conexão submersa, o resultado depende da altura da conexão, do volume e do nível, que não estão documentados
   (`TOP_BOUNDARY_CONTRACT.md` § 1); um modelo com esses parâmetros inventados não decidiria nada.
3. A troca gás ↔ líquido quando o nível passa pela conexão é um evento do mesmo tipo do esvaziamento da célula: precisa
   primeiro do tratamento de desaparecimento de fase.

Pré-requisitos para fazê-lo: geometria do separador da bancada (CALtec CR 6820 ou equivalente) e o tratamento numérico
do líquido evanescente. A peça de código mínima (seleção do `gas_side` pelo nível, retirada do inventário pelo fluxo
`F₁` da face) cabe na estrutura do separador da R24.

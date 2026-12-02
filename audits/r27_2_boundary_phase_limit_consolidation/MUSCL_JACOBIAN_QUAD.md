# R27.2 — Jacobiano em precisão quádrupla e coluna U₃ da célula 64

`MUSCL_JACOBIAN_QUAD = PARTIAL` (não refeito nesta rodada).

## O que existe

| item | situação | evidência |
|---|---|---|
| Jacobiano montado MUSCL × diferenças em quádrupla, 306 colunas, fechamento padrão | PASS (R26; nenhuma linha do operador MUSCL mudou desde então) | `audits/r27_catenary_qualification/MUSCL_JACOBIAN_QUAD_AUDIT.md` |
| derivadas das relações novas (`SHI_PROFILE`, `SHI2005`) | **verificadas em precisão estendida por outro caminho**: espelho Python independente com diferenciação numérica em 40 dígitos (mpmath), 37 000 estados: ≤ 6,5·10⁻¹³ relativo | `SHI_CLOSURE_AUDIT.md` § 4 |
| derivadas do resíduo adimensional do fechamento (as cinco que entram no Jacobiano) | contra diferenças centrais, todas as configurações | `test_gas_limit_closure` |
| fluxo de contorno cinemático | Lipschitz por partes; derivada por diferenças finitas no solver (como todo contorno); continuidade testada | `test_kinematic_reservoir` |
| coluna `U₃` da célula 64 | **NOT_RUN** desde a R27 | — |

## Por que não foi feito

O binário quádruplo da R21/R26 (`wp = real128` + LAPACK quádruplo próprio) é construído de uma cópia das fontes; as fontes
mudaram em quatro módulos nesta rodada e o binário teria de ser refeito e requalificado. A coluna `U₃` da célula 64 exige
ler o estado (com as frentes) no binário quádruplo; o restart é binário real64 e não há conversor. O `checkpoint.dat`
(texto, 17 algarismos) contém o estado exato em dupla, mas não as frentes nem os históricos.

O tempo da rodada foi para o bloqueio que apareceu no caminho crítico (esvaziamento da célula do topo,
`GAS_RESERVOIR_QUALIFICATION.md` § 4). A pendência continua aberta e é a mesma da R27: conversor do restart para o
binário quádruplo, depois a auditoria por contribuição com as relações novas.

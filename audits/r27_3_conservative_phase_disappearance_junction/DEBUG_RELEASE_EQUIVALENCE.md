# R27.3 — Equivalência depuração × release (terceiro caso)

R27.2 explicou a diferença em 2 de 3 casos (arredondamento desde o 1º passo → teste de parada do Newton → um passo
aceito num build e rejeitado no outro → malhas temporais diferentes). Terceiro caso desta rodada: janela **T4C06 com
topo exposto ao gás e a configuração completa da R27.3** — a janela que exercita o esvaziamento do topo.

## 1. Achado: exceção de ponto flutuante só visível no build de depuração (corrigida)

Primeira tentativa (binário `check_all` do commit `79a4ca6`): `SIGFPE` em `liquid_exp_update` em t = 98,887 s
(`r273/runs/XD_T4C06_GFR.stdout` da primeira execução; `returncode −8`).

Causa: `work = u1t * exp(max(lam*dx/u1t, −30))` com massa líquida evanescente (`u1t` ~ 1e-300 ou subnormal): o
quociente estoura **antes** do `max`. No release o resultado é o correto (`−inf → −30`), mas a exceção IEEE de
*overflow* é levantada; o build de depuração (`-ffpe-trap=invalid,zero,overflow`) a transforma em parada.

Correção (reformulação algébrica equivalente, sem mudar valores): quando `|lam·dx| ≥ 1e30·u1t` usa-se diretamente
`exp(−30)`; caso contrário a expressão original. Onde o quociente é representável o valor é o mesmo bit a bit.
A mesma forma existe na atualização exponencial do **gás** da R18 (`module_simulate_pipe_riser.f90`, atualização de
`U₂`); não foi alterada (nenhuma ocorrência observada), fica registrada como risco latente.

## 2. Resultado com o binário corrigido (`prims_f_r273_n` e `prims_f_r273_n_check_all`)

`r273/logs/dbgrel2.log`:

| comparação | resultado |
|---|---|
| release `n` × release `c` (antes das correções), todos os CSV | **IDÊNTICOS** bit a bit (2414 passos aceitos, 139 rejeitados, 12 978 iterações) |
| depuração `n` | janela **concluída**, sem exceção: 2437 aceitos, 152 rejeitados |
| depuração × release | arquivos diferentes; ver abaixo |

Anatomia da diferença depuração × release:

| etapa | medida |
|---|---|
| primeiro resíduo convergido diferente | passo 14: 2,77614627456e-12 × 2,77614627403e-12 (2e-10 relativo — arredondamento) |
| malhas temporais idênticas até | passo 420 (t = 103,980 s) |
| primeiro passo diferente | t = 103,98 s, Δt = 0,054 s: release converge em 8 iterações com resíduo 7,6e-11 (logo abaixo da tolerância 1e-10); depuração em 6 iterações com 2,7e-12 → o controlador de passo escolhe Δt seguinte diferente (0,054 × 0,027 s) |
| diferença máxima depois disso | pressão na base 54 Pa (0,27 % da excursão; rms 5,9 Pa); líquido no riser 2,8e-3 kg (0,07 %); α na base 3,5e-7 |
| eventos | selos/rupturas 4/3 nos dois; balanço de massa líquida 6,1e-11 × 6,2e-11 kg |

Mesma explicação dos dois casos da R27.2, agora com o ponto exato da bifurcação identificado: um passo cujo resíduo
fica a menos de um fator 2 da tolerância. A diferença é da ordem do erro temporal do esquema (1ª ordem), não cresce de
forma sistemática e não altera eventos.

## 3. Status

`DEBUG_RELEASE_EQUIVALENCE = PASS` no sentido físico (mesmos eventos, diferenças ≤ 0,3 % da excursão, causa
identificada) e **não** bit a bit (não é esperado entre níveis de otimização). Defeito encontrado e corrigido:
*overflow* na atualização exponencial do líquido.

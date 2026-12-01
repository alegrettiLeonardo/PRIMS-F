# R27.3 — Formação, ruptura e recessão do selo com topo exposto ao gás

R27.2: recessão `PARTIAL` — as janelas só corriam com líquido disponível no topo (44–123 kg de líquido externo). Critério
desta rodada (definido antes): nas quatro janelas prioritárias (T3C04, T4C09, T4C06, T3C03), com
`outlet_backflow='GAS_RESERVOIR'`, a frente no oleoduto deve recuar até a junção sem parada do solver, com 0 kg de
líquido entrando pelo topo, sem deslocamento de `j*` e sem bloqueio do refluxo.

## Resultados (configuração completa, rótulo GFR; `evidence/seal/seal_summary.csv`, de `front.csv` e `run_status.txt`)

Velocidade da frente: positiva = penetração no oleoduto; negativa = recessão em direção à junção.

| janela | selos / rupturas | penetração máx. (m) | velocidade da frente (m/s) | passos em recessão / em penetração | soluções reversas | líquido pelo topo |
|---|---|---|---|---|---|---|
| **T3C04** | 1 / 0 | 2,20 | −0,288 … +0,138 | 3143 / 96 | 0 | 0 kg |
| **T4C09** | 2 / 1 | 1,02 | −0,215 … +0,313 | 5530 / 205 | 0 | 0 kg |
| **T4C06** | 4 / 3 | 0,61 | −0,502 … +1,118 | 560 / 204 | 0 | 0 kg |
| **T3C03** | 1 / 0 | 5,04 | −0,386 … −0,015 | 509 / 0 | 0 | 0 kg |
| T4C01 | 12 / 11 | 0,54 | −0,852 … +2,085 | 437 / 183 | 70 | 0 kg |
| T4C05 | 2 / 1 | 1,77 | −0,359 … +0,247 | 2156 / 82 | 0 | 0 kg |
| T3C08 | 5 / 4 | 1,71 | −1,059 … +1,618 | 3829 / 152 | 34 | 0 kg |
| T3C11 | 5 / 4 | 2,55 | −0,915 … +1,361 | 458 / 52 | 22 | 0 kg |
| T3C12 | 2 / 1 | 5,69 | −0,468 … +0,104 | 752 / 24 | 0 | 0 kg |
| T3C06 | 8 / 7 | 1,44 | −0,259 … +0,059 | 336 / 27 | 193 | 0 kg |
| T3C05 | 1 / 1 | 0,07 | — | — | 0 | parada 9621 (ver `JUNCTION_LAMBDA2_NONPOSITIVE.md` §5) |
| T3C02 desde t = 0 (900 s) | 12 / 11 | 2,72 | −0,233 … +0,078 | 2950 / 7242 | 0 | 0 kg |

As quatro janelas prioritárias concluem com a frente em recessão durante a maior parte da janela e nenhum líquido
externo. No T3C02 a penetração máxima do líquido no oleoduto é 2,72 m (modelo BBN 2010, Tabela 3: 2,92 m; −6,9 %).

## O que foi e o que não foi alterado

* Nenhuma mudança nas condições de formação/ruptura do selo; a única mudança na junção é o teste de admissibilidade do
  lado do riser das faces seladas (`u_g(U_M) ≥ 0` em vez de `λ₂(U_M) > 0`) e a configuração reversa, ambos sob a chave
  `junction_gas_reversal`. Onde o contador de soluções reversas é 0 e os *gap seals* são 0, a corrida é idêntica à do
  rótulo GFB.
* `j*` não é deslocado; o refluxo de líquido do riser para o oleoduto ocorre (velocidades de frente negativas) e é
  resolvido.

## Limitações

Janelas de 20–30 s a partir de estados da R26 (replay constitucional declarado): qualificam o operador, não o regime.
A consistência física por caso está em `SS1_SS2_SS3_COMPARISON.csv` (corridas próprias desde t = 0).

`SEAL_RECESSION = PASS` nas quatro janelas prioritárias (9/10 no conjunto); `ERROR_3621 = PARTIAL` por T3C05.

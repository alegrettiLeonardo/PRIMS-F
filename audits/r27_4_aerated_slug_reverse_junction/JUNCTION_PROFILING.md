# R27.4 — Custo da junção (P5) e desempenho N401

Medidas de `run_status.txt` (`cpu_seconds`, `junction_face_cpu_s` = CPU dentro das soluções de face de T1, contadores
de soluções e de iterações). Mesmo hardware, uma thread, mesmos decks e tolerâncias; nada estimado.

## 1. Janelas críticas: R27.3 (GFR) × R27.4 (GFH)

| janela | CPU R27.3 (s) | CPU R27.4 (s) | junção / CPU | soluções de face | µs por solução (R27.4) | soluções H7R |
|---|---|---|---|---|---|---|
| T4C06 | 127,2 | 132,6 | 79 % | 46 154 | 2 282 | 0 |
| T4C01 | 578,5 | 555,0 | 94 % | 49 226 | 10 594 | 3 |
| T4C05 | 161,8 | 156,9 | 59 % | 78 868 | 1 165 | 0 |
| **T3C05** | 38,9 (parada a 6 s) | **389,2** (30 s) | 90 % | 38 425 | **9 089** | 283 |
| T3C08 | 574,6 | 540,2 | 74 % | 111 110 | 3 587 | 1 |
| T3C04 | 256,9 | 244,7 | 58 % | 75 385 | 1 891 | 0 |
| T4C09 | 503,5 | 471,7 | 59 % | 147 405 | 1 876 | 0 |
| T3C03 | 41,1 | 41,6 | 57 % | 25 294 | 931 | 0 |
| T3C11 | 159,8 | 156,6 | 88 % | 31 146 | 4 411 | 0 |
| T3C12 | 65,9 | 63,6 | 57 % | 44 291 | 816 | 0 |
| T3C06 | 292,0 | 272,3 | 94 % | 32 430 | 7 916 | 4 |

* Onde H7R não altera a trajetória aceita (todas exceto T3C05), os contadores de iterações, passos e soluções de face
  são idênticos e a diferença de CPU (−7 % … +4 %) é ruído de medição da máquina compartilhada.
* A junção consome **57–96 %** da CPU; o custo por solução de face varia 10× (0,8–11 ms) conforme a configuração.
* Em T3C05 (H7R ativa) a solução média custa 9,1 ms; a H7R inclui o Jacobiano da face por diferenças (até 12 soluções
  completas de seis incógnitas). O custo da H7R isolada **não** é medido separadamente (sem cronômetro próprio): o
  número acima é a média de todas as soluções de face da janela.

## 2. Otimizações (P5.2)

Nenhuma implementada nesta rodada. `MEASURED_SPEEDUP = NOT_MEASURED`. Candidatos fundamentados pelos números acima:

| candidato | justificativa | risco |
|---|---|---|
| Jacobiano implícito (função implícita) das faces H4R/H7R, como H4/H7 | 12 soluções completas por avaliação → ~2 | médio (derivação dos mapas) |
| reaproveitar `(p_L1, p_M, s, U_A)` da última solução aceita como partida | Newton de seis incógnitas começa da solução H7 | baixo, com invalidação por mudança de configuração/topologia |
| cronômetros por configuração (H4, H7, H4R, H7R) | atribuir o custo | nenhum |

## 3. N401

`N401_PERFORMANCE = NOT_RUN`: o espaço livre em C: (5,68 GiB, piso 5 GiB) e o *pagefile* expandido não permitiram as
corridas N101–N401 nem o profiling. Herdado (R27): junção 85 % (N101) e 64 % (N401).

`JUNCTION_PERFORMANCE = PARTIAL` (custo caracterizado nas janelas; sem otimização; sem profiling por rotina).

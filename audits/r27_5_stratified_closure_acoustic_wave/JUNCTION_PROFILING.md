# R27.5 — Custo da junção por configuração, custo da curva integral, N401

(Consolida `JUNCTION_PROFILING` e `N401_PERFORMANCE`.)

## 1. Cronômetros por configuração (novos; só diagnóstico)

`run_status.txt`: `junction_face_solves_refused_H4_H7_liqleft_H4R_H7R` e `junction_face_cpu_s_…` — tempo de CPU de
cada solução de face (inclusivo: solução + Jacobiano implícito/diferenças quando pedido), atribuído à configuração
resultante (0 = recusada).

Janela T3C05 (30 s, R27.4 = H4R + H7R com `PIECEWISE`, binário final `h`; 433,2 s de CPU no total, junção 388,3 s = 90 %):

| configuração | soluções | CPU (s) | ms por solução | parcela da junção |
|---|---|---|---|---|
| H4 (gás oleoduto → riser) | 6 821 | 258,8 | **37,9** | 67 % |
| H7 (ponte) + limite comum | 543 | 13,9 | 25,6 | 4 % |
| selo com célula líquida à esquerda | 25 302 | 65,0 | 2,6 | 17 % |
| H4R | 89 | 10,3 | **116** | 3 % |
| H7R | 283 | 7,9 | **27,8** | 2 % |
| recusadas (status ≠ 0) | 42 | 32,4 | 772 | 8 % |

Leitura: o custo é dominado por H4 (busca em z com problemas internos 2×2, cada um com diferenças) e pelas recusas
(caras: esgotam as buscas). H4R e H7R são caras por solução (Jacobiano por diferenças da solução completa: até 12
soluções), mas raras.

`H4_PERFORMANCE = MEASURED`; `H4R_PERFORMANCE = MEASURED`; `H7R_PERFORMANCE = MEASURED` (uma janela).

## 2. Custo da curva integral

T3C02 desde t = 0, 60 s, mesma configuração, mesmo binário (`e`), uma thread:

| curva | CPU (s) | junção (s) | passos | iterações |
|---|---|---|---|---|
| `PIECEWISE` | 110,8 | 100,4 | 979 | 3 120 |
| `INTEGRAL` (M = 2) | 251,2 | 240,9 | 982 | 3 119 |

Fator 2,27 (486 181 curvas integrais e 84 262 cruzamentos de comutador localizados em 60 s). Primeira versão
(bissecção de 60 iterações, M = 8): ~17× mais lenta; a localização por Illinois e o rastreio do meio-passo sem
avaliação extra de campo reduziram para 2,27×.

## 3. Otimizações

Nenhuma otimização de desempenho foi implementada; `MEASURED_SPEEDUP = NOT_MEASURED` (as reduções acima são do custo
da própria opção nova, não da junção legada). Alvos fundamentados pelos números: Jacobiano implícito de H4R/H7R;
reaproveitamento da solução H4 anterior como partida da busca em z.

## 4. N401

`N401_PERFORMANCE = NOT_RUN`: espaço em C: (6,3–6,6 GiB, piso 5 GiB) e tempo dedicado à causa de T3C11. Script de
referência: `audits/r27_catenary_qualification/N401_PERFORMANCE.md` (R27).

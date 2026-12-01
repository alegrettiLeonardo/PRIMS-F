# R27.3 — Desempenho

Profiling de N401: **NOT_RUN** (as duas corridas curtas de N401/N51 foram canceladas na parada preventiva de disco).
Gargalo comprovado herdado (`audits/r27_catenary_qualification/N401_PERFORMANCE.md`): a face da junção domina o custo
(85 % em N101, 64 % em N401).

## Custo medido nesta rodada (`run_status.txt`, CPU de uma thread; sem `-ffast-math`, tolerâncias inalteradas)

| corrida | simulado | CPU | CPU/s simulado | iterações de Newton | soluções de face da junção | CPU da junção |
|---|---|---|---|---|---|---|
| golden R27.2 `Z_T3C02_SG` | 900 s | 1406 s | 1,56 | 51 691 | 162 314 | 1189 s (85 %) |
| R27.3 `Z_T3C02_GFR` | 900 s | 1490 s | 1,66 | 51 690 | 162 200 | 1255 s (84 %) |
| R27.3 `Z_T3C02_GFR_dt2` | 700 s | 1788 s | 2,55 | 59 685 | 193 272 | 1517 s (85 %) |
| R27.3 `Z_T3C03_GFR` | 600 s | 1340 s | 2,23 | 72 846 | 268 417 | 937 s (70 %) |
| R27.2 `Z_T4C06_SL` (topo líquido) | 600 s | 1282 s | 2,14 | 70 481 | 285 651 | 921 s (72 %) |
| **R27.3 `Z_T4C06_GFR` (topo gasoso)** | 600 s | **13 203 s** | **22,0** | 1 289 147 | 3 239 979 | 8425 s (64 %) |

Leitura:

* No caso de referência a forma fatorada custa +6 % (mesmo número de iterações; a recuperação escalar em `j` é um pouco
  mais cara que a direta).
* T4C06 com topo gasoso custa 10× o caso com topo líquido: 107 518 passos aceitos (Δt médio 5,6 ms) contra 13 890. O
  passo é limitado pelos eventos de esvaziamento/enchimento repetidos no topo do riser e pelas 14 formações de selo
  (cada uma com reinício do controlador de passo). É custo de resolução de eventos, não de iterações por passo
  (12 iterações/passo contra 5).
* A face reversa da junção usa Jacobiano por diferenças da solução completa (12 soluções por face ativa): candidato
  óbvio de otimização (teorema da função implícita, como em H4/H7).

Candidatos (não implementados): Jacobiano implícito da face reversa; reaproveitar o estado da junção entre iterações
de Newton; controlador de passo que não reinicie em eventos de esvaziamento de célula (cuidado: é redução de ordem
consistente, não pode virar perda de precisão).

`N401_PERFORMANCE = NOT_RUN`.

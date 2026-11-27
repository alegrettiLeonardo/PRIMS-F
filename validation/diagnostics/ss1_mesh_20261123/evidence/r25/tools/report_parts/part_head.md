# PRIMS-F — Rodada 25: reconstrução da instalação de Cranfield, controle S104/S101 acoplado e validação física do SS1

Data: 27/11/2026. Worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123`, branch
`implementation/ss1-mesh-muscl-countercurrent-20261123`. Sem push, merge ou alteração da `main` (`f3717dd`) e do PR #5.
Commits locais: `52c2936` (modelo `separator_model='CRANFIELD'`, opt-in, com teste unitário e
`baselines/R24_SS1_BASELINE.json`) e o commit deste relatório. Binário final `prims_f_r25_final` (SHA256 `5dc7636c…`,
recompilado do HEAD `52c2936` com árvore limpa: **idêntico** ao binário de campanha `prims_f_r25b`). Resultados brutos em
`RES/r25` (`RES = ~/Documentos/PRIMS-F-ss1-mesh-results-20261123`); evidências versionadas em
`validation/diagnostics/ss1_mesh_20261123/evidence/r25/` (`SHA256SUMS`). Referência principal: Montgomery, J. A. (2002),
tese de doutorado, Cranfield University (PDF local, SHA256 `d5a5db2f…`; página impressa = índice do PDF − 18), lida
diretamente; nenhum trecho extenso transcrito. `AGENTS.md` não existe na worktree (verificado); valem as restrições do
pedido e as das rodadas anteriores.

## 0. Resumo

1. **Instalação reconstruída a partir da tese (P1).** Tabela de 43 parâmetros com fonte, página, incerteza e status: S104 (cilindro de
   0,5 × 0,5 m com tampos semielípticos de 76,2 mm, V_s = 0,11812 m³, span de nível 0,50 m derivado do d/p 0–4,905 kPa,
   controlador PID 452+ na Camflex V126), S101 (trifásico, pressão por Masoneilan 2700 + Camflex no vent de ar, volume
   não publicado), linha de gás S104 → FG3 → recombinação → S101, alimentação (C101 → T103 2,54 m³ → V113 estrangulada
   pela Eq. 3.32 → medição). A instalação é a mesma do BBN/Wordsworth (oleoduto de 57,4 m a −2°, D 52,5 mm, separador de
   topo com d/p de nível e válvula atuada), mas a alimentação **não** é transferível: Montgomery impõe o estrangulamento;
   no BBN as vazões de entrada oscilaram. Volumes do S101, ganhos, tempos integrais, curvas das válvulas e excesso de gás
   V_EG: **UNKNOWN**.
2. **Modelo acoplado S104 + S101 com controle de nível e de pressão implementado (P2.1–P2.3, opt-in).** Estados por vaso,
   relação nível–volume exata, linha de gás isentrópica reversível, PID com anti-windup por back-calculation, curso
   físico e atuador; resolvido **dentro** da condensação estática do fluxo de saída (nenhum desacoplamento), com o
   esquema do passo (Euler/BDF2). Teste unitário de 136 417 verificações (ordem 1,00 / 2,00–2,03, conservação 3·10⁻¹⁶),
   balanço acoplado ≤ 2,6·10⁻¹² kg, Jacobiano auditado (1,2·10⁻⁶), restart **bit a bit** em Euler e BDF2, inclusive
   através de um ciclo completo com blowdown e remapeamento de saída.
3. **DOE incremental (P2.5, parâmetros sintéticos, nada ajustado).** Cada equipamento de topo encurta o ciclo em
   relação à pressão constante (77,2 s): colchão do S104 −1,7 s, S101 de 2 m³ −4,6 s, PI de nível +2,2 s, PI de
   pressão ≈ 0; com eles 65,5 ≤ T ≤ 75,6 s, ΔP_b 0,17–0,20 bar, P_s p-p 0,002–0,015 bar (medido: 0,112). Só uma
   combinação (volume do S101, ganho de nível, perda da linha de gás) é identificável pelas observáveis do ciclo; o
   controle de pressão não é. A alimentação estrangulada (Eq. 3.32) é bit a bit igual à vazão constante.
4. **Achado principal: o volume da alimentação.** Um volume entre a V113 crítica e o oleoduto (sintético: 0,01 m³,
   10 kPa) alonga o ciclo para 82,07 s (+12,3 %), e a vazão de gás de entrada passa a oscilar com a fase medida no BBN
   (máximo +42 % 1,7 s antes do mínimo de P_b, contra +26…+41 % a 2,5–5,7 s; mínimo 14,1 s depois, contra 12,6–15,8 s).
   A hipótese de capacidade aditiva foi **refutada** pelas previsões registradas antes das corridas: 0,02 m³ dá
   82,96 s (previsto ≈ 90) e 20 kPa dá 77,82 s (previsto ≈ 82). O acréscimo de período acompanha a massa trocada pelo
   volume através da restrição em cada ciclo; nenhum ponto reproduz período e amplitude da vazão ao mesmo tempo (E7e
   tem a amplitude medida, +27 %/−16 %, com 77,8 s).
5. **SS1 autônomo × experimento (P2.6): FAIL quantitativo / EXPLORATORY.** E6: T = 73,05 s (exp. 85,6; BBN 80,4),
   ΔP_b = 0,190 bar (0,51; 0,22); E7c: 82,07 s, 0,207 bar. A fração de líquido perdida pelo riser no blowdown é
   0,13–0,20 em todos os 17 casos (≈ 0,47 no experimento): o déficit de amplitude está no oleoduto–riser, não nos
   equipamentos; a proximidade do período de E7c/E7d não é validação.
6. **P0.** Baseline R24 em 7 grupos (38 corridas, casos BBN identificados); acoplamento conservativo; P0.4: a armadilha
   de underflow mostra o primeiro underflow em 55,94 s com `WAVE` e nenhum em 70 s com `GAS`; do estado da falha, o
   primeiro é α² no Jacobiano de Bendiksen; correção da R24 (U2 = 4,5·10⁻²⁹³ é normal, não denormal).
7. **P4.1 Chexal: BLOCKED com evidência nova.** O estado crítico é a fronteira j_l → 0⁻ com j > 0; Bhagwat–Ghajar (2014)
   é bem definido e monótono do lado cocorrente e **indefinido** para j_l < 0 (potência (1 − x)^1,5 com x > 1), como o
   Chexal; pelo critério de Laplace do próprio B&G, 52,5 e 19 mm estão no mesmo regime de Froude (corrige a R24). Lazy-S
   (P4.4): Caso A extraído; NOT_IMPLEMENTED (geometria por polilinha e frentes múltiplas). P3.2–P3.5, P4.5:
   NOT_VERIFIED/NOT_IMPLEMENTED — campanhas pesadas bloqueadas pelo critério de disco (C: entre 3,3 e 12,9 GB).
8. **Operação (P−1).** Backup verificado (restauração Git R24 + R25, 4997 membros, 119 binários); 12,2 GB de CSV brutos
   classificados (reproduzíveis); meio independente BLOCKED (só compartilhamentos corporativos); guarda qualificada
   por queda simulada com retomada bit a bit; surto externo real às 16:37 (C: 3,3 GB) sem perda.
9. **Regressões PASS:** binário final idêntico ao de campanha; 40/40 testes Fortran, pytest 123 + 22; caminho padrão
   byte-idêntico; opções R13–R24 (inclusive `DYNAMIC`, `VALVE` e `GAS` da R24), baseline R18, restart Euler/BDF2 e
   livro-razão dos remapeamentos bit a bit.

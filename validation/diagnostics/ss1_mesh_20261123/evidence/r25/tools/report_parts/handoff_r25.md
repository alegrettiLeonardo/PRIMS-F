## Atualização: instalação de Cranfield reconstruída, S104 + S101 com controle de nível e de pressão acoplados, 27/11/2026 (rodada 25)

Relatório: [PRIMSF_R25_CRANFIELD_S104_S101_CONTROL_COUPLING_VALIDATION.md](PRIMSF_R25_CRANFIELD_S104_S101_CONTROL_COUPLING_VALIDATION.md).
Mesma branch/worktree; sem push/MR/merge; `main` (`f3717dd`) e PR #5 intocados. Commits `52c2936` (modelo
`CRANFIELD`, `test_cranfield_equipment`, `baselines/R24_SS1_BASELINE.json`) e o commit de relatório/evidências que
segue. Binário final `prims_f_r25_final` = `r25b` (5dc7636c…, recompilado do HEAD `52c2936` com árvore limpa:
idêntico). `r25a` (c9df82cd…) tinha o formato do `cranfield.csv` errado (24 em vez de 25 reais): não usar.

- **Opção nova (opt-in; padrão byte-idêntico):** `separator_model='CRANFIELD'` com `cran_*` obrigatórios (sem padrões
  escondidos): S104 com a geometria da tese (D 0,5, H 0,5, tampos 0,0762 m; V_s = 0,11812 m³; nível por inversão
  exata do volume; span 0,5 m), V126 com PID (back-calculation, filtro derivativo, curso [0,1], atuador de 1ª ordem),
  linha de gás isentrópica **reversível** S104 → S101, S101 de gás com PI de pressão no vent crítico. Resolvido dentro
  da condensação estática do fluxo de saída: secante externa em p4 → regula falsi de Illinois em p1 (S101) → em M_l
  (S104); falha de raiz do nível = `EQ_SEP_FLOODED`. Coeficientes K_v, C_g, C_v e p_sp do equilíbrio do deck.
  `cranfield.csv` (26 colunas), registro `CRANv001` no restart (depois do `EQUIPv01`), linha `cranfield_final_*`.
- **Verificação:** `test_cranfield_equipment` 136 417 verificações (40/40 Fortran); balanço acoplado ≤ 2,6·10⁻¹² kg;
  Jacobiano DF 1,24·10⁻⁶; restart bit a bit Euler/BDF2 e através de um ciclo (4 retomadas da E6 com blowdown e saída
  da cabeça). Achado: a linha de gás inverte quando o nível do S104 cai (p4 < p1); a lei √Δp não é diferenciável em
  vazão nula e a ordem temporal das variáveis do gás cai nessas inversões (física, não regularizada).
- **DOE (desde 414 s de `BCREF_E_N51`, Burr, N51, Euler; parâmetros sintéticos):** E1 77,21 s / 0,204 bar; E3 (S104
  + S101 ∞) 75,48; E4 (S101 2 m³) 70,85; E5 (+ PI nível) 73,08; E6 (+ PI pressão) 73,05 / 0,190 bar / P_s p-p 0,005;
  E7 (alimentação estrangulada Eq. 3.32) **bit a bit = E6**; sensibilidades: V_1 0,5 → 65,47 s (P_s p-p 0,015),
  V_1 8 → 75,46; K_p nível 0,5/8 → 71,32/75,55; pressão P-só/rápido ≈ E6. Em todo o conjunto 65,5 ≤ T ≤ 75,6 s;
  fração de líquido perdida pelo riser ≈ 0,18 em todos (experimento ≈ 0,47) → o déficit de amplitude é do
  oleoduto–riser. SVD: só uma combinação (V_1 + K_p nível) acima da resolução; controle de pressão não identificável.
  SS1 × experimento: FAIL quantitativo / EXPLORATORY (sem PASS de validação).
- **Achado principal — volume da alimentação:** E7c (volume 0,01 m³ entre a V113 crítica e o oleoduto, 10 kPa;
  sintéticos) 82,07 s / 0,207 bar (+12,3 %); vazão de gás de entrada +42 % a −1,7 s e −39 % a +14,1 s do mínimo de
  P_b (BBN Fig. 10: +26…+41 % a −2,5…−5,7 s, −14…−18 % a +12,6…+15,8 s). Hipótese de capacidade aditiva REFUTADA
  pelas previsões registradas antes: E7d (0,02 m³) 82,96 s (previsto ≈ 90), E7e (20 kPa) 77,82 s (previsto ≈ 82;
  vazão +27 %/−16 %, a amplitude medida). O acréscimo acompanha a massa trocada pelo volume através da restrição por
  ciclo, (V_f/RT)Δp_f,p-p; nenhum ponto reproduz período e amplitude da vazão juntos; ΔP_b 0,20–0,21 bar. Próximo
  passo físico: volume e regime reais da alimentação na campanha de Wordsworth (V113 não crítica segundo o BBN;
  T103 2,57 m³ citado pelo BBN).
- **P0.4:** armadilha de underflow só no laço: WAVE 1º underflow 55,94 s (`module_jacobian.f90:53`), GAS nenhum em
  70 s; do estado da falha: α² em `module_closure_law.f90:491`. U2 = 4,5·10⁻²⁹³ é binary64 **normal** (a R24 disse
  "denormal"). Operação fatal 1625 não isolada.
- **P4.1:** estado crítico = j > 0 com j_l → 0⁻; Bhagwat–Ghajar 2014 indefinido para j_l < 0 ((1 − x)^1,5, x > 1);
  La = 0,052 (52,5 mm) e 0,143 (19 mm) ≥ 0,025 → mesmo regime de Froude (a R24 errou ao descartar 19 mm pelo diâmetro).
  BLOCKED pelo acesso a dados (Ghiaasiaan 1995). Lazy-S: Caso A extraído (Tab. 6.1: 0,99/0,2 m/s, 195,9 s; Ap. F com
  vazão de gás inconsistente ×7) — NOT_IMPLEMENTED (polilinha + frentes múltiplas).
- **Armadilhas:** restart a meio de ciclo com `VOLUME_VALVE` e p_feed < p_in do estado dá inversão imediata,
  reportada como `EQ_FEED_NOROOT` (12722) porque a derivada do ramo invertido é NaN (E7b); comparar retomadas
  excluindo a última linha (passo encurtado para `time_dim`) e as colunas `*_residual_cum` do `global_balance.csv`;
  `awk -v t=1.2E+02` em mawk compara como texto (usar `t+0`); a métrica de defasagem do mínimo de P_s salta entre dois
  mínimos rasos quando P_s p-p ≈ 0,005 bar; armadilha global de underflow dispara em `main.f90:768` (perturbação
  inicial) — ativar só no laço.
- **Regressões:** 40/40 Fortran; pytest 123 + 22 (`PRIMS_BIN` = `prims_f_r25_final`); padrão byte-idêntico; opções
  R13–R18 e R23–R24 (FLUX, tabelados, BDF2 + RESTART, `DYNAMIC`, `VALVE`, `GAS`) bit a bit; `R18_SS1_BASELINE`;
  restart Euler/BDF2; livro-razão 4,2·10⁻¹² kg; `XF_BDF2_130`; DOE R21 A/C — `evidence/r25/regression/`.
- **Operação:** guarda `guard25.sh` (`MAXRUN` 4/2/0, `MAXHEAVY` 1/0, `MAXLIGHT` 2) + `slot25.sh HEAVY|LIGHT`;
  nenhuma campanha pesada (C: 3,3–12,9 GB; critério ≈ 12 GB); surto externo 16:37 (C: 3,3 GB) sem perda. Backup em
  `artifacts/primsf-r25-20261127/backup` (restauração R24 + R25 conferida, 119 binários). 12,2 GB de CSV brutos
  R19–R24 classificados como reproduzíveis; meio independente BLOCKED. Fechamento: C: 8,7 GB livres, pagefile
  21,6 GB, VHDX 236 356 MB (folga ext4 ≈ 33,7 GB), `RES/r25` 1,6 GB, `evidence/r25` 71 MB.
- **Não resolvido:** parâmetros do S101/controladores (UNKNOWN na tese); N101 Δt 0,03125, N401, mapas (disco);
  RESERVOIR/3621; Jacobianos em quádrupla dos ramos novos; Lazy-S; fechamento na reversão do líquido.


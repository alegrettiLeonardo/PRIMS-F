## 8. Matriz de gates

| Gate | Estado | Evidência principal |
|---|---|---|
| P−1.1 backup R24 verificável | **PASS** | bundle incremental + R24 restaurados (fsck, 16 refs, 22 HEADs); 4997 membros idênticos; 119 binários; `SHA256SUMS` |
| P−1.2 armazenamento | **PASS** (orçamento definido) / campanhas pesadas **BLOCKED** | C: 3,3–12,9 GB, pagefile até 22,1 GB; critério ≈ 12 GB nunca sustentado; compactação do VHDX depende de autorização |
| P−1.3 CSV brutos | **PASS** (inventário e classificação, 12,2 GB) / meio independente **BLOCKED** | insubstituíveis fora do VHDX no mesmo disco físico; X:/Q: corporativos não usados |
| P−1.4 guarda | **PASS** | queda simulada → parada preventiva só do alvo, retomada bit a bit; evento real 16:37 sem perda; uma campanha pesada por vez (nenhuma iniciada) |
| P0.1 R24_SS1_BASELINE | **PASS** | 7 grupos, 38 corridas, manifestos; casos BBN 8/11 identificados; `baselines/R24_SS1_BASELINE.json` |
| P0.2 restart EQUIPv01 + CRANv001 | **PASS** | Euler e BDF2 bit a bit (meio do transitório) e 4 retomadas ao longo de um ciclo da E6, incluindo blowdown, saída da cabeça e remapeamento |
| P0.3 acoplamento conservativo | **PASS** | balanço acoplado ≤ 6,8·10⁻¹³ kg (Euler) / 2,6·10⁻¹² kg (BDF2); Jacobiano 1,24·10⁻⁶ (306 colunas) |
| P0.4 GAS / 3625 | **PASS** (mecanismo e correção da R24) / operação fatal 1625 **NOT_VERIFIED** | primeiro underflow WAVE 55,94 s, GAS nenhum em 70 s; do estado da falha: α² em `module_closure_law.f90:491` |
| P1.1 auditoria da tese | **PASS** | 43 parâmetros com página e status; manuais 2700/452+ não publicados |
| P1.2 Wordsworth × Montgomery × BBN | **PASS** | CONFIRMED/DERIVED/TRANSFER_HYPOTHESIS/UNKNOWN; T103 2,54 × 2,57 m³ |
| P1.3 S104 | **PASS** | V_s = 0,11812 m³, relação nível–volume exata e inversa (10⁻¹³ m) |
| P1.4 S101 | **PASS** (topologia) / volumes **UNKNOWN** | |
| P1.5 controladores | **PASS** (estrutura) / sintonias **UNKNOWN** | |
| P1.6 alimentação T103/V113 | **PASS** (Montgomery: Eq. 3.32 ⇒ vazão constante, E7 = E6 bit a bit) / transferência para BBN **FAIL** (vazões oscilaram) | E7c–E7e: volume entre a V113 crítica e o oleoduto alonga o ciclo (+4,8 a +9,9 s) e dá a fase medida da vazão de gás — EXPLORATORY (parâmetros sintéticos); hipótese de capacidade aditiva **FAIL** (previsões refutadas) |
| P1.7 tubulações externas | **PASS** (arquitetura) / dinâmica estimada | |
| P2.1 sistema S104/S101 | **PASS** (implementação; parâmetros sintéticos) | `52c2936`, 136 417 verificações, 40/40 testes |
| P2.2 PID de nível | **PASS** | anti-windup, saturação, atuador; τ_L = 0 ≠ PID preservado no modelo `DYNAMIC` |
| P2.3 controle de pressão do S101 | **PASS** (implementação) | PI/P, vent crítico |
| P2.4 identificabilidade | **PASS** (análise) | só K_p/y_eq identificável fora da saturação; SVD: uma direção acima da resolução |
| P2.5 DOE E1–E7 | **EXPLORATORY** | 7 casos incrementais + 7 sensibilidades + E7c–E7e; topo 65,5 ≤ T ≤ 75,6 s; alimentação 77,8–83,0 s |
| P2.6 SS1 autônomo | **FAIL** (comparação quantitativa) / **EXPLORATORY** | 73,05 s / 0,190 bar contra 85,6 s / 0,51 bar; nenhum PASS de validação |
| P3.1 GAS × acústico | **PASS** (derivação, M-matriz, drenagem WAVE) / precisão assintótica **NOT_VERIFIED** | |
| P3.2 RESERVOIR/3621 | **NOT_VERIFIED** | não executado |
| P3.3 Jacobiano quádruplo | **NOT_VERIFIED** | não executado |
| P3.4 N101 Δt 0,03125 | **NOT_VERIFIED** | restart válido; campanha pesada bloqueada |
| P3.5 N401 | **NOT_VERIFIED** | idem |
| P3.6 convergência conjunta | **EXPLORATORY** | T∞ ≈ 78,8 ± 0,1 s (R24), sem dados novos |
| P4.1 Chexal | **BLOCKED** (bloqueio constitutivo específico, evidência nova) | B&G indefinido para j_l < 0; La ≥ 0,025 nos dois diâmetros |
| P4.2 DOE contorno × fechamento | **BLOCKED** | sem fechamento alternativo admissível |
| P4.3 Wordsworth/BBN | **PASS** (reprodução do modelo BBN) / **FAIL** (validação preditiva) | casos 8 e 11, SS1 |
| P4.4 Lazy-S | **NOT_IMPLEMENTED** | caso A extraído; geometria por polilinha e frentes múltiplas inexistentes |
| P4.5 mapas | **NOT_IMPLEMENTED** | campanha pesada bloqueada |
| Regressões | **PASS** | § 7: binário final = campanha; 40/40 Fortran; pytest 123 + 22; padrão e opções R13–R24 bit a bit; restart Euler/BDF2; baseline R18 |

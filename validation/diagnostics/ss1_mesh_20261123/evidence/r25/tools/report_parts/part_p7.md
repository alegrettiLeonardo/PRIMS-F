## 7. Regressões — PASS

Por commit: `52c2936` com `test_cranfield_equipment` (136 417 verificações), as fixtures de restart, balanço e
Jacobiano do modelo novo (§ 2.2–2.3) e o restart através de um ciclo (§ 4.5). Regressão final com
`prims_f_r25_final` (HEAD `52c2936`, árvore limpa, binário **idêntico** ao de campanha `r25b`), `final25.sh`
(todas as corridas pela classe LIGHT do guarda), `evidence/r25/regression/summary.txt`:

| Verificação | Resultado |
|---|---|
| testes Fortran (`run_unit_tests.py`, build de depuração com `-fcheck=all`) | **40/40 PASS** (novo `test_cranfield_equipment`) |
| caminho padrão, N51 20 s | monitor, conservation, fields, boundary_conditions, junction_transmission, momentum_ledger, checkpoint, rejected_proposals e run_status (exceto tempos) **idênticos** |
| opções das rodadas 13–18 (ASM, CS, PW, DELTA, IJU2, MEMO, NEWTON, SPLIT, BDF2, PICARD, COUPLED+SPLIT, Bendiksen, DYNAMIC_BURR, SUBCELL, LIMITED) | bit a bit contra as corridas de referência |
| `R18_SS1_BASELINE` N51 130 s | PASS (9 saídas bit a bit) |
| restart nativo Euler / BDF2 | PASS (passos 509, 841 / 985, 1626; recusas de arquivo truncado e de opção; arquivo Euler lido pelo BDF2) |
| livro-razão BDF2 dos remapeamentos (R23) | PASS: 2 saídas, 6 reinícios, 4,2·10⁻¹² / 4,9·10⁻¹⁴ kg; restart através da saída bit a bit |
| R22 `XF_BDF2_130` (BDF2, duas saídas) | bit a bit contra `r22f` |
| DOE da R21, pontos A e C (19,9 s) | bit a bit contra `r21e` |
| opções da R23 | FLUX (`P11V_FEE_SGR`, 30 s), contornos tabelados (`DOE_C4_GAS_PS`, 414–444 s) e BDF2 + RESTART (`T2_F_dt0.0625`, 60 s): monitor, fields e conservation **bit a bit** |
| opções da R24 | separador `DYNAMIC` (`D2_SEP`) e separador + alimentação `VALVE` (`D4_BOTH`), 414–444 s: monitor, conservation e colunas de estado do `equipment.csv` bit a bit; limite `GAS` (`P11W_FLUX_GAS`, 30 s) bit a bit |
| pytest `tests/` (`PYTHONPATH=scripts`) | **123 PASS** |
| pytest diagnósticos (`test_preflight`, `test_make_deck`, `PRIMS_BIN` = `prims_f_r25_final`, `PRIMS_BASE` = deck T95) | **22 PASS** |
| modelo `CRANFIELD` (binário de campanha = final) | restart Euler/BDF2 e ao longo de um ciclo bit a bit (§ 2.2, § 4.5); E7 = E6 bit a bit (alimentação crítica) |

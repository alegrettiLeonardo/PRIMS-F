# PRIMS-F — Rodada 23 | Robustez BDF2, convergência e investigação física do blowdown

Data: 26/11/2026. Worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123`, branch
`implementation/ss1-mesh-muscl-countercurrent-20261123`. Commits locais desta rodada: `2bc3714` (opções de
robustez, contornos tabelados, testes, regressão do livro-razão), `33bece6` (valores tabelados antes do
diagnóstico inicial) e o commit de relatório/evidências que segue `33bece6`. Sem push, sem merge; `main`
(`f3717dd`) e PR #5 intocados. Continua a rodada 22 (`a2a3150`, `6bc0cc8`, `24e1bae`).

Convenções e estados como na rodada 22: implementação, verificação, qualificação numérica, validação;
PASS / FAIL / BLOCKED / EXPLORATORY / NOT_IMPLEMENTED / NOT_VERIFIED. Restrições permanentes respeitadas: domínio
conservativo único tubo–riser de Burr, inércia, drift-flux, volumes finitos, SUBCELL/ALE, RH completo, GCL,
conservação das três componentes, restart Euler/BDF2, transmissão conservativa na junção. Nenhum clipping, piso
artificial, remoção de massa/momento, relaxamento de tolerância ou calibração experimental. Todas as opções novas
são opt-in; o caminho padrão é idêntico bit a bit.

## 1. Resumo

1. **O pico de vazio do BDF2 (rodada 22) é numérico e tem causa demonstrada.** O remapeamento conservativo numa
   travessia de face (frente do tubo, frente do riser) é uma correção impulsiva aplicada depois do passo aceito;
   a história γ(Uⁿ − Uⁿ⁻¹) do BDF2 a extrapola como se fosse taxa. `bdf2_remap_history='RESTART'` torna cada
   remapeamento um evento (passo seguinte em Euler implícito). N101 BDF2/Roe: α_B 0,33–0,36 → 0,053–0,055
   (Euler 0,054), T 80,10 → 78,26 s; N101 BDF2/MUSCL: α_B 0,42–0,56 → 0,050–0,051, T 80,22 → 78,73 s. A
   hipótese alternativa (somar o incremento a Uⁿ⁻¹, `SHIFT`) foi testada e **refutada** (α_B 0,765) e removida.
2. **O BDF2 passa a convergir no tempo para o limite do Euler.** N51, Burr: BDF2 + RESTART 77,710 / 77,898 /
   77,950 s (Δt 0,125 / 0,0625 / 0,03125; ordem aparente 1,85; Richardson 77,97 s); Euler 76,44 / 77,18 / 77,55
   s (ordem 0,97; Richardson 77,94 s). Os dois integradores concordam a 0,03 s. O BDF2 com Δt 0,125 s, que na
   rodada 22 não estabelecia ciclo, agora o estabelece.
3. **Falha 9621 (BDF2, Δt 0,015625 s, 25,3 s): resolvida** com o conjunto robusto da R22 + RESTART (130 s, 8369
   passos, 111 reinícios de história, balanço 1,4·10⁻¹¹ kg). Controle sem RESTART: o mesmo estado e as mesmas opções **sem** RESTART param em 25,33 s com status 9621 (rejeição 1621): a falha da R21 é reproduzida e a correção é a história do BDF2.
4. **Jacobiano do fluxo gasoso limitado corrigido e verificado.** Com o limite de positividade ativo o fluxo é o
   próprio limite (β U2_L ou −β U2_R); o Jacobiano legado escalava o não limitado por ψ e omitia ∂ψ/∂U.
   `gas_flux_jacobian='EXACT'`: erro 3,7·10⁻¹⁰ (dupla) e 1,4·10⁻¹⁴ (quádrupla) contra diferenças finitas em
   107 faces/641 colunas; o legado tem erro 1,0. A falha do resíduo `FLUX` em 60 s tinha **três** causas
   (Jacobiano, escala móvel no mérito, arredondamento não escalado do LU) e uma quarta latente (piso de
   arredondamento da linha gasosa de Roe sem `STRUCTURED`): a fixture passa de 59,999 s a 66,57 s a partir de
   t = 0 (novo limite: face da junção, 3625, classe conhecida desde a R19) e completa 130 s a partir do estado
   de 100 s.
5. **Física do blowdown — o separador aprofunda o blowdown; a linha de gás alonga o ciclo.** Com P_s e Q_g
   constantes o modelo esvazia 19 % do líquido do riser e P_b oscila 0,20 bar (experimento 0,53 bar). Impondo a
   série digitalizada de P_s (BBN 2010, Fig. 10; amplitude própria 0,11 bar, média preservada) o riser perde
   39–41 % do líquido nos blowdowns que coincidem com a queda de P_s, e P_b chega a 2,59–2,61 bar (experimento
   2,60); pico a pico 0,51–0,53 bar. Mas **um ciclo experimental é pulado** (o aumento de P_s chega durante a
   produção simulada) e a correlação com o P_b experimental cai: não há concordância ciclo a ciclo. Impondo a
   vazão de gás o período passa de 77,1 s para 84–88 s (experimento 80–84 s) e a correlação sobe de 0,49 para
   0,70. Efeito principal de P_s na amplitude +0,30 bar; do gás no intervalo +10 s; interações pequenas.
   **EXPLORATORY**: uma realização, uma escolha de fase declarada, e as séries impostas são respostas do sistema
   experimental, não forçantes independentes. Indica que a diferença de amplitude registrada na R22 está nos
   contornos (capacitâncias do separador e da linha de gás) e não necessariamente no fechamento.
6. **Estimativa do período (Burr):** limite temporal em N51 77,95 ± 0,03 s; malha N51→N201 +0,69 s (Euler,
   Δt 0,0625) com ordem aparente ≈ 0,5 (não assintótica); MUSCL N51–N201 78,01–78,17 s. T∞ ≈ 78,6–79,3 s
   (EXPLORATORY, sem GCI), compatível com os 78,8 s da R22; 73,2 s da EOS da dissertação mantidos.
7. **Limites que permanecem:** face da junção 3625 na fixture FLUX desde t = 0; refluxo real pela junção (3621,
   `RESERVOIR`) **BLOCKED**; ordem espacial não assintótica até N201 (N401 não executado); Chexal em
   contracorrente inclinada **BLOCKED** (sem dados de C₀/V_gj transferíveis); casos independentes e mapas de
   estabilidade **NOT_IMPLEMENTED**.

## 1.1 Matriz de aprovação por gate

| Gate | Estado | Evidência |
|---|---|---|
| P−1.1 integridade, backup | **PASS** | fsck; 9 branches/23 worktrees; SHA256SUMS R19–R22 (2251 arquivos, 0 falhas); bundle 108 MB de todas as refs + 2 tarballs (211 MB) com teste de restauração |
| P−1.2 espaço | **PASS** com ressalva | compactação do VHDX não executada (escolha do usuário); orçamento ≈ 6 GiB; incidente de 26/11 15:51 (seção 6) |
| P0.1 regressão completa | **PASS** (check_all com todas as opções: NOT_VERIFIED) | 38/38 testes Fortran; pytest 123 + 22 (integração do preflight com PRIMS_BIN/PRIMS_BASE); `make check_all` rc 0; regressão final (seção 6) |
| P0.2 linhas de base R22 congeladas | **PASS** | `BCREF_E_N51` (r23c) reproduz `R_E_N51` (R22): mesmos ciclos a 3 decimais (não bit a bit: intervalo de checkpoint diferente corta Δt); `XF_BDF2_130` (R22) bit a bit na regressão final |
| P0.3 regressão REMAP/BDF2 (defeito do `6bc0cc8`) | **PASS** | `check_remap_ledger_bdf2.sh`: binário `a2a3150` **FAIL** (3,9·10⁻² kg); `r23e` **PASS** (4,2·10⁻¹² kg, 2 saídas); restart através da saída bit a bit |
| P0.4 STRUCTURED / NO_JUMP / ROBUST | **PASS** (STRUCTURED); NO_JUMP/ROBUST **PASS** por reuso (sem regressão nova) | `test_structured_projectors` (L·R = I, projetores, linha gasosa de \|A\| = O(U2), limite λ → A22); STRUCTURED remove o colapso de passo da fixture FLUX |
| P1.1 Jacobiano do limitador | **PASS** (verificação); fixture FLUX **PASS parcial** | `test_gas_flux_limiter_jacobian`; FLUX 59,999 → 66,57 s (3625) desde t = 0, 130 s desde 100 s |
| P1.2 pico do gás com BDF2 em N101 | **PASS** (causa demonstrada e corrigida) | `H1_F_N101_RESTART`, `S2_H_N101`; SHIFT refutado |
| P1.3 falha 9621 | **PASS** | `P13_9621_RESTART` 130 s; controle sem RESTART reproduz 9621 em 25,33 s |
| P1.4 Jacobianos em alta precisão | **PASS** para o limitador (quádrupla); célula 64/U3 e MUSCL em quádrupla **NOT_VERIFIED** | `gfj_quad.csv` |
| P1.5 precisão do fluxo gasoso | **PASS** (explicado) | 11 faces com limite ativo só em dupla: ψ = 1 − O(ε), troca de ramo por arredondamento, sem efeito no fluxo |
| P1.6 RESERVOIR / 3621 | **BLOCKED** | sem mudança desde a R22 |
| P2.1 Euler/MUSCL N51–N201 (Burr) | **PASS** (executado); ordem **EXPLORATORY** | Euler 77,18 / 77,58 / 77,87; MUSCL 78,01 / 78,08 / 78,17 s |
| P2.2 BDF2 ≥ 3 níveis de Δt | **PASS** | 77,710 / 77,898 / 77,950 s, ordem 1,85 |
| P2.3 BDF2/MUSCL N101 | **PASS** | 78,73 s, α_B 0,051 |
| P2.4 N401 | **NOT_IMPLEMENTED** (orçamento de disco/tempo) | — |
| P2.5 convergência conjunta | **EXPLORATORY** | seção 4.4 |
| P3.1 hidrostática e inventários | **PASS** | 95 % da excursão é hidrostática; inventário do riser |
| P3.2 séries da Fig. 10, contornos tabelados | **PASS** (implementação + verificação da imposição) | digitalização reprodutível; `inlet_gas_table`, `separator_pressure_table`; P_s imposto com erro RMS 0,006 bar (amostragem) |
| P3.3 DOE 2² C1–C4 | **EXPLORATORY** | seção 5.3 |
| P3.4 Chexal em contracorrente inclinada | **BLOCKED** | seção 5.4 |
| P3.5 casos independentes, P3.6 mapas | **NOT_IMPLEMENTED** | — |
| Regressões finais | **PASS** | seção 6 |

## 1.2 Proveniência

| Binário | SHA-256 (16) | Fonte | Uso |
|---|---|---|---|
| `prims_f_r22f` | `e7022b44e14e7108` | `6bc0cc8` | referência R22 |
| `prims_f_r23a` | — | `24e1bae` + patch 23a (árvore suja) | `H1_F_N101_*`, `S_E_N201`, `S_G_N201` |
| `prims_f_r23b`, `r23b_check_all` | — | + 23b | fixture FLUX, teste do Jacobiano, `make check_all` |
| `prims_f_r23c` | — | + 23c (SHIFT removido, contornos tabelados) | `BCREF_E_N51`, DOE C1/C2, `T2_F_*`, `S2_H_N101`, `S_G_N101_dt0.03125`, `P13_*` |
| `prims_f_r23d`, `r23e` | `f1b5a918f12f3b70` (e) | + 23d, 23e | fixture FLUX (`P11*`), P0.3 |
| `prims_f_r23e` ≡ `2bc3714` | `f1b5a918f12f3b70` | `2bc3714` (recompilado do HEAD: idêntico) | — |
| `prims_f_r23f` = final | `28cee12a3b6e0817` | `33bece6` | DOE C3/C4, regressão final |

Os patches 23b–23f só mudam caminhos com as opções novas ligadas (ou com uma tabela); as corridas feitas com
binários intermediários sem essas opções seguem o mesmo caminho do binário final, o que a regressão final
confere bit a bit para o padrão e para o conjunto robusto da R22. Toda corrida passou por `run_preflight.sh`
(manifesto por corrida em `evidence/r23/manifests/`).

## 2. P−1 e P0 — Ambiente, linhas de base e regressões de entrada

### 2.1 Integridade e espaço (P−1)

Antes de qualquer corrida: `git fsck` limpo; 9 branches e 23 worktrees; os SHA256SUMS das evidências R19–R22
conferem (2251 arquivos, 0 falhas); 8 binários de referência e as fixtures presentes. Cópia de segurança em
`rotordin_frontend/artifacts/disk-cleanup-r23-20261126/primsf-safety-copy/` (bundle de todas as refs verificado,
diffs não commitados de cada worktree, fixtures, entradas/estados/binários; 211 MB; SHA256SUMS; restauração
testada). Resultados brutos: 1100 corridas, 37,2 GiB; as das rodadas 8–22 (11,3 GiB) têm manifesto e binário e
são regeneráveis; as árvores de 18–19/11 (25,9 GiB) não têm manifesto e **não** são garantidamente bit a bit.

Espaço: compactação do VHDX preparada mas **não executada** (o usuário optou por pular); C: ≈ 23,7 GiB livres
no início (pagefile 11,2 GiB), ext4 181,7 GiB num VHDX de 230,8 GiB (≈ 45–49 GiB recuperáveis numa compactação
futura). StatorDin/StatorDOE excluídos intencionalmente pelo usuário: fora do escopo e do backup.

### 2.2 Linhas de base e regressão do defeito do `6bc0cc8` (P0.2, P0.3)

`baselines/check_remap_ledger_bdf2.sh` (novo): `BURR_ISOTHERMAL_SS1_ROBUST`, N51, BDF2 + HISTORY, Δt 0,0625 s,
130 s desde `U_ISO_N51_dp250`; a frente sai do riser duas vezes (44,6 e 122,9 s). Critérios fixados a priori:
≥ 1 remapeamento de saída, reinícios de BDF2 ≥ saídas, |balanço| ≤ 10⁻⁹ kg; e restart a partir do último
arquivo antes da primeira saída idêntico bit a bit ao contínuo.

| Binário | Saídas | Reinícios BDF2 | máx \|balanço\| líquido / gás (kg) | Ledger | Restart através da saída |
|---|---|---|---|---|---|
| `r22e` (`a2a3150`, antes da correção) | 2 | 4 | 3,9·10⁻² / 9,8·10⁻⁵ | **FAIL** | — |
| `r23e` (`2bc3714`) | 2 | 6 | 4,2·10⁻¹² / 4,9·10⁻¹⁴ | **PASS** | **PASS**: restart após o passo 659 (40,08 s), saída em 44,64 s; saídas e checkpoint final bit a bit |

O valor de `r23e` coincide com o registrado na R22 para `XF_BDF2_130` (4,2348·10⁻¹² kg): as opções novas,
desligadas, não mudam o caminho.

### 2.3 STRUCTURED (P0.4)

`tests/test_structured_projectors.f90` completa o teste da R22 com matrizes de estrutura exata da linha gasosa,
A(2,:) = u_g e₂ + U2 ∇u_g, U2 de 10⁻³⁶ a 10⁻²:

- L·R = I e Σ r_k l_k = I a 1 ulp (1,1·10⁻¹⁶) com LAPACK e com STRUCTURED;
- coluna gasosa da identidade relativa a U2: ≤ 2,9·10⁻¹⁶;
- linha gasosa de |A| dividida por U2: STRUCTURED 2,1306 constante de 10⁻³⁶ a 10⁻⁸ (limite existe); **LAPACK
  devolve exatamente 0 para U2 ≤ 10⁻¹⁸** — o acoplamento do gás na dissipação de Roe desaparece, que é o piso
  que travou a fixture FLUX (seção 3.1);
- λ_acústico → A22 (u_g = u − c + δ): estrutura aceita com resíduo ≤ 10⁻¹³ para δ ≥ 10⁻³ e recusada de forma
  limpa abaixo disso (status 13: resíduo; 11: par complexo). Nunca é aceito vetor inconsistente. No SS1
  |u − c − u_g| é da ordem de c (dezenas de m/s): limite inalcançável.

NO_JUMP e ROBUST não receberam teste novo; seguem qualificados pelas fixtures da R22, reexecutadas na regressão
final.

## 3. P1 — Robustez numérica

### 3.1 Jacobiano do fluxo gasoso limitado e a fixture FLUX (P1.1, P1.4, P1.5)

Com `gas_flux_positivity='LIMITED'` e limite ativo (ψ < 1), o fluxo gasoso é **o limite**: G = β U2_L
(superior) ou −β U2_R (inferior), β = max(s_p, |u_gL|, |u_gR|). Sua derivada é ∂G = ∂(β U2) com
U2∇u_g = A(2,:) − u_g e₂ para o argumento ativo de β; o legado usava ψ ∂F_unlim, sem ∂ψ.

`tests/test_gas_flux_limiter_jacobian.f90`: estados adversariais (U2 de 10⁻³⁰ a 0,5, co/contracorrente,
degraus de pressão), dissipação congelada como na matriz de Newton, diferenças centrais em h e h/2 aceitas só
quando concordam (sem troca de ramo no estêncil).

| Precisão | Faces com limite ativo | Colunas resolvidas | Erro EXACT | Erro PSI |
|---|---|---|---|---|
| dupla | 107 | 641 | 3,7·10⁻¹⁰ | 1,0 |
| quádrupla (real128) | 96 | 576 | 1,4·10⁻¹⁴ | 1,0 |

As 11 faces a mais em dupla têm ψ = 1 − O(ε): o ramo do limite é escolhido pelo arredondamento, sem efeito no
fluxo (P1.5).

Fixture FLUX (`R21_SS1_BASELINE` + `gas_residual_scale='FLUX'`, N51, 130 s). Cada causa foi reproduzida antes
da correção seguinte:

| Configuração | Para em | Causa do limite |
|---|---|---|
| FLUX, PSI (legado) | 59,999 s | Jacobiano sem ∂ψ |
| FLUX_FROZEN + EXACT | 60,08 s | LU não escalado: incremento do gás é arredondamento |
| + EQUILIBRATED (escala por conteúdo) | 66,12 s | célula com U2 = 3·10⁻⁹⁵ que precisa de +2·10⁻³⁴: conteúdo é escala errada |
| + EQUILIBRATED (escala FLUX congelada, 23e) | 107,4 s (colapso Δt 7,7·10⁻⁴ s; parado) | ponte líquida no riser com U2 10⁻³¹–10⁻³⁸: linha gasosa de Roe do LAPACK é 0 (seção 2.3) |
| + `eigen_gas_row='STRUCTURED'`, desde 100,15 s | **130 s** a Δt máx. (105 s de parede) | — |
| as quatro, desde t = 0 | 66,57 s | face da junção 3625 (classe conhecida desde a R19) |
| FLUX + PSI + STRUCTURED, desde t = 0 | 59,999 s | idêntico ao legado: STRUCTURED sozinho não move o limite (atribuição: as três correções são necessárias; STRUCTURED é a quarta, para a ponte líquida) |

Escala do mérito: max(|U2ⁿ|, |U2|, Δt|F_g|/Δs) congelada no iterado base (`FLUX_FROZEN`), porque a escala
móvel tornava o mérito não monótono. Solução equilibrada: (R_s J C_s) y = −R_s r, dx = C_s y, colunas pela
magnitude de cada incógnita e linhas pelas escalas do resíduo (gás: a escala FLUX congelada). Em aritmética
exata dá o mesmo dx; muda só a distribuição do arredondamento.

Pendente (NOT_VERIFIED): coluna U3 da célula 64 e Jacobiano MUSCL em quádrupla.

### 3.2 Pico de vazio do BDF2 e a história do remapeamento (P1.2)

| Caso (Burr) | T (s) | α_B na saída | Observação |
|---|---|---|---|
| N101 Euler/Roe (R22) | 77,58 | 0,054 | referência |
| N101 BDF2/Roe (R22) | 80,10 | 0,34–0,36 | pico não monótono |
| N101 BDF2/Roe + RESTART | 78,26 | 0,053–0,055 | 760 reinícios por remapeamento, 983 passos BE de 10 554 |
| N101 BDF2/MUSCL (R22) | 80,22 | 0,42–0,56 | |
| N101 BDF2/MUSCL + RESTART | 78,73 | 0,050–0,051 | |
| N101 Euler/MUSCL (R22) | 78,08 | 0,048–0,050 | |
| N101 BDF2 + SHIFT | — | 0,765 | hipótese refutada; corrida interrompida em 297 s |

Mecanismo: o resíduo do BDF2 é U − Uⁿ − γ(Uⁿ − Uⁿ⁻¹) + Δt_eff L(U) = 0; o remapeamento altera Uⁿ depois do
passo, e o termo γ(Uⁿ − Uⁿ⁻¹) reinjeta o salto nos passos seguintes. Com RESTART a ordem do BDF2 cai só nos
passos de evento (≈ 9 %); a ordem global medida em N51 é 1,85.

### 3.3 Falha 9621 (P1.3)

`P13_9621_RESTART` (estado R21 `TR_B_N51_dt0.015625`, conjunto robusto R22 + RESTART, BDF2 Δt 0,015625 s):
completa 130 s (8369 passos, 12 rejeições, 111 reinícios por remapeamento, 2 saídas da frente, balanço
1,4·10⁻¹¹ / 1,0·10⁻¹² kg). Controle sem RESTART: o mesmo estado e as mesmas opções **sem** RESTART param em 25,33 s com status 9621 (rejeição 1621): a falha da R21 é reproduzida e a correção é a história do BDF2.

### 3.4 RESERVOIR / 3621 (P1.6)

Sem trabalho novo: o ciclo saída → refluxo → saída continua bloqueado na junção (3621). **BLOCKED.**

## 4. P2 — Convergência (EOS de Burr, SS1)

Métricas de `r23_cycles.py` (mínimos de P_b separados por > 40 s após 250 s; últimos 4–5 ciclos).

### 4.1 Refinamento temporal (N51)

| Esquema | Δt 0,125 | Δt 0,0625 | Δt 0,03125 | Ordem aparente | Richardson |
|---|---|---|---|---|---|
| Euler/Roe | 76,440 | 77,175 | 77,550 | 0,97 | 77,94 |
| BDF2/Roe (R22) | 80,113 | 78,582 | 78,198 | — (por cima, α_B 0,23 → 0,075) | — |
| BDF2/Roe + RESTART | 77,710 | 77,898 | 77,950 | 1,85 | 77,97 |

Dispersão ciclo a ciclo 0,05–0,08 s. α_B do BDF2 + RESTART: 0,058–0,059 nos três níveis (Euler 0,057–0,059).

### 4.2 Refinamento espacial (Δt 0,0625 s, Euler)

| Reconstrução | N51 | N101 | N201 | Observação |
|---|---|---|---|---|
| Roe (1ª ordem) | 77,175 | 77,581 | 77,865 | razão 1,43, ordem ≈ 0,5: não assintótica |
| MUSCL van Leer | 78,014 | 78,075 | 78,167 | diferenças ≤ dispersão (0,02–0,10 s) |

MUSCL N101: 78,075 s (Δt 0,0625) e 78,469 s (Δt 0,03125); com ordem temporal 1, T(Δt → 0) ≈ 78,86 s em N101.

### 4.3 Física N51 × N201 (Euler, P3.1)

| | N51 | N201 |
|---|---|---|
| etapas (s): formação / produção / penetração / blowdown | 16,1 / 41,6 / 10,8 / 8,8 | 14,7 / 43,3 / 10,6 / 9,2 |
| amplitude de P_b (bar) | 0,204 | 0,208 |
| parcela gravitacional / atrito / inércia | 0,194 / 0,001 / 0,008 | 0,197 / 0,001 / 0,010 |
| vazio médio do riser no mínimo de P_b | 0,19 | 0,19 |
| intervalo selado / (ΔM/ṁ) | 57,6 / 57,6 s | 58,0 / 57,9 s |

### 4.4 Convergência conjunta (P2.5) — EXPLORATORY

Correção temporal em N51 (Euler e BDF2 concordam): +0,77 s sobre Δt 0,0625. Correção espacial até N201
(Euler): +0,69 s, ainda não assintótica. Supondo efeitos aditivos (interações da R22 ≤ 0,07 s):
T(N201, Δt → 0) ≈ 78,6 s (Roe) e ≈ 78,9 s (MUSCL); extrapolar a malha com a ordem aparente 0,5 somaria até
+0,7 s. **T∞ ≈ 78,6–79,3 s**, compatível com 78,8 s da R22, sem GCI (ordem espacial não identificada). O BBN
reporta 80,4 s (modelo) e 85,6 s (experimento, FFT); os mínimos digitalizados da Fig. 10 dão 80,2 / 83,4 /
84,0 s (média 82,5 s).

## 5. P3 — Física do blowdown e condições de contorno

### 5.1 Série experimental (P3.2)

Digitalização reprodutível da Fig. 10 do BBN 2010 (raster 1103 × 351; calibração pelos quadros e grade, desvio
≤ 1,3 px; pixels de curva por cor; sem interpolação): `r23_digitize_bbn_fig10.py`.

| Série | média | mín. | máx. | pico a pico |
|---|---|---|---|---|
| P_b (bar abs) | 2,999 | 2,601 | 3,134 | 0,533 |
| P_s (bar abs) | 2,074 | 2,019 | 2,131 | 0,112 |
| Q_g0 (L/s padrão) | 0,246 | 0,201 | 0,348 | — |
| Q_l0 (L/s) | 1,145 | — | — | — |

Q_g0 tem picos nos mínimos de P_b (resposta acoplada da linha de gás). Tabelas de contorno
(`r23_bc_tables.py`): vazão mássica de gás = Q_g0 · ρ_std (1,2040 kg/m³) reescalada para a média do deck
(fator 0,968; o experimento tem +3,3 %); P_s deslocada para a média do deck (2,08 bar, +586 Pa); tempo
t_sim = t_exp − 1227,79 + 437,20 (primeiro mínimo experimental sobre um mínimo do ciclo simulado). O solver
recusa qualquer passo fora da tabela (9701/9702, sem extrapolação).

### 5.2 Decomposição hidrostática e inventários (P3.1)

A excursão de P_b é 95 % gravitacional em todos os casos; o líquido retirado do riser no blowdown mede a
amplitude. Com contornos constantes o riser perde 19 % do líquido (5,3 de 27,1 kg) e o vazio médio no mínimo é
0,19; o experimento exige ≈ 0,47 para 2,60 bar.

### 5.3 DOE 2² dos contornos experimentais (P3.3) — EXPLORATORY

Euler N51, EOS de Burr, restart comum em 414,01 s do ciclo estabelecido de `BCREF_E_N51`, janela 420–700 s.
A = vazão de gás (constante | tabela), B = pressão do separador (constante | tabela).

| Caso | média P_b | mín. | máx. | pico a pico | intervalos entre mínimos (s) | RMS vs exp. | correlação | líquido retirado do riser |
|---|---|---|---|---|---|---|---|---|
| experimento | 2,992 | 2,601 | 3,134 | 0,533 | 80,2 / 83,4 / 84,0 | — | — | ≈ 47 % (inferido) |
| C1 (−,−) | 3,013 | 2,853 | 3,057 | 0,204 | 77,1 / 77,3 / 77,1 | 0,146 | 0,49 | 19 % |
| C2 gás (+,−) | 3,012 | 2,821 | 3,058 | 0,237 | 84,4 / 87,6 / 88,3 | 0,128 | 0,70 | 22 % |
| C3 P_s (−,+) | 3,016 | 2,610 | 3,117 | 0,507 | 81,4 / 83,1 / 57,7 | 0,158 | 0,37 | 39 % |
| C4 ambos (+,+) | 3,015 | 2,590 | 3,117 | 0,527 | 81,8 / 81,1 / 90,8 | 0,153 | 0,47 | 41 % |

Efeitos do planejamento 2² (diferença de médias; um só realização, sem réplica, portanto sem erro puro):

| Métrica | A (gás) | B (P_s) | AB |
|---|---|---|---|
| pico a pico de P_b (bar) | +0,026 | **+0,296** | −0,006 |
| mínimo de P_b (bar) | −0,026 | **−0,237** | +0,006 |
| intervalo médio entre mínimos (s) | **+10,0** | −2,7 | +0,5 |
| correlação com o P_b experimental | +0,15 | −0,17 | −0,05 |
| RMS da diferença (bar) | −0,012 | +0,019 | +0,007 |

Leitura (hipóteses, não conclusões):

1. **Profundidade do blowdown ← separador.** Uma oscilação de 0,11 bar em P_s produz 0,30 bar a mais de
   amplitude em P_b porque aprofunda o blowdown (o riser perde 39–41 % do líquido contra 19 %; P_b − P_s oscila
   0,42–0,44 contra 0,20 bar; vazio médio do riser 0,37 no mínimo de C4): é amplificação hidrostática, não soma
   da pressão imposta. No experimento P_s cai logo depois de cada mínimo de P_b; quando essa queda coincide com
   um blowdown simulado, ele chega aos mínimos experimentais (2,61 bar em 437 s, 2,63 bar em ≈ 605 s).
2. **Não há concordância ciclo a ciclo.** Com P_s imposto, o mínimo experimental de ≈ 520 s **não aparece** na
   simulação (ciclo pulado: o aumento de P_s em 510 s chega durante a produção simulada e adia o blowdown), daí o
   intervalo de 57,7 s em C3 e de 90,8 s em C4, e a correlação menor (0,37–0,47). A amplitude de 0,51–0,53 bar
   vem de eventos isolados e não de um ciclo reproduzido.
3. **Período ← linha de gás.** A vazão experimental de gás, que cresce depois de cada blowdown, alonga o
   intervalo selado (69,9 contra 57,6 s no ciclo analisado de C2) e leva os intervalos para 84–88 s
   (experimento 80–84 s); a correlação sobe para 0,70.
4. As séries experimentais são **respostas** do separador e da alimentação de gás ao próprio escoamento: impô-las
   transfere para o modelo parte da dinâmica do experimento com a fase do experimento. Como o período simulado
   (77 s) difere do experimental (82,5 s), a forçante perde a fase ao longo da janela. O próximo passo físico é
   modelar as capacitâncias (volume de gás do separador com a sua válvula; linha de gás com pressão de suprimento)
   e deixar que a fase surja do acoplamento — **NOT_IMPLEMENTED**.
5. Observação lateral: em C3 um único passo aceito (607,82 s) mostra P_b 0,22 bar abaixo dos vizinhos, com uma
   golfada de gás pela base do riser (ṁ_g = 3,9·10⁻³ kg/s contra 0 nos passos vizinhos) durante o selo
   intermitente; balanço de massa normal. Causa **NOT_VERIFIED**; não altera as métricas acima.
   Em C4 a velocidade superficial de líquido na saída fica negativa por instantes (j_l mín. −0,07 m/s).

### 5.4 Chexal em contracorrente inclinada (P3.4) — BLOCKED

Bases procuradas: Bhagwat & Ghajar 2014 (co-corrente; contracorrente só em descendente com bolhas), Kinoshita
2019 (feixes de varetas), Ghiaasiaan et al. 1995 (tubo de 19 mm, 0/8/28/45/60° da vertical, ar–água em
contracorrente a 160 kPa, j_l ≤ 0,1, j_g ≤ 1,5 m/s; C₀/V_gj não tabelados na página acessível; texto completo
indisponível). O número de Eötvös do tubo de 19 mm (≈ 49) é muito menor que o do SS1 (52,5 mm, ≈ 371): mesmo
com os dados, a transferência do fechamento não seria direta. Fontes:
<https://www.osti.gov/biblio/46152>, <https://ouci.dntb.gov.ua/works/4OzrBAW7>,
<https://www.nrc.gov/docs/ML0812/ML081280202.pdf>, <https://doaj.org/article/58e174423e8544938f4bab3bf22f62d6>,
<https://wx1.ans.org/pubs/journals/nse/a_59181>.

### 5.5 Casos independentes e mapas de estabilidade (P3.5, P3.6) — NOT_IMPLEMENTED

## 6. Regressões e incidente operacional

Binário final `prims_f_r23_final` (28cee12a…, `33bece6`, árvore limpa; recompilado do HEAD: idêntico ao `r23f`).
Resumo completo em `evidence/r23/regression/summary.txt`:

| Verificação | Resultado |
|---|---|
| testes Fortran (`make test`) | **38/38 PASS** (novos: `test_gas_flux_limiter_jacobian`, `test_structured_projectors`) |
| pytest `tests/` (`PYTHONPATH=scripts`) | **123 PASS** |
| pytest diagnósticos (`test_preflight`, `test_make_deck`, com `PRIMS_BIN`/`PRIMS_BASE`) | **22 PASS** (a integração do preflight só é pulada sem essas variáveis) |
| `make check_all` (−fcheck=all, armadilhas de FPE) | compila, rc 0 (`r23b`); a corrida de diagnóstico com todas as opções desde um restart da R22 falhou no primeiro passo sem erro de execução: inconclusiva, **NOT_VERIFIED** |
| caminho padrão (20 s, N51) | **idêntico bit a bit** à referência: monitor, conservação, campos, contornos, junção, livro-razão de momento, checkpoint, propostas rejeitadas, run_status (exceto tempos) |
| 9 opções da rodada 13 + PICARD, COUPLED+SPLIT, Bendiksen, DYNAMIC_BURR, SUBCELL (R17), LIMITED (R18) | **bit a bit** às corridas de referência |
| `R18_SS1_BASELINE` N51 130 s | **PASS**, 9 saídas bit a bit |
| restart nativo Euler (2 pontos) + 2 recusas | **PASS** |
| restart nativo BDF2 (2 pontos, 790 e 157 passos BDF2 depois) + 2 recusas + arquivo BE lido por BDF2 | **PASS** |
| livro-razão do remapeamento com BDF2 (P0.3) e restart através da saída | **PASS** |
| `XF_BDF2_130` da R22 (conjunto robusto, BDF2, duas saídas) | **bit a bit** ao `r22f` em monitor, checkpoint, campos, conservação, frentes, saída e junção |
| pontos A e C do DOE da R21, primeiros 19,9 s | **bit a bit** ao `r21e` |

A primeira execução do resumo marcou `XF_BDF2_130` como diferente por um defeito do verificador (comparava o
arquivo `RLX_*.stdout` em vez do diretório da corrida); refeita a comparação, tudo é idêntico. O verificador
foi corrigido e a correção está registrada no próprio resumo.

**Incidente de 26/11, 15:49–15:55.** C: caiu de 12,2 GB para 1,0 GB em dois minutos (0 MB no Windows às 15:52)
e voltou a 16,1 GB. Causa externa às corridas: o pagefile foi a 17,8 GB alocados (estava em 11,2 GiB; voltou a
13,2 GB), outra sessão escrevia packs git no repositório `rotordin_frontend` e a distribuição Ubuntu-24.04 estava
ativa; o VHDX do `weg-linux` cresceu só 32 MB (o ext4 reaproveita blocos livres). O guarda funcionou como
projetado: PAUSE abaixo de 12 GiB, parada de tudo abaixo de 5 GiB (`DOE_C2_GAS` interrompida em 597 s e refeita
do início; nenhuma evidência parcial usada). Depois: paralelismo reduzido de 4 para 2 e limiar de lançamento de
17 GiB para 14 GiB (piso de 5 GiB + crescimento observado do pagefile + margem); PAUSE/STOP inalterados.
Registro em `r23/incidents/`. Nenhum arquivo excluído, pagefile intocado, sem fstrim.

## 7. Figuras

Em `evidence/r23/fig/`:

- `convergence_period.png`: período contra Δt (Euler, BDF2 da R22, BDF2 + RESTART; limites de Richardson) e
  contra a malha (Roe, MUSCL);
- `doe_bc_pb_ps.png`: P_b e P_s dos casos C1–C4 sobre a série experimental digitalizada;
- `bbn2010_fig10_digitized_overlay.png`: controle visual da digitalização;
- `ss1_3d_C1cycle_alpha.gif`, `ss1_3d_C3cycle_alpha.gif` (PyVista, um ciclo de C1 e de C3 na geometria real,
  cor = fração de vazio por célula, sem interpolação) e os quadros PNG de cada evento; `timeseries_matplotlib.png`.
  MP4 **não gerado**: o ambiente não tem `imageio_ffmpeg` nem `ffmpeg` (limitação registrada pela ferramenta).

## 8. Pendências, em ordem de impacto

1. Modelo físico das capacitâncias do separador e da linha de gás (seção 5.3): é o candidato mais forte para a
   amplitude e o período do experimento; substituiria a imposição de séries.
2. Face da junção 3625 na fixture FLUX desde t = 0.
3. Ordem espacial: N401 (Roe e MUSCL) com Δt refinado; GCI.
4. Refluxo pela junção (3621) para `RESERVOIR`.
5. Coluna U3 da célula 64 e Jacobiano MUSCL em quádrupla.
6. Dados de C₀/V_gj em contracorrente inclinada com Eo comparável ao SS1.

## 9. Reprodução

```
# binário final
cd ~/Documentos/PRIMS-F-ss1-mesh-20261123 && git checkout 33bece6 && make && make test      # 38/38
D=validation/diagnostics/ss1_mesh_20261123
# P0.3: defeito do 6bc0cc8
BIN=.../prims_f_r23f $D/baselines/check_remap_ledger_bdf2.sh OUT
# BDF2 com reinício por remapeamento (P1.2, P2.2)
$D/baselines/run_baseline.sh BURR_ISOTHERMAL_SS1_ROBUST ID WALL time_dim=800.0 dt_max_s=0.0625 \
  "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'" "bdf2_remap_history='RESTART'" "initial_u_file='$D/baselines/fixtures/U_ISO_N51_dp250.txt'"
# fixture FLUX (P1.1)
... R21_SS1_BASELINE ... "gas_residual_scale='FLUX_FROZEN'" "gas_flux_jacobian='EXACT'" "newton_linear_scaling='EQUILIBRATED'" "eigen_gas_row='STRUCTURED'"
# contornos experimentais (P3.2, P3.3)
python3 $D/r23_digitize_bbn_fig10.py FIG10.png FIG10_DIR
python3 $D/r23_bc_tables.py FIG10_DIR 437.20 TABLES
... restart_file=<BCREF_E_N51 restart_step6642.dat> time_dim=705.0 "inlet_gas_table='TABLES/inlet_gas_table.txt'" "separator_pressure_table='TABLES/separator_pressure_table.txt'"
python3 $D/r23_doe_bc.py RUNS FIG10_DIR TABLES OUT 420 700
python3 $D/r23_cycles.py OUT.json 250 5 LABEL=RUN ...
```

Evidências: `validation/diagnostics/ss1_mesh_20261123/evidence/r23/` (manifestos e decks efetivos de cada
corrida, `run_status`, séries de ciclo, análises JSON, tabelas de contorno, digitalização, figuras, regressão
final, SHA256SUMS).

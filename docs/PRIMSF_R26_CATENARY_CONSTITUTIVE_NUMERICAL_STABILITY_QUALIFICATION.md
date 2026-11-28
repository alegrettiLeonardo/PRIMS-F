# PRIMS-F — Rodada 26: qualificação Catenary V1.0 — fechamento constitutivo, robustez numérica, convergência e mapa de estabilidade

Data: 28/11/2026. Worktree `~/Documentos/PRIMS-F-ss1-mesh-20261123`, branch
`implementation/ss1-mesh-muscl-countercurrent-20261123`.

- **Commits locais:** `7c8cba28` (transição `bendiksen_transition='LINEAR'`, opt-in, com o teste
  `test_bendiksen_transition`) e o commit deste relatório e das evidências.
- **Binário final:** `prims_f_r26_final` (SHA-256 `15c9ad62…`), recompilado do HEAD `7c8cba28` com árvore limpa e
  **idêntico** ao binário de campanha `prims_f_r26a`.
- **Sem merge nem alteração da `main`.** O push da branch e a abertura do PR no GitHub foram pedidos pelo usuário para
  depois do fim da rodada.
- **Dados e evidências:** resultados brutos em `RES/r26` (`RES = ~/Documentos/PRIMS-F-ss1-mesh-results-20261123`);
  evidências versionadas em `validation/diagnostics/ss1_mesh_20261123/evidence/r26/` (`SHA256SUMS`).
- **Documentos associados:** [PRIMSF_CATENARY_V1_QUALIFICATION_MATRIX.md](PRIMSF_CATENARY_V1_QUALIFICATION_MATRIX.md)
  e [PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md](PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md).
- **Regras:** `AGENTS.md` não existe na worktree; valem as restrições do pedido (formulação de Burr preservada,
  funcionalidades novas opt-in, nenhuma calibração ao experimento, critérios congelados antes dos resultados).

## 0. Resumo

1. **Prontidão: `RESEARCH_ONLY`, com um candidato a `CATENARY_V1_RC_RESTRICTED` definido (§ 8).**
   - O solver preserva a formulação de Burr, converge e reproduz o modelo publicado. O período fica a ±4 % do BBN em
     12 ciclos-limite SS1/SS2.
   - A estabilidade linear concorda com o experimento em todo o mapa publicado.
   - Faltam três coisas: metade dos transitórios do mapa para em duas famílias de falha identificadas, o SS3 não
     completa e não existe guarda prévia de domínio. A amplitude fica 19–86 % abaixo do experimento.
2. **Contracorrente (P1).**
   - O 1071 é uma limitação matemática do Chexal publicado: três raízes a 40 dígitos e C3 com continuidade de Hölder de
     ordem 0,001. Não é erro de implementação.
   - A faixa de raízes múltiplas ocupa 12–14 % de U₃ acima da reversão.
   - O Bendiksen tem recuperação única para α < α_c fora de Fr_j = 3,5. Foi implementada a transição contínua do
     código original (`bendiksen_transition='LINEAR'`, opt-in, 320 verificações, hiperbólica). Mesmo assim, o
     cruzamento sustentado de Fr_j = 3,5 não converge no passo implícito.
   - Ghiaasiaan 1995/1997 continua indisponível por fontes legítimas (BLOCKED). Nenhum fechamento foi escolhido pelo
     experimento.
   - Bhagwat em vez de Bendiksen alonga o período em 4,94 s (+6,5 %), ≈ 70 vezes a incerteza numérica.
3. **Robustez numérica (P2).**
   - A positividade foi derivada: Euler para qualquer cota β, e o BDF2 com condição de histórico.
   - A operação fatal 1625 foi isolada: drenagem acústica, depois U₂ = 4,5·10⁻²⁹³, depois massa de gás perdida num
     estágio RK4, depois recusa de domínio em α = 0.
   - **A cota `GAS` não é proporcional à escala gasosa.** Atua em ≈ 1/3 das faces, inclusive bifásicas, com erro
     O(Δs): +1,28 / +0,69 / +0,48 s no período em N51 / N101 / N201, a 2–3× o custo. O Jacobiano exato da cota (com ∂ψ/∂U)
     corta 64 % das iterações de Newton.
   - A recusa 3621 é a configuração H7 com λ₂ > s (BLOCKED, mecanismo específico).
   - O Jacobiano MUSCL em precisão quádrupla é exato (306 colunas).
4. **Convergência (P3), caso 2.**
   - **T_∞ = 78,88 ± 0,07 s, A_∞ = 0,2128 ± 0,0005 bar.**
   - Achado novo: com Δt fixo o ciclo discreto trava num número inteiro de passos, e o período varia em degraus de Δt.
   - O BDF2 tem ordem aparente 1,42 pelos reinícios de histórico nos eventos de frente, cujo número cresce com N.
     Euler converge para o mesmo limite (ordem 1,09).
   - O erro espacial do período fica abaixo do quantum de Δt de N51 a N201. A frente e as etapas convergem com
     p ≈ 1,9.
   - N401 ficou INDETERMINATE (custo de ≈ 37 h).
5. **Casos e estabilidade (P4/P5).**
   - Matriz de 41 casos (BBN 2010, Tabelas 3 e 4), com critérios congelados antes dos resultados.
   - Estabilidade linear do estacionário discreto: 40/41 em N51 e 41/41 com N101 nos dois pontos marginais.
     Fronteira na forma da Fig. 22 do BBN, com sensibilidade de malha medida.
   - Transitórios: 19 resultados válidos (6 SS1, 6 SS2, 7 estáveis) e 19 paradas, todas atribuídas a duas famílias:
     - A: transição Fr_j = 3,5 do Bendiksen no blowdown, limite constitutivo;
     - B: formação do selo com o líquido do riser descendo, falha do solver T1 da junção.
   - SS3 não avaliado.
   - A auditoria do momento mostra um riser quase estático. **O déficit de amplitude é de inventário expulso no
     blowdown** (o riser perde 20 % da coluna contra ≈ 50 % necessários), e não de atrito ou inércia.
   - Mapa-piloto calculado, sem interpolação através de falhas.
6. **Regressões no binário final** (idêntico ao de campanha): PASS — binário final idêntico ao de campanha; 41/41 Fortran; pytest 123 + 22; padrão, opções R13–R25, baseline R18, restart Euler/BDF2, livro-razão e CRANFIELD bit a bit; LINEAR idêntico a STEP no SS1 de referência.
7. **Operação.**
   - Uma emergência de disco causada pelo operador (um `grep` com 15 GB de memória que expandiu o pagefile) foi
     tratada pela guarda sem perda. As 4 corridas foram retomadas dos arquivos de restart, pelo mesmo mecanismo cuja
     retomada bit a bit foi verificada no teste da guarda (§ 1.3).
   - C: fechou com 10,5 GB livres; o VHDX ficou inalterado.


## 1. P−1 — Segurança operacional

### 1.1 Backup e integridade (P−1.1/P−1.2) — PASS

Backup incremental fora do VHDX, `artifacts/primsf-r26-20261128/backup/` (114 MB, `SHA256SUMS` com 31 arquivos):
refs e worktrees (16 refs, 22 HEADs de worktree; o `git bundle` incremental foi recusado por estar vazio, porque
nenhum commit novo existia desde os bundles da R25), diffs e arquivos não versionados das 7 worktrees históricas
com alterações, `r26-essential.tar.gz` (2759 membros: arquivos < 2 MB e todos os estados de restart/checkpoint da
R25, a corrida interrompida `H2_F_N101_dt0.03125` da R24, 5 binários novos), toolchain e scripts finais da R25.
Verificação (`pm1_verify.sh`): R24 e R25 ainda verificam; restauração R24 all-refs + R25 incremental + R25 final
num repositório vazio, `git fsck` limpo, **todas as 16 refs e os 22 HEADs restauráveis**, `b2bbd69`, `52c2936`,
`ce88f12` e `f3717dd` presentes, fonte de `b2bbd69` com hash idêntico, 2759 membros idênticos às fontes:
**RESULT PASS**. O backup final da rodada acrescenta o bundle dos commits R26 (§ 11).

### 1.2 Auditoria de armazenamento e memória (P−1.3)

| Grandeza | Início (08:24) | Durante a campanha |
|---|---|---|
| C: livre | 16,06 GB (WSL) / 15,7 GB (Windows) | 12,0–13,4 GB; queda de 16,1 para 12,8 GB durante um backup de 114 MB = consumo **externo** |
| pagefile alocado | 14,4 GB (pico histórico 27,8 GB) | 14,3 GB |
| carga de commit Windows | 37,2 / 46,4 GB | 37–40 GB |
| VHDX weg-linux | 236 356 MB | inalterado |
| ext4 usado | 202,7 GB (folga no VHDX ≈ 33 GB) | 203,0 GB |
| memória WSL (limite 14 GB, 4 CPUs) | 12,4 GB disponíveis | 12,3 GB |

Existem dois compartilhamentos de rede corporativos (X:, 8,8 TB livres; Q:, 6 GB). **Não foram usados**: gravar
resultados do PRIMS-F num compartilhamento corporativo é decisão do usuário. Toda a campanha gravou na folga do
ext4 (sem crescimento do VHDX).

**Custo medido por classe** (R24/R25, por 100 s simulados): N51 Euler/Roe 140 s de parede e 6,4 MB; N101 BDF2/Roe
Δt 0,03125 390 s; N201 BDF2/MUSCL 620 s e 31 MB. A estimativa inicial do mapa (33 casos, ≈ 64 000 s simulados,
≈ 25 h de CPU, ≈ 4,5 GB brutos ≈ 1,2 GB compactados) foi feita antes da extensão para 41 casos (§ 6.1). O
consumo real fica no § 11.

### 1.3 Orçamento por atividade e guarda (P−1.4/P−1.6) — PASS

A guarda da R25 bloqueava toda campanha pesada porque somava ao orçamento a pior taxa externa já vista
(280 MB/s × 60 s ≈ 16,8 GB), algo que a campanha não pode evitar nem causar. A `guard26.sh` mantém a mesma
amostragem (30 s) e separa as duas coisas:

- **orçamento da atividade** = C:livre − 5120 (piso) − 512 (checkpoint) − 4096 (reserva para um surto externo
  entre amostras) − crescimento de pagefile forçado pela memória das corridas − crescimento do VHDX (ext4 + saídas
  estimadas − VHDX, mais o crescimento observado desde o início);
- MAXRUN 4 / 2 / 0 conforme o orçamento; **MAXHEAVY = 1** (uma campanha pesada por vez, regra do usuário);
- risco externo tratado pela **parada preventiva** (C:livre − queda prevista em 60 s < piso + checkpoint) e pela
  emergência (< 5120 MB): matam as corridas; os arquivos de restart são atômicos.

Lançamento: `slot26.sh` (classes HEAVY/MEDIUM/LIGHT, teto de 4 corridas, nunca sem guarda viva) e `priority26.sh`
(prioridade para diagnósticos curtos, mesmo teto; criado durante a rodada porque 55 jobs na fila disputavam cada
vaga).

**Qualificação da cadeia guarda → parada → restart** (`gk_test.sh`, N51 BDF2/MUSCL + RESTART, 120 s,
checkpoint a cada 10 s simulados): a corrida A foi morta pela guarda de teste (C: falso de 5500 MB, queda prevista
−1880 MB → **PREVENTIVE**) em 72,3 s; B retomou do `restart.dat` de 70,09 s. Contra a referência ininterrupta:
`monitor` (400 linhas), `conservation`, `front`, `riser_front` e `steps` (799 linhas cada) **idênticos bit a bit**;
`global_balance` idêntico exceto `Ml/Mg/P_residual_cum`, acumuladores que recomeçam em zero em cada execução, como
já registrado na R25. **PASS.**

### 1.4 Saída científica compacta (P−1.5) — PASS

Reutilizada a compactação sem perdas da R25, agora sistemática e verificada: `compact26.sh` comprime com gzip -6
todo CSV > 2 MB de uma corrida R26 **terminada** (nunca de rodadas anteriores; `monitor.csv` fica em texto). O
original só é removido depois que o fluxo descomprimido tem SHA-256 idêntico; o manifesto `COMPACTION.tsv` guarda os
hashes. Leitor `r26_io.py` (abre `.csv` ou `.csv.gz`, lê expoentes Fortran de 3 dígitos); teste de equivalência
`r26_io.py check` (decompressão completa contra o hash original): 0 divergências. Razão medida 3,6–4,1. Um formato
binário (8 B por real contra 25 caracteres) daria ganho equivalente, mas exigiria alterar todas as rotinas de escrita
do solver. Não foi implementado: o ganho do gzip já basta para o orçamento.

## 2. P0 — Baseline congelado de catenária — PASS

`validation/diagnostics/ss1_mesh_20261123/baselines/R25_CATENARY_BASELINE.json` (gerado por `p0_baseline.py`
a partir do `R24_SS1_BASELINE.json` e dos manifestos das corridas):

- **identidade:** HEAD `b2bbd69` (árvore limpa), equipamentos `52c2936`, main intocada `f3717dd`; binário
  `prims_f_r25_final` SHA-256 `5dc7636c…` (= r25b, reconstruído de `52c2936`: idêntico); flags do Makefile; toolchain
  (gfortran 13.3.0, OpenBLAS 0.3.26, numpy/mpmath);
- **geometria:** oleoduto 57,4 m a −2°, catenária Z = 9,886 m, X = 6,435 m, s_t = 12,5463 m, D = 52,54 mm (BBN 2010
  usa 52,50 mm: diferença documentada desde a R22), ε = 4,6·10⁻⁵ m;
- **EOS:** referência isotérmica de Burr; histórica barotrópica C_g = 343 m/s preservada como padrão;
- **contornos:** vazões mássicas constantes (mul = ρ_l0 j_l, mug = 1,2040309 j_g; condição padrão 1 atm/20 °C) e
  P_s constante; CRANFIELD e equipamentos concentrados desligados (extensões independentes);
- **estado inicial:** equilíbrio discreto calculado pelo solver ou fixture `U_ISO_N51_dp250`; **perturbação** =
  U₃·[1 + 0,01 exp(−((s − L_p)/(0,15 L_r))²)] (`main.f90:765–769`), bossa de momento na junção, inventários inalterados;
- **configurações:** histórica (R18 + R22 robusta), BBN isotérmica, Euler/Roe, Euler/MUSCL, BDF2/Roe + RESTART,
  BDF2/MUSCL + RESTART (períodos da R24 por malha), robustas R18–R25, FLUX/GAS, CRANFIELD, cada uma com corrida de
  referência (manifesto, SHA do código, hash do binário, deck, parâmetros efetivos);
- **auditoria dos critérios de ciclo-limite:**

| Rodadas | Delimitação do ciclo | "Estabelecido" | Limitação |
|---|---|---|---|
| R19 | formações consecutivas do selo | ΔT ≤ 0,5 %, Δdp ≤ 0,5 %, Δx ≤ 1 %, retorno de Poincaré ≤ 5·10⁻³; ≥ 5 consecutivos | só SS1/SS2 (exige selo) |
| R21–R24 | mínimos de P_b separados por > 40 s, após 250 s | não testado (média dos 4 últimos) | funde ciclos com T < 40 s (OSC/SS3) |
| R25 | mínimos de P_b na janela 600–1014 s | não testado | contraste de DOE apenas |
| **R26** | mínimos de P_b com proeminência ≥ 0,3 da amplitude e separação ≥ 0,4 T_FFT | ΔT ≤ 1 %, ΔA ≤ 2 %, ≥ 5 consecutivos | congelado antes da campanha (§ 6.1) |

**Reprodutibilidade:** a regressão final da R25 já reproduziu bit a bit o baseline R18 (N51, 130 s) e as opções
R13–R24 com `prims_f_r25_final`; nesta rodada o padrão do novo binário foi comparado bit a bit com o
`prims_f_r25_final` (§ 9). Evidências válidas de R15–R25 foram reaproveitadas, não repetidas.

## 3. P1 — Fechamento constitutivo em contracorrente inclinada

### 3.1 Referências e dados experimentais (P1.1) — BLOCKED com indisponibilidade comprovada

| Fonte | Situação nesta rodada | Uso |
|---|---|---|
| Ghiaasiaan, Taylor, Kamboj & Abdel-Khalik (1995), NSE 119(3):182–194, [doi:10.13182/NSE95-A24084](https://doi.org/10.13182/NSE95-A24084) | registro [OSTI 46152](https://www.osti.gov/biblio/46152) lido: só resumo, sem texto completo, sem número de relatório; texto ANS pago | faixa experimental (P1.4); **nenhum ponto de α extraído** |
| Ghiaasiaan et al. (1997), IJMF, [doi:10.1016/S0301-9322(97)00027-X](https://doi.org/10.1016/S0301-9322(97)00027-X) | página do editor recusou acesso automatizado (HTTP 403); sem versão aberta encontrada | nenhum |
| Correlação drift-flux para contracorrente **inclinada** (Hibiki/Ozaki e outras) | busca sem resultado; a correlação inclinada encontrada (Chem. Eng. Sci. 2020) é de escoamento ascendente cocorrente | nenhum |
| Chexal et al. (1992), Bhagwat & Ghajar (2014), Baliño, Burr & Nemoto (2010), Nemoto (2008, listagem), Montgomery (2002), Zuber & Findlay (1965), RELAP5/MOD3 vol. 4, Taitel et al. (1977), Maruyama & Burr (2020/21), Carraretto (2020), Malekzadeh et al. (2012), dissertação | PDFs locais (hashes nas evidências de R15–R25) | equações, domínios, casos |

Não há base experimental independente de fração de vazio em contracorrente inclinada acessível por fonte
legítima. Nada foi digitalizado ou inventado. A notas de 19/11 (`QUALIFICATION_COUNTERCURRENT_20261119.md`) já
registravam o mesmo para o texto completo de Ghiaasiaan (1995); a busca foi refeita e ampliada.

### 3.2 Auditoria do estado crítico 1071 (P1.2) — PASS

Fixture: célula 94 de `A14_C2_CPL_N51`, 64,494 s; ar–água, D = 52,54 mm, 16,85° da vertical, α = 0,4296,
j ≈ 0,445 m/s, u_l → 0 (reversão). Guarda 1071 e as variantes `CHEXAL_PUBLISHED`, `NEMOTO_PRINTED`, `NEMOTO_JF0`
intactas.

**Problema de recuperação.** Com α e densidades fixos, a recuperação conservativa é U₃ = ρ_l j_l + ρ_g j_g com
j_g = α[C₀(j_l + j_g) + V_gj], equivalente ao H(j) do enunciado. A curva de fechamento foi traçada em j_l com
**todas** as raízes internas j_g (malha densa + Brent), na referência independente `chexal_ref.py` (R15: igual ao
artigo em 4·10⁻¹⁶ e à listagem EPRI em 10⁻¹⁴), com |j_l| até 10⁻²⁰ em binary64 e até 10⁻²⁰⁰⁰ em 40 dígitos.

| Fechamento no estado 1071 | U₃ < 0,838 | 0,838 < U₃ < 0,954 | U₃ > 0,954 (kg m⁻² s⁻¹) |
|---|---|---|---|
| Chexal publicado (p. 262: contracorrente só vertical) | **nenhuma raiz** → recusa 1071 | 1 (cocorrente) | 1 |
| continuação EPRI-PCLV (sem guarda; não publicada) | 1 | **3** (uma dobra em |j_l| < 10⁻²⁰) | 1 |
| Bendiksen (BBN 2010) | 1 | 1 | 1 |

![Recuperação no estado 1071](../validation/diagnostics/ss1_mesh_20261123/evidence/r26/p1/fig/p1_recovery_fixture_1071.png)

**Origem da perda de invertibilidade (demonstrada).** No ramo contracorrente, o artigo define
C₃ = 2(C₁₀/2)^{B₂} (Eq. 3-35) com C₁₀ = 2 exp[(r/350000)^0,4] − 1,75 r^0,03 exp[…] + (D₁/D)^0,25 r^0,001
(Eq. 3-36), r = |Re_f|; no cocorrente, C₃ = max(0,5; 2e^{−r/60000}) (Eq. 3-34), igual a 2 em j_l = 0. O limite
r → 0⁺ do ramo contracorrente também é 2, mas pelos termos r^0,03 e r^0,001: a continuidade em j_l = 0 tem ordem
de Hölder 0,001. Valores em 40 dígitos (`p1/c3_limit.json`):

| \|Re_f\| | 10⁻¹⁰⁰⁰ | 10⁻³⁰⁰ | 10⁻¹⁰⁰ | 10⁻²⁰ | 10⁻¹⁰ | 1 | 10² | 10⁴ | 10⁵ |
|---|---|---|---|---|---|---|---|---|---|
| \|j_l\| (m/s) | 1,7·10⁻¹⁰⁰⁵ | 1,7·10⁻³⁰⁵ | 1,7·10⁻¹⁰⁵ | 1,7·10⁻²⁵ | 1,7·10⁻¹⁵ | 1,7·10⁻⁵ | 1,7·10⁻³ | 0,17 | 1,7 |
| C₃ (contracorrente) | 2,092 | 2,462 | 2,731 | 2,442 | 2,025 | 1,185 | 0,998 | 1,401 | 3,722 |

![C3 contracorrente](../validation/diagnostics/ss1_mesh_20261123/evidence/r26/p1/fig/p1_chexal_c3_limit.png)

Para qualquer |j_l| representável em binary64, C₃ do ramo contracorrente difere do valor cocorrente por até 37 %,
e não monotonamente: U₃(j_l) tem, na prática, um salto em j_l = 0. Consequência na **vertical publicada** (domínio
contracorrente do próprio artigo), α = 0,43: U₃(0) = 0,81974 e U₃(−10⁻³⁰⁰) = 1,00880; para U₃* = 0,91427 há **três
recuperações** verificadas em 40 dígitos (resíduos 10⁻³²–10⁻³⁶): j_l = +9,47·10⁻⁵, −1,28·10⁻¹⁹ e
−2,59·10⁻⁶⁰² m/s (esta última abaixo do menor binary64). Classificação:

- **erro de implementação:** excluído (duas referências independentes, R15 + R26);
- **falha de busca:** excluída (todas as raízes enumeradas em binary64 e em 40 dígitos);
- **limitação matemática da correlação publicada:** (i) contracorrente inclinada fora do domínio (p. 262) → sem
  raiz abaixo de U₃(reversão); (ii) mesmo na vertical, a Eq. 3-36 torna a recuperação **não única** numa faixa de
  U₃ logo acima da reversão. A recusa 1071 é a resposta correta do PRIMS-F.

### 3.3 Domínio de recuperação conservativa (P1.3) — PASS (delimitado)

**Mapa Chexal** (7 inclinações × 8 frações de vazio, `p1/maps/recovery_maps.json`): na política publicada há
raiz única (cocorrente) para U₃ ≥ U₃(reversão) e nenhuma abaixo, em toda inclinação > 0; na vertical, faixa de
três raízes de largura 12–14 % de U₃(reversão) para α = 0,05…0,75. A continuação PCLV tem a mesma faixa em todas
as inclinações.

![Faixa de raízes múltiplas](../validation/diagnostics/ss1_mesh_20261123/evidence/r26/p1/fig/p1_chexal_multiroot_band.png)

**Bendiksen (forma fechada).** Com F = |j|/√(gD), C₀ e V_gj constantes por ramo ⇒ H(j) linear por partes:

- derivada H' = ρ_l − α(ρ_l − ρ_g)C₀: raiz única em cada ramo se α < α_c = ρ_l/[(ρ_l − ρ_g)C₀];
  α_c = 0,835 (F > 3,5) e 0,835–0,954 (F < 3,5, conforme θ). Nesse limite a recuperação é singular, e a
  inconsistência com o limite monofásico de gás (u_g → j) também aparece ali;
- salto em F = 3,5 (j* = 2,513 m/s para D = 52,54 mm):
  ΔH = α(ρ_l − ρ_g)√(gD)[0,54 cos θ − 0,525(1 − sen θ)] ≥ 0 para todo θ ∈ [0°, 90°]. É uma **faixa de U₃ sem
  recuperação**, de largura até 163 α kg m⁻² s⁻¹ (θ = 45°), nula só na vertical;
- é contínuo em j_l = 0: depende só de j. A contracorrente local não cria nenhuma singularidade.

**Bhagwat (Azevedo et al. 2015):** domínio j_l ≥ 0, j_g ≥ 0, G > 0; com j_l < 0 o título x = ρ_g j_g/(ρ_l j_l + ρ_g j_g)
excede 1 e (1 − x)^1,5 não é real. É limitação da fórmula publicada; a implementação recusa (`CLOSURE_DOMAIN`).

**Variável de regime ou histórico.** Onde há raízes múltiplas (Chexal vertical, continuação PCLV), uma variável de
ramo com histórico escolheria uma raiz, mas nenhuma fonte define a lei física de transição entre ramos. Os ramos
HIGH/LOW da p. 268 tratam da dobra CCFL, não deste salto. Sem essa lei a escolha seria arbitrária: **não
implementada**; a recusa explícita é preservada.

### 3.4 Adimensionalização da contracorrente (P1.4) — PASS (domínio e limitações identificados)

Propriedades de Ghiaasiaan admitidas (ar–água, 160 kPa, 26 °C; os valores do artigo não estavam disponíveis).
Estados PRIMS-F = 243 780 amostras de células do riser em três corridas SS1 com Bendiksen (`D1_CONST`, `BCREF_E_N51`,
`T2_F_dt0.0625`).

| Grupo | Ghiaasiaan 1995 (D = 19 mm) | estado 1071 (D = 52,54 mm) | SS1 Bendiksen (riser) |
|---|---|---|---|
| Eo = gΔρD²/σ | 49 | 370 | 370 |
| D* = D/√(σ/gΔρ) | 7,0 | 19,2 | 19,2 |
| La = √(σ/gΔρ)/D (B&G) | 0,143 | 0,052 | 0,052 |
| ρ_g/ρ_l | 1,87·10⁻³ | 1,89·10⁻³ | 2,1–3,1·10⁻³ |
| j_l* | −0,23 a −0,023 | ≈ 9·10⁻⁹ (reversão) | > 0 sempre |
| j_g* | 0,005 a 0,150 | 0,027 | — |
| Fr_g | 0,12 a 3,47 | 0,62 | — |
| Re_l | 218 a 2177 | 4·10⁻⁴ | — |
| inclinação (da vertical) | 0, 8, 28, 45, 60° | 16,85° | 13,7–87,7° (células do riser) |
| estados com u_l < 0 | todos (contracorrente) | limite | **0 de 243 780** (u_l ≥ 0,24 m/s; α ≤ 0,26) |

Leituras:

1. A razão de densidades coincide, mas Eo difere ~7,5×. Em Eo ≈ 49 a tensão superficial ainda afeta a deriva de
   bolhas alongadas; em Eo ≈ 370 o regime é inercial. A mesma categoria de regime não garante a mesma relação
   α(j_l, j_g); a transferência quantitativa 19 → 52,5 mm **não é sustentada** sem dados.
2. A margem de inundação de Wallis (m = 1, C = 0,725, valor ilustrativo) cobre −0,50 a +0,14 no envelope de
   Ghiaasiaan; o estado 1071 está a −0,56, longe do CCFL. O CCFL restringe a admissibilidade, mas não determina o
   deslizamento nesse estado.
3. **Achado novo:** o ciclo SS1 do PRIMS-F com Bendiksen não visita contracorrente local no riser (u_l mínimo
   0,24 m/s; α máximo 0,26 nas amostras de campo). A contracorrente só aparece com Chexal, cuja V_gj é maior em α
   intermediário, e no esquema experimental do blowdown (filme descendente, Fig. 1e de BBN 2010, de Taitel 1986). O
   fechamento de contracorrente não é o gargalo do SS1 de referência; ele limita estados de α alto e baixa vazão.

### 3.5 Fechamento alternativo (P1.5) — PASS (domínio demonstrado com evidência nova; candidato B implementado opt-in)

| Candidato | Fonte | Invertibilidade | Continuidade em j_l = 0 | Dados de contracorrente inclinada | Decisão |
|---|---|---|---|---|---|
| A. Chexal publicado, domínio admissível | Chexal 1992 | única para U₃ ≥ U₃(rev.) (θ > 0); faixa tripla na vertical | salto prático (Hölder 0,001) | não (só vertical, p. 262) | **mantido** com a recusa 1071; domínio = cocorrente |
| B. drift-flux mecanística de bolha longa inclinada (Bendiksen, BBN 2010 Eqs. 32–36) | BBN 2010; código original (Nemoto 2008, Ap. B) | única se α < α_c **e** fora da faixa F = 3,5 na forma impressa; única para α < α_c com a transição LINEAR | contínua (depende só de j) | indireta (ciclos SS1 de BBN 2010); Bendiksen (1984) indisponível | **qualificado em \|F_j\| < 3,495 e α < α_c**; transição `LINEAR` implementada (opt-in), cruzamento de F = 3,5 **não qualificado** (ver abaixo) |
| C. dependente de regime (Chexal cocorrente + B em contracorrente + estratificado) | nenhuma | salto de U₃ em j_l = 0 = ρ_g α[(C₀ᴮ − C₀ᶜ) j + (V_gjᴮ − V_gjᶜ)] → lacuna ou sobreposição | descontínua | não | **rejeitado**: uma mistura não suportada por dados seria calibração |

**Implementação (B, opt-in).** `bendiksen_transition='LINEAR'` (padrão `'STEP'`, byte-idêntico) interpola C₀ e V_gj
linearmente em F ∈ (3,495; 3,505), como a rotina `CDUD_DRIFT` do código do modelo publicado. Dentro da faixa,
H' = ρ_l − α(ρ_l − ρ_g)[C₀ + f(θ)/0,01] com f(θ) = 0,525(1 − sen θ) − 0,54 cos θ ≤ 0, logo H' > 0 para α < α_c:
**a recuperação é única em todo j** (prova; teste: H estritamente crescente em 2000 pontos através da faixa, 4 θ ×
4 α). Derivadas exatas no Jacobiano: termo α sgn(j) w_u/(√(gD) ΔF)·[(C₀ʰ − C₀ˡ) j + (V_gjʰ − V_gjˡ)/w_u]·∂j/∂q;
recusa (`CLOSURE_DERIVATIVE`) só nas duas quinas, como no salto original. Teste `test_bendiksen_transition`:
**320 verificações PASS**. A largura ΔF = 0,01 é a do código dos autores; nenhum coeficiente foi alterado.

Verificações pedidas para o candidato B: dimensional (V_gj ∝ √(gD)); limite de líquido monofásico (α → 0:
u_g = C₀j + V_gj, velocidade de bolha finita); limite de gás (α → 1) **não** satisfeito (α_c < 1), restrição já
conhecida da forma de bolha longa, documentada no domínio de validade; reversão de líquido admitida (contínua);
reversão de gás (j < 0) usa o ramo F < 3,5 com |j|, sem dados; derivadas exatas (teste).

**Teste em transiente (caso T3C11, SS3 a 2,01 bar, j_g0 0,48, j_l0 0,28).** Com STEP a corrida pára em 96,6 s com a
célula de saída exatamente em F = 3,5000 (recusas BOUNDARY 3004 / CELL 1014): é a faixa sem raiz. Com LINEAR a corrida
**passa** desse instante, mas pára em 99,4 s (globalização do Newton esgotada, 18 retrocessos). A reprodução da
recuperação nos estados aceitos e tentativos (`m26l_t3c11_recovery.txt`) mostra que **nove células do riser (55–63)
estão ao mesmo tempo em F ∈ [3,498; 3,529]**. O blowdown de gás alto "empilha" o escoamento na transição, e várias
células ficam a menos de 0,001 da quina F = 3,505. Com LINEAR a raiz existe em todos esses estados. O que falha é o
Newton do passo implícito, que alterna entre as quinas de uma faixa 100× mais íngreme que os ramos. Com STEP não há
raiz. O cruzamento sustentado de F = 3,5 fica, portanto, **fora do domínio qualificado** nas duas formas. Alargar a
faixa seria alterar um coeficiente sem fonte, o que esta rodada proíbe.

**Hiperbolicidade (nova, 40 dígitos, `p1/hyperbolicity.json`).** Sistema conservativo completo (U₁, U₂, U₃; EOS do
líquido linear C_l = 1498 m/s, gás isotérmico), Jacobiano do fluxo por diferenças centrais de 4ª ordem, autovalores
3×3, θ ∈ {10, 45, 75}°, α ∈ {0,05; 0,2; 0,4; 0,6; 0,8}, F ∈ {3,30; 3,497; 3,500; 3,503; 3,70}:

| Resultado | STEP | LINEAR |
|---|---|---|
| estados com recuperação | 60 de 75 | 75 de 75 |
| autovalores reais (hiperbólico) | 60 de 60 | 75 de 75 |
| F = 3,500 | **sem recuperação** a 2·10⁻¹² de U₃ (15 de 15) | recuperação única |
| velocidades acústicas dentro da faixa | — | reduzidas: α = 0,8, θ = 75°: ±5–6 m/s contra ±82–85 m/s fora; θ = 10°, α = 0,05: −56,6/+61,5 contra −70,2/+75,2 |
| onda de vazio | ≈ u_g | ≈ u_g (inalterada) |

A transição LINEAR é hiperbólica e invertível, mas dentro da faixa de 0,007 m/s em j a derivada íngreme dos
coeficientes reduz as velocidades acústicas da mistura em até ~15×. É um efeito local da regularização do código
original, sem dado físico que o sustente, e fica registrado no domínio de validade. Fora da faixa os autovalores
coincidem com os do STEP.

### 3.6 Influência sobre o SS1 (P1.6) — EXPLORATORY (influência quantificada, sem calibração)

Mesmo deck (caso 2, EOS isotérmica, N51, Euler/Roe, Δt 0,0625, equilíbrio discreto de **cada** fechamento + a mesma
perturbação de momento), opções sem rastreamento da cabeça (`riser_front='OFF'`, porque HEAD só existe para Bendiksen).
Ciclos após 150 s, critério da R19:

| Fechamento do riser | corrida | T (s) | A (bar) | P_b,mín (bar) | x_máx (m) | líquido perdido no riser | expelido (kg/ciclo) | formação / produção / penetração+blowdown (s) |
|---|---|---|---|---|---|---|---|---|
| Bendiksen (BBN 2010, eqs. 32–36) | `P16N_BEN_X` (800 s, 4 ciclos, 3 estabelecidos) | 75,94 | 0,200 | 2,857 | 2,61 | 0,191 | 8,31 | 16,0 / 40,4 / 19,5 |
| Bhagwat (domínio publicado j_l, j_g ≥ 0) | `P16N_BHAGWAT_X` (800 s, 4 ciclos, 3 estabelecidos) | 80,88 | 0,213 | 2,845 | 2,78 | 0,204 | 8,88 | 17,0 / 43,1 / 20,8 |
| Chexal (C3 publicado) | `P16N_CHEXAL` | — | — | — | — | — | — | parada 6000/1071 em 108,8 s |
| referência BCREF (Bendiksen + HEAD, R23) | `BCREF_E_N51` | 77,19 | 0,204 | — | — | — | — | — |
| experimento caso 2 (BBN 2010, Tabela 3) | — | 85,6 | 0,51 | — | — | ≈ 0,47 | — | — |

Ciclos idênticos em período (desvio-padrão 0) e amplitude (≤ 10⁻⁴ bar), pelo travamento de fase descrito no § 5.1.
Os 400 s iniciais (`P16N_BEN`, `P16N_BHAGWAT`) e as extensões (restart bit a bit em 400 s) dão o mesmo ciclo.

- O SS1 de referência é **cocorrente no riser** com os três fechamentos que completam o ciclo: u_l mínimo
  0,25–0,26 m/s e α máximo 0,26–0,27 nas amostras de campo. Bhagwat permanece no seu domínio publicado
  (j_l ≥ 0, j_g ≥ 0) e completa o ciclo.
- Chexal não completa o primeiro ciclo. Em 108,82 s o Newton para por globalização (6000) após 18 retrocessos, e
  todas as propostas recusadas trazem a recusa 1071 (contracorrente inclinada, § 3.2) na célula 95, a 8ª a partir do
  topo do riser. O instante é o fim da produção: j_l no topo cai a 0,031 m/s, α na base vale 0,011 (selo quase
  formado) e P_b sobe. É a mesma família de raízes múltiplas ou ausentes do § 3.3. **CONSTITUTIVE_LIMIT**: não é falha numérica e não é
  estabilidade.
- A troca de fechamento (Bendiksen → Bhagwat) muda o período em **+4,94 s (+6,5 %)**, a amplitude em +6,5 % e o
  líquido expelido por ciclo em +6,8 %. Cada fase do ciclo alonga-se na mesma proporção (+1,0 / +2,6 / +1,3 s). As duas
  corridas usam a mesma discretização (Euler/Roe N51, Δt 0,0625), cujo erro temporal no período é ≈ 0,9 s (§ 5.1:
  Euler 78,00 s contra o limite 78,88 s). Esse erro é comum às duas corridas e cancela em boa parte na diferença. A
  diferença constitutiva fica ≈ 70 vezes acima da incerteza numérica convergida (± 0,07 s, § 5.3), então
  a **incerteza constitutiva domina** a previsão do período. O fechamento não foi
  escolhido pela proximidade de 85,6 s nem de 0,51 bar: nenhum deles reproduz a amplitude (o riser perde 19–20 % do
  líquido por ciclo, contra ≈ 47 % no experimento).
- Não há fechamento qualificado para contracorrente inclinada com dados (§ 3.1). A transição LINEAR (§ 3.5) não
  altera o ciclo SS1 do caso 2: F_j < 3,495 em todo o ciclo. As corridas `qBL_STEP` e `qBL_LIN` (200 s) são bit a
  bit idênticas (monitor, campos, conservação, junção, livro-razão, restart e passos, exceto os tempos de CPU), e a
  regressão final repete a identidade com o binário final (§ 9).

## 4. P2 — Robustez numérica

### 4.1 GAS/ACOUSTIC e status 3625 (P2.1) — PASS (positividade) / FAIL (precisão do GAS, erro O(Δs))

**Derivação: positividade do balanço conjunto das faces.** Balanço de gás de uma célula i (U₂ = αρ_g por unidade de
volume, largura Δs_i, faces possivelmente móveis com velocidade w, sem fonte de massa de gás no modelo de Burr):

  Δs_iⁿ⁺¹U₂,ᵢⁿ⁺¹ = Δs_iⁿU₂,ᵢⁿ − Δt Σ_f σ_{i,f} G_fⁿ⁺¹,   G_f = fluxo numérico de U₂(u_g − w_f),

com GCL Δs_iⁿ⁺¹ − Δs_iⁿ = Δt Σ_f σ_{i,f} w_f. O limitador do PRIMS-F (`module_simulate_pipe_riser.f90:2608–2620`)
usa F₂ = F_up + ψ(F_Roe − F_up), com F_up o fluxo de gás a montante e ψ ∈ [0,1] escolhido para que
**F₂ ≤ β U₂,L** (fluxo para a direita) e **F₂ ≥ −β U₂,R**, com U₂ do **iterado n+1**. Separando, em cada célula, as
faces de saída (fluxo saindo de i) das de entrada:

  U₂,ᵢⁿ⁺¹ (Δs_iⁿ⁺¹ + Δt Σ_{saída} β_f) ≥ Δs_iⁿU₂,ᵢⁿ + Δt Σ_{entrada}|G_f| ≥ 0.

Logo, em Euler implícito, **a positividade vale para qualquer β ≥ 0 e qualquer Δt**, desde que Δs_iⁿ⁺¹ > 0 (sub-
células da frente com largura positiva, garantida pelo remapeamento conservativo da R17). O β não decide a
positividade; decide a **consistência da velocidade de transporte da fase evanescente**. Numa célula sem entrada de
gás com a cota ativa, U₂ⁿ⁺¹ = U₂ⁿ/(1 + Δt Σβ/Δs): a taxa de drenagem é β/Δs. O transporte físico exige
G_g = U₂(u_g − w) + o(U₂), isto é, β = O(|u_g − w|):

- `WAVE` (padrão): β = max(|λ|_onda, |u_g,L|, |u_g,R|) ≈ velocidade acústica da mistura ≫ u_g: o fluxo de Roe pode
  extrair gás a velocidade de onda, que nada tem a ver com o transporte do gás. A drenagem por passo chega a
  ≈ 1/380 na fixture da R24 (10²¹ a cada 0,5 s), e é a origem da família 3625/9625;
- `GAS`: β = max(|u_g,L|, |u_g,R|). Ainda contém o fluxo a montante (|F_up| ≤ |u_g,L|U₂,L, matriz M preservada) e
  uma cota ativa nunca transporta gás mais depressa que o próprio gás: consistente em O(1). O excesso possível é a
  razão das velocidades de gás das duas faces, não c/u_g.

Distinção pedida: a velocidade **física** de transporte do gás é u_g (u_g − w em ALE). A velocidade
**característica** do sistema de Roe (λ ≈ u ± c) governa a dissipação. A cota de positividade de uma fase
evanescente tem de usar a primeira. A consistência de face F(U,U) = G(U) vale para o limitador: com estados iguais,
F_Roe = F_up = G e F₂ = G.

**Histórico BDF2.** Com passo variável (ω = Δtₙ/Δtₙ₋₁):

  (1+2ω)/(1+ω) U₂ⁿ⁺¹ = (1+ω)U₂ⁿ − ω²/(1+ω) U₂ⁿ⁻¹ − Δt ΔG/Δs.

O mesmo argumento dá U₂ⁿ⁺¹ ≥ 0 se o termo de histórico for não negativo, ou seja, U₂ⁿ⁻¹ ≤ [(1+ω)/ω]² U₂ⁿ (passo
constante: U₂ⁿ⁻¹ ≤ 4U₂ⁿ). Numa fase que se esvazia mais que 4× num passo, o BDF2 **não** preserva a positividade
para nenhum β. É exatamente a regra `bdf2_admissibility='HISTORY'` (retorno a Euler quando a extrapolação de
histórico não é positiva), e `bdf2_remap_history='RESTART'` (R23) reinicia o histórico nos remapeamentos da frente,
onde a condição falharia por construção.

**Precisão medida: GAS × WAVE na mesma discretização (novo).** `analysis/limiter_stats.json`, a partir do registro
por passo `gas_flux_limiter.csv`:

| Corrida (650–800 s, caso 2) | passos com cota ativa | faces limitadas por passo (média / máx.) | estado da face mais limitada | massa de gás desviada do fluxo de Roe |
|---|---|---|---|---|
| WAVE, Euler/Roe N51 (`BCREF_E_N51`) | 16 % | 0,16 / 1 | 100 % evanescente (U₂ < 10⁻⁸ kg/m³) | 2,4·10⁻¹¹ kg |
| WAVE, BDF2/MUSCL N51 (`P3T_M51_dt0625`) | 12 % | 0,12 / 1 | 100 % evanescente | 5,9·10⁻²⁰ kg |
| **GAS** + `EXACT`, Euler/Roe N51 (`G26X_E_N51`) | **100 %** | **32,8 / 82** (de 103 faces) | **49 % bifásica** (U₂ ≥ 0,1 kg/m³, α ≳ 0,04); 49 % evanescente | **0,92 kg** (≈ 4,9 × o gás injetado em 650 s) |

- Com `WAVE` a cota é uma salvaguarda pura: atua numa só face evanescente, e o erro introduzido é da ordem da
  própria escala gasosa (10⁻¹¹–10⁻²⁰ kg).
- Com `GAS` a cota substitui o fluxo de Roe pelo fluxo a montante em ≈ 1/3 das faces, inclusive em regiões bifásicas,
  onde o fluxo de Roe excede u_g U₂ só pela dissipação numérica (já no equilíbrio inicial: 44 faces no passo 1). O
  fluxo continua consistente (F(U,U) = G(U)), mas o erro **não é proporcional à escala gasosa**: é O(Δs) em todo o
  domínio bifásico.
- Efeito no ciclo, mesma discretização (Euler/Roe N51, Δt 0,0625): T **78,48 s com GAS contra 77,19 s com WAVE
  (+1,29 s, +1,7 %)**, A 0,208 contra 0,204 bar, x_máx 2,72 contra 2,68 m. É 20 vezes a incerteza numérica do
  período convergido (§ 5.3).
- Custo: 548 passos rejeitados contra 1, ω ≠ 1 em 18 % dos passos, CPU 2,15 contra 1,61 s por segundo simulado
  (+33 %). O chaveamento
  ativo/inativo em ≈ 33 faces por passo torna o resíduo não suave para o Newton.
- **Refinamento com GAS (pares GAS × WAVE do mesmo deck, Euler/Roe, Δt 0,0625):**

| N | GAS | WAVE | GAS − WAVE | faces limitadas por passo | massa desviada | CPU GAS / WAVE |
|---|---|---|---|---|---|---|
| 51 (`BCREF_E_N51`) | 78,467 s | 77,187 s | **+1,28 s** | 33 | 0,92 kg | 2,1× (Jacobiano padrão: 3,44 contra 1,61 s de CPU por s simulado); 1,3× com `EXACT` |
| 101 (`S_E_N101`, R22) | 78,288 s | 77,600 s | **+0,69 s** | 84 | 0,87 kg | 2,2× |
| 201 (`S_E_N201`, R23) | 78,342 s (±0,23, não estabelecido em 650 s) | 77,860 s | **+0,48 ± 0,23 s** | 165 | 0,91 kg | 3,1× |

  - A diferença cai aproximadamente pela metade a cada refinamento, e as duas sequências se aproximam pelos dois
    lados. O número de faces limitadas cresce com N, mas a massa desviada fica constante: a correção por face é
    O(Δs).
  - **O GAS é consistente e o seu erro é de primeira ordem em Δs**: some com o refinamento, mas a 2–3× o custo do
    WAVE. Em N51 o erro do período é 1,7 %.

**Conclusão P2.1:**

- **PASS** na positividade: derivação acima, válida para qualquer β e consistente com a regra HISTORY do BDF2.
- **FAIL** na precisão do `GAS` como opção geral em malha grossa. O erro é consistente (O(Δs)), mas não é
  proporcional à escala gasosa.

Domínio delimitado: `WAVE` continua sendo a referência das campanhas, e o `GAS` fica como opção de robustez para
casos em que a drenagem acústica leva à família 3625/1625. O resultado obtido com GAS precisa de verificação de malha
própria. Uma cota "GAS só em faces evanescentes" (β = |u_g| quando U₂ → 0, e WAVE nas demais) atenderia às duas
exigências pela derivação acima. Não foi implementada nesta rodada e fica como próximo passo.

**Operação fatal 1625 — isolada (fecha a pendência NOT_VERIFIED da R25).** Fixture R23 `P11V_FEE_SGR` (restart em
66,5668 s, limite WAVE, morte 9625 = 8000 + 1625), três cópias de diagnóstico dos fontes (worktree intocada):

1. `DIAG1625` (todas as atribuições de 1625): só as linhas 1324, 1618 e 1965 imprimem. São os **valores iniciais
   padrão** de `t1_face` → `t1s_liquid_left` → `t1s_solve2`. A falha é o retorno com o padrão intacto na linha 1969: o
   primeiro `t1s_res` do Newton interno devolve código ≠ 0;
2. `DIAG1625B`: `t1s_res` falha na **etapa 3** (`t1s_curvez`, curva cinemática do riser de U_M até α = 0) com código
   **31** = 30 + 1, ou seja `point_state` → `DFduj` status 1, num estado U_M com **U₂ = 4,5·10⁻²⁹³** (α ≈ 10⁻²⁸⁸);
3. `DIAG1625C`: o fluxo inicial em U_M e o estágio k1 do RK4 passam. O retorno de `DFduj` é o de **domínio com α = 0
   exatamente** (u_g = 0 pela convenção de fase ausente). Como a recuperação só devolve α = 0 para **U₂ = 0
   exatamente** (`module_find.f90:71`), o estado intermediário de um estágio k2–k4, reconstruído como
   (1 − α)ρ_l(p), α p/C_g², U₃ com α = z² ≈ 10⁻²⁸⁸, **perdeu a massa de gás por representabilidade**.

Cadeia completa: drenagem acústica (WAVE) do gás da base → α ≈ 10⁻²⁸⁸ → curva cinemática avaliada num estado cuja massa
de gás deixa de ser representável → `DFduj` recusa α ≤ 0 → 31 → 1625 → 9625. Não há erro de lógica no solver: a recusa
protege o domínio bifásico. A causa de fundo é a drenagem numérica, removida pelo limite `GAS`.

**Fontes, junção e contornos.** O modelo de Burr não tem fonte de massa de gás (só gravidade/atrito no momento):
nada a acrescentar ao balanço. Na entrada o gás é prescrito (ṁ_g > 0, só entrada). Na saída o fluxo é a montante
(célula de saída) ou, com `RESERVOIR`, entra com α do reservatório. A face da junção é resolvida pelos solvers
T1/H4/H7, e o fluxo de gás da junção também passa pela cota. A falha 3625 da R24 era exatamente a base do riser
drenada por β = c_l nessa face.

### 4.2 RESERVOIR/3621 (P2.2) — BLOCKED com bloqueio específico demonstrado

**Reprodução com o binário atual** (`prims_f_r26a`, padrão byte-idêntico; fixtures da R22: estacionário barotrópico
N51 `U_BEN_N51_dp250`, P_s elevada no instante 0):

| Corrida | P_s | Saída | Resultado |
|---|---|---|---|
| `X26_P218000` | 2,18 bar | padrão | NEWTON_GLOBALIZATION_FAILURE em **1,359 s**; as 2285 propostas recusadas têm o mesmo status **3621** na face 53 (junção), estágio FACE (R22: 1,359 s, idêntico) |
| `X26_BE_a05` | 2,28 bar | `RESERVOIR`, α_res = 0,05 | refluxo aceito na saída e parada em **0,670 s** com 3621 na junção (2264 propostas; R22: 0,670 s, idêntico) |

**Anatomia (novo).** 3621 = 2000 + 1621: falha de face com o código 1621 do solver da junção, "configuração de ondas
violada", **sem retorno a outra configuração**, por projeto. No último estado aceito (1,359 s):

- riser junto à junção em **contracorrente com j < 0**: u_l = −0,075 a −0,113 m/s (líquido descendo), u_g = +0,32 a
  +0,36 m/s, α = 0,004–0,046. O fechamento Bendiksen recupera esses estados sem dificuldade (contínuo em j_l = 0);
- junção na configuração 7 (H7: frente de acumulação no oleoduto, fluxo de gás nulo) com **F₁ = −88 → −73 kg m⁻² s⁻¹**:
  o líquido atravessa a junção do riser para o oleoduto;
- registro característico de **todas as 2285 recusas** (`PRIMS_SEAL_WAVE_OUT`, corrida `X26W_P218000`): configuração
  H7 em 100 %, e a **única** desigualdade violada é a de Lax da frente de acumulação, **λ₂(U_L1) > s**. Com o
  líquido drenando de volta, a frente sobe o oleoduto a s ≈ −6,2 m/s, e a onda de vazio do estado estratificado a
  montante (α = 0,08–0,10) corre ainda mais depressa para montante: λ₂ − s entre −0,85 e 0 m/s. As demais condições
  (λ₁ < 0 no oleoduto; λ₂, λ₃ > 0 no riser) são satisfeitas. É o mesmo tipo de perda de admissibilidade da frente
  documentado na R14; o refluxo exigiria uma frente que se abre (leque de expansão) no lugar do choque de
  acumulação.

Leitura: as configurações T1/H4/H7 descrevem líquido escoando do oleoduto para o riser (selo, penetração, frente de
acumulação como choque admissível). Com refluxo de líquido pela junção, a frente de acumulação recua para montante
mais devagar do que a onda de vazio do estado estratificado. Ela deixa de ser um choque de Lax, e a solução correta
passaria a conter uma estrutura de expansão que nenhuma configuração descreve. O refluxo é **físico** (aumentar P_s
empurra a coluna de volta, sob gravidade), não é artefato numérico nem limitação constitutiva: o fechamento recupera
os estados contracorrentes do riser. O que falta é uma **configuração de junção** que o PRIMS-F não tem, e a recusa
3621 é a resposta correta do contrato atual. Implementá-la é uma extensão do solver de junção (nova família de ondas,
raízes e admissibilidade), fora do escopo desta rodada.

**Domínio:** nos ciclos SS1 de referência, a junção nunca vê refluxo: u_l ≥ 0,24 m/s em 243 780 amostras do riser
(§ 3.4) e j_l na saída sempre positivo (R22 § 5). Saída → refluxo está qualificada (R22: Euler, BDF2, MUSCL,
conservação por passo ≤ 10⁻¹³ kg); refluxo → saída e o refluxo pela junção ficam fora do domínio declarado.

### 4.3 Jacobianos em alta precisão (P2.3) — PASS (MUSCL quádrupla, Jacobiano do limitador) / NOT_VERIFIED (U₃ da célula 64)

**MUSCL (pentadiagonal) em precisão quádrupla — PASS (novo).** Binário `prims_f_r26_quad` (fontes atuais,
`wp = real128`, LAPACK quádruplo da R21; SHA-256 `e21767e4…`), estado exato da R21 (`ev_state_quad.u`: palavra alta
+ baixa de U₁ somadas, células 66–102 cheias de líquido com gás evanescente), deck `EVQ2_MUSCL` (VanLeer),
h_rel = 10⁻¹², colunas de gás h = 10⁻⁶ U₂. As **306 colunas** concluídas (na R21 a auditoria parou em 80):

| Região | U₁ | U₂ | U₃ | primeira ordem (R21), mesmo estado |
|---|---|---|---|---|
| riser 66–102 (líquido, gás evanescente) | 2,6·10⁻²² | 3,8·10⁻¹³ | 1,0·10⁻²⁰ | 2,6·10⁻²² / 5,3·10⁻¹³ / 2,8·10⁻²² |
| oleoduto e base do riser 1–65 | 2,0·10⁻² | 5,1·10⁻⁵ | 6,8·10⁻⁴ | 2,0·10⁻² / 6,4·10⁻⁵ / 6,8·10⁻⁴ |

Máxima diferença relativa Jacobiano montado × diferenças finitas quádruplas, por coluna. No riser o Jacobiano
MUSCL é exato até o arredondamento quádruplo. No oleoduto os desvios do MUSCL **coincidem coluna a coluna** com os de
primeira ordem (nenhuma coluna desvia mais de 10× a correspondente de primeira ordem). A limitação é da referência
(tolerâncias fixas dos solves internos do fechamento estratificado, `tol = 1e-12`, `tola = 1e-13`, R21 § 3.5), não
do esquema MUSCL. A pendência "MUSCL em quádrupla" das R21–R25 fica fechada.

**Coluna U₃ da célula 64 — NOT_VERIFIED (sem evidência nova).** A célula é a da frente do riser, e a referência
quádrupla exige ler o restart binário (com as frentes) no binário quádruplo, o que não existe. A R22 já mostrou que o
patamar ~7·10⁻⁶ fica abaixo da estimativa de erro da própria referência e que a coluna concorda em 7·10⁻⁸ no passo
resolvido: nenhum defeito demonstrado.

**Cota GAS e Jacobiano do limitador (achado novo).** No modo padrão, o Jacobiano da linha de gás do fluxo limitado é
ψ·(linha de Roe) + (1 − ψ)·(linha a montante), **sem ∂ψ/∂U** (`module_simulate_pipe_riser.f90:994–999`). A derivada
exata da cota ativa (β U₂ com o gradiente de β quando o argumento é a velocidade do gás, caso típico do `GAS`) só
entra com `gas_flux_jacobian='EXACT'` (R23, verificado em quádrupla a 1,4·10⁻¹⁴). Com `GAS` a cota fica ativa muito
mais vezes que com `WAVE`, e o Newton passa a usar um Jacobiano inexato. É uma explicação plausível do custo 2× e
das 1105 rejeições da R24.

**Teste (mesma solução, T = 78,467 contra 78,477 s):**

| Corrida | passos | rejeições | iterações de Newton | CPU |
|---|---|---|---|---|
| `G26_E_N51`, Jacobiano padrão | 17 781 | 684 | 130 922 | 2235 s |
| `G26X_E_N51`, `EXACT` | 11 948 | 548 | 46 552 | 1399 s |

**Confirmado:** o Jacobiano sem ∂ψ/∂U responde pela maior parte do custo do GAS (−64 % de iterações e −37 % de CPU
com o exato). As rejeições que sobram vêm do chaveamento da cota em ≈ 33 faces por passo. O padrão do solver
(`WAVE`) não é afetado, porque lá a cota quase nunca está ativa.

**Transição Bendiksen LINEAR:** derivadas exatas dentro da faixa, verificadas contra diferenças centrais (2·10⁻⁶)
no teste `test_bendiksen_transition`; quinas recusadas.

### 4.4 Qualificação integrada (P2.4) — PASS no domínio / FAIL na formação do selo com refluxo

| Fixture | Evidência | Situação |
|---|---|---|
| equilíbrio hidrostático, saída hidrostática | `test_hydrostatic_outlet`, `test_steady` (suíte 41/41) | PASS |
| escoamento estacionário discreto (Newton Δt = ∞) | 97 estacionários do mapa linear (resíduo ≤ 10⁻¹¹) | PASS |
| fase evanescente | `test_junction_vanishing_gas`, `test_gas_flux_limiter(_jacobian)`, `test_structured_gas_row`; quádrupla MUSCL (U₂ em 3,8·10⁻¹³) | PASS |
| formação/desaparecimento do selo | `test_junction_seal`, `test_front_subcell`; ciclos SS1 (≥ 5 estabelecidos) | PASS no domínio; **falha 1623 na formação do selo em vazões baixas** (T3C04, T4C09; insensível a Δt, BDF2 e GAS) |
| cruzamento/recessão/saída da frente | `test_front_subcell`, `riser_head_exit='REMAP'` (R22/R23), ciclos R26 | PASS |
| refluxo | saída → refluxo PASS (R22, reproduzido); refluxo pela junção BLOCKED (3621, § 4.2) | parcial |
| mudança de regime (Fr_j, fechamento) | `test_bendiksen_transition`; casos do mapa | PASS com LINEAR; STEP recusa na faixa |
| rejeição de passo | propostas recusadas e retrocessos em todas as corridas; Newton com globalização | PASS |
| restart | guarda → parada → restart bit a bit (§ 1.3); R25: Euler/BDF2 através de um ciclo | PASS |
| conservação das três componentes | `global_balance` por passo nas 46 corridas R26 terminadas: mediana do máximo \|Δm\| de 4·10⁻¹² kg (líquido) e 5·10⁻¹⁴ kg (gás); pior caso 4,2·10⁻⁶ kg no T3C14 (1200 s, ≈ 2,1 t de líquido escoado: 2·10⁻⁹ relativo, escala da tolerância do Newton); `test_accepted_conservation`; momento: resíduo total ≤ 3·10⁻⁷ Pa (atribuição por segmento nos eventos de frente, § 6.5) | PASS |

## 5. P3 — Convergência espaço–tempo

**Configuração.** Caso 2 (BBN 2010), EOS isotérmica de Burr, contornos constantes, Bendiksen. Conjunto robusto das
corridas de convergência da R24: SUBCELL + HEAD + LIMITED + REMAP + STRUCTURED + NO_JUMP + ROBUST, limite de positividade
padrão `WAVE`. Cada corrida simula 650 s a partir do equilíbrio discreto do solver com a perturbação padrão.

**Métrica (`r26_conv.py`).** Os ciclos são delimitados pelas selagens, como na R19, e as grandezas são médias dos
ciclos após 250 s. "Estabelecido" usa as tolerâncias da R19 (ΔT ≤ 0,5 %, ΔA ≤ 0,5 %, Δx ≤ 1 %); todas as corridas
abaixo têm ≥ 4 ciclos estabelecidos. A métrica reproduz a R24: N201 BDF2/MUSCL com Δt 0,0625 dá 78,744 s nas duas
rodadas. Em N101 ela dá 78,747 s, contra 78,729 s pelos mínimos de P_b da R24: a delimitação do ciclo pesa 0,02 s.

### 5.1 Refinamento temporal (P3.1)

Período T (s). Os números em itálico vêm da R23/R24 (mesma configuração, mesma métrica); "—" indica não executado.

| Δt (s) | BDF2/MUSCL N51 | BDF2/MUSCL N101 | BDF2/MUSCL N201 | Euler/MUSCL N51 | BDF2/Roe N101 | BDF2/Roe N201 |
|---|---|---|---|---|---|---|
| 0,125 | 78,498 | 78,577 | — | — | 78,061 | — |
| 0,0625 | 78,750 | *78,747* | *78,744* | 78,000 | — | *78,488* |
| 0,03125 | 78,844 | 78,865 | 78,841 | 78,437 | BLOCKED¹ | — |
| 0,015625 | 78,850 | — | — | 78,642² | — | — |

¹ Classe HEAVY nunca admitida: depois do crescimento do pagefile no incidente das 12:52, o orçamento da guarda ficou
em 746–834 MB, abaixo dos 1024 MB exigidos. ² Corrida morta pela emergência e retomada de 580,5 s; série costurada
(`STITCH.txt`).

A tabela do BDF2/MUSCL N51 com as demais grandezas (média dos ciclos estabelecidos):

| Δt | T (s) | A (bar) | P_b mín / máx (bar) | x_máx (m) | perdido no riser | expelido (kg) | formação / produção (s) |
|---|---|---|---|---|---|---|---|
| 0,125 | 78,498 | 0,2114 | 2,8500 / 3,0613 | 2,869 | 0,1971 | 8,843 | 14,08 / 44,56 |
| 0,0625 | 78,750 | 0,2122 | 2,8492 / 3,0614 | 2,885 | 0,1978 | 8,897 | 14,06 / 44,75 |
| 0,03125 | 78,844 | 0,2125 | 2,8489 / 3,0615 | 2,891 | 0,1981 | 8,910 | 14,05 / 44,86 |
| 0,015625 | 78,850 | 0,2126 | 2,8489 / 3,0615 | 2,892 | 0,1981 | 8,912 | 14,05 / 44,86 |

**Travamento de fase ao relógio dos passos (achado novo).** Com Δt fixo, o ciclo-limite discreto é periódico num
número inteiro de passos: 78,750 s = 1260 × 0,0625 e 78,84375 s = 2523 × 0,03125, com desvio-padrão ciclo a ciclo
**exatamente zero**. O período da solução discreta varia em degraus de Δt, como uma escada, e uma média sobre mais
ciclos não reduz esse erro. A resolução do período em cada nível é ±Δt/2, e qualquer ordem observada carrega essa
incerteza.

**Ordem temporal.** No BDF2/MUSCL N51 as diferenças sucessivas são 0,252, 0,094 e 0,006 s:

- a ordem aparente dos três níveis mais grossos é p = log₂(0,252/0,094) = **1,42**;
- o último par (0,006 s) fica abaixo da resolução do relógio (Δt/2 = 0,016 s), então não entra na estimativa de
  ordem.

A ordem fica abaixo de 2 pelo mecanismo registrado nos contadores do solver (`analysis/p3_stats.json`):

- cada cruzamento de célula pela frente reinicia o histórico (`bdf2_remap_history='RESTART'`) e dá um passo de Euler;
- os reinícios por evento são 400 (N51), 792 (N101) e 1562 (N201) em 650 s, todos independentes de Δt;
- somados às recusas de dissipação, positividade e falha, dão a fração de passos de primeira ordem: 9,1 / 4,2 /
  2,0 / 1,0 % no N51 (Δt 0,125 → 0,015625) e 4,3 / 9,3 % no N101/N201 com Δt 0,03125.

O erro local de primeira ordem nesses passos domina nos níveis grossos. A fração cai com Δt, porque o número de
eventos é fixo, e a ordem aparente sobe ao refinar. A razão entre passos fica em ω ∈ [0,0039; 1,2]; ω ≠ 1 em 0,1–2,7 %
dos passos (28,6 % no Roe N101 com Δt 0,125). As rejeições somam 1–21 no MUSCL e 371 no Roe N101 com Δt 0,125.

**Euler × BDF2 na mesma discretização espacial (MUSCL N51).**

- Euler dá 78,000 e 78,437 s. A diferença de 0,437 s é coerente com a primeira ordem.
- A extrapolação de ordem 1 dá 78,874 s, dentro do intervalo do BDF2 ([78,81; 78,95] s).
- Os dois integradores convergem para o mesmo período: é uma verificação independente da integração temporal.
- Com Δt 0,015625 o Euler dá 78,642 s. As diferenças, 0,437 e 0,205 s, dão ordem aparente **1,09**, o que confirma
  a primeira ordem. A extrapolação fica em 78,82–78,85 s, dentro do intervalo do BDF2.

**N101 (três níveis).** Os valores são 78,577 / 78,747 / 78,865 s, e as diferenças 0,170 e 0,118 dariam ordem
aparente 0,53. Mas o nível grosso não está travado (desvio-padrão 0,079 s) e tem resolução ±Δt/2 = ±0,06 s, e com essa
incerteza a ordem fica entre −0,1 e 1,0. **A ordem temporal em N101 não é determinável** com esses níveis; Δt 0,015625
em N101 não foi executado. A diferença 0,0625 → 0,03125 é maior em N101 (0,118 s) que em N51 (0,094) e N201 (0,097).
Isso é coerente com a fração maior de passos de primeira ordem nas malhas finas.

**Erro temporal estimado** no nível Δt = 0,03125, BDF2/MUSCL. Com p = 1,42 (N51), Richardson dá o erro remanescente:

- 0,056 s em N51, contra 0,006 s medidos para Δt/2;
- 0,071 s em N101;
- 0,058 s em N201.

O limite conservador **u_t = 0,07 s** toma o maior desses valores. Isso não é um GCI
formal: a hipótese assintótica é violada pela escada de Δt e pela fração variável de passos de primeira ordem. As
demais grandezas variam menos que o período: A 0,05 %, P_b,mín 0,001 bar, x_máx 0,001 m e o líquido expelido 0,02 %
entre Δt 0,03125 e 0,015625.

### 5.2 Refinamento espacial (P3.2)

BDF2/MUSCL (VanLeer) + RESTART:

| N (células por trecho) | Δt (s) | T (s) | A (bar) | P_b mín (bar) | x_máx (m) | perdido | expelido (kg) | formação / produção (s) |
|---|---|---|---|---|---|---|---|---|
| 51 | 0,0625 | 78,750 | 0,2122 | 2,8492 | 2,885 | 0,1978 | 8,897 | 14,06 / 44,75 |
| 101 | 0,0625 | 78,747 | 0,2124 | 2,8498 | 2,890 | 0,1977 | 8,901 | 13,84 / 44,97 |
| 201 | 0,0625 | 78,744 | 0,2125 | 2,8499 | 2,892 | 0,1977 | 8,898 | 13,78 / 45,02 |
| 51 | 0,03125 | 78,844 | 0,2125 | 2,8489 | 2,891 | 0,1981 | 8,910 | 14,05 / 44,86 |
| 101 | 0,03125 | 78,865 | 0,2129 | 2,8494 | 2,899 | 0,1981 | 8,920 | 13,79 / 45,10 |
| 201 | 0,03125 | 78,841 | 0,2128 | 2,8496 | 2,898 | 0,1980 | 8,916 | 13,76 / 45,12 |
| 401 | 0,0625 | **INDETERMINATE (custo)** | | | | | | |

- O período não tem tendência espacial resolvível. Em Δt 0,0625 a variação N51 → N201 é −0,006 s, monótona. Em
  Δt 0,03125 a dispersão é 0,024 s, não monótona. As duas ficam abaixo do quantum de Δt (0,031 s), então a **ordem
  espacial do período não é identificável**: o erro espacial é menor que a resolução imposta pelo travamento de fase.
  É um comportamento não assintótico demonstrado, como pede o gate, e não uma convergência de ordem p.
- Grandezas com tendência espacial visível:
  - a duração da formação cai 14,06 → 13,84 → 13,78 s e a produção sobe 44,75 → 44,97 → 45,02 s (Δt 0,0625).
    As diferenças, 0,22 e 0,06 s, dão ordem aparente ≈ 1,9 e um limite de ≈ 13,76 / 45,04 s;
  - x_máx sobe 2,885 → 2,890 → 2,892 m.
  A frente e a divisão das etapas convergem, e o período total é insensível à malha porque as variações das etapas se
  compensam.
- **MUSCL × Roe de primeira ordem.** Em N201 e Δt 0,0625, Roe dá 78,488 s e MUSCL 78,744 s: o erro espacial do Roe
  ainda é **0,26 s** em N201. Roe N101 com Δt 0,125 dá 78,061 s, contra 78,498 do MUSCL N51 no mesmo Δt. O MUSCL
  converge em N51; o Roe exige N ≫ 201.
- **N401 (P3S_M401): parado pelo operador por custo.** Avançou 0,0049 s simulados por segundo de relógio; 650 s
  exigiriam ≈ 37 h. Fica INDETERMINATE (custo) em `incidents/P3S_M401_cost.txt`, e não é um resultado do solver. Nos
  primeiros 9,25 s o passo e o Newton estavam normais.

### 5.3 Convergência conjunta e incerteza numérica (P3.3)

Modelo Q(h, Δt) = Q_∞ + C_h h^p + C_t Δt^q + E_int:

- o termo espacial do MUSCL está abaixo da resolução: |C_h h^p| ≤ 0,024 s de N51 a N201;
- o termo temporal é o dominante (§ 5.1);
- a interação aparece só na fração de passos de primeira ordem, que cresce com N (os eventos de frente escalam com o
  número de células cruzadas). É por isso que N201 com Δt 0,03125 tem 9,3 % de passos de Euler, contra 2,0 % em N51.

Os valores mais finos calculados ficam em 78,84–78,87 s. A extrapolação de Richardson de cada malha dá 78,90 (N51),
78,94 (N101) e 78,90 s (N201), e o nível Δt 0,015625 do N51 (78,850 s) mostra que ela superestima o erro remanescente.
O intervalo que cobre os dois extremos é [78,81; 78,95] s.

**Resultado para o caso 2** (Burr isotérmica, Bendiksen, contornos constantes):

| Grandeza | Valor convergido | Incerteza numérica |
|---|---|---|
| T_∞ | **78,88 s** | **± 0,07 s** (0,09 %): temporal 0,07 s (Richardson, malha mais desfavorável) e espacial ≤ 0,024 s, dentro do intervalo calculado |
| A_∞ | 0,2128 bar | ± 0,0005 bar |
| P_b,mín | 2,849 bar | ± 0,001 bar |
| x_máx | 2,90 m | ± 0,01 m |
| fração do líquido do riser perdida por ciclo | 0,198 | ± 0,001 |
| líquido expelido | 8,92 kg/ciclo | ± 0,01 |

**O resultado é compatível com o envelope da R24 (T_∞ ≈ 78,8 ± 0,1 s), com intervalo mais estreito e centro
0,08 s acima.**

**Consequência.** A incerteza numérica do período fica uma a duas ordens abaixo das diferenças para as referências:

- experimento 85,6 s, ou −6,7 s (−7,9 %); a amplitude é 0,21 bar contra 0,51 bar;
- modelo BBN 80,4 s, ou −1,5 s;
- troca de fechamento Bendiksen → Bhagwat, +4,94 s (§ 3.6).

Com o erro numérico delimitado, **a discrepância experimental é do modelo físico e da instalação** (fechamento
constitutivo, alimentação e equipamentos, R25), e não da discretização. A auditoria do momento (§ 6.5) mostra onde está
a amplitude.

**Gate P3: PASS para o caso 2.** A incerteza é fundamentada nos limites da escada de Δt, sem GCI formal. Há três
ressalvas:

- a ordem espacial do período não é identificável, porque o erro espacial fica abaixo da resolução;
- N401 não foi executado;
- a convergência foi demonstrada só para o caso 2 (um ponto do mapa); nos demais casos o erro numérico não foi medido.

## 6. P4 — Matriz de casos, estacionário, estabilidade linear e regimes

### 6.1 Matriz de casos (P4.1) — PASS

`analysis/case_matrix.json` (gerada por `r26_cases.py`) traz os 41 casos de Baliño, Burr & Nemoto (2010), p. 653,
todos dos experimentos de Wordsworth et al. (1998):

- Tabela 3: 21 casos a P_s ≈ 1 bar g (1,7–2,1 bar a);
- Tabela 4: 20 casos a ≈ 2 bar g (2,6–2,8 bar a).

Os tipos experimentais são SS1/SS2/SS3/OSC (golfada severa) e SF/PF/BF/SLUG: golfadas, tampão e bolhas, **sem**
golfada severa. Para todos estes o modelo BBN dá "Stable".

**Correção feita durante a redação:** a primeira versão da matriz tinha só os casos 1–12 da Tabela 4 (guardada como
`case_matrix_v1_33cases.json`). Os casos 13–20 (2 SLUG, 5 OSC, 1 BF) foram transcritos depois, da mesma página, quando
ainda não existia nenhum resultado deles. Os critérios congelados não mudaram.

Para cada caso a matriz registra P_s, T, j_g0, j_l0, o tipo experimental, ΔP e T experimentais (com a marca "Max"),
T/ΔP/x_max do modelo BBN e a fonte. A receita do deck vem de `BCREF_E_N51` (R23: EOS isotérmica de Burr, N51, Euler/Roe, Bendiksen +
HEAD, Δt 0,0625):

- `Ps`, `Tgas`, `jl`, `jg`;
- `mul` = 997,05·j_l e `mug` = 1,2040309·j_g (vazões mássicas na condição padrão do BBN);
- estado inicial pelo equilíbrio do próprio deck (`initial_u_file=''`);
- `restart_write='LAST'` e checkpoint a cada 50 s.

A duração foi **fixada a priori** pelos períodos publicados: t = clip(10·max(T_exp, T_BBN) + 300, 1200, 6000) s, e
1200 s para os casos estáveis ou sem período.

**Critérios congelados antes de qualquer resultado do mapa:** `analysis/criteria/CRITERIA_R26.json`, congelado em
28/11/2026 11:33:58Z:

- SHA-256 dos critérios `abfcc8632fc7db5d…`;
- SHA-256 do classificador `r26_classify.py` `d4bd683593c44af1…`;
- o `harvest.sh` confere a fonte a cada colheita, e ela não mudou.

A classificação (BBN 2010 p. 643–644, 656–657):

- **SS1**: base bloqueada em todo ciclo estabelecido e L_s ≥ s_t = 12,5463 m;
- **SS2**: bloqueada, com L_s < s_t;
- **SS3**: ciclo estabelecido sem bloqueio;
- **STABLE**: P_b p-p < 0,005 bar no último quarto, sem crescimento e sem bloqueio;
- **OSCILLATORY**: instável e sem ciclo estabelecido até t_cap;
- **INDETERMINATE**: corrida curta demais;
- **CONSTITUTIVE_LIMIT** / **NUMERICAL_FAILURE**: parada do solver. **Uma parada nunca conta como estabilidade.**

### 6.2 Estado estacionário discreto (P4.2) — PASS

`PRIMS_STEADY_NEWTON_OUT` resolve o sistema discreto completo com Δt = ∞: Newton sobre o mesmo resíduo do transitório,
com junção, contornos e fechamentos. Convergiram em N51 **104 dos 105 pontos**: os 41 casos e 63 dos 64 pontos da grade
8 × 8 de j_g0 ∈ {0,02 … 3,0} e j_l0 ∈ {0,05 … 2,0} m/s, a 2,013 bar a e 20 °C. Convergiram também os 8 pontos de
verificação em N101 (§ 7.3). O resíduo escalado final fica em ≤ 2,3·10⁻⁹,
tipicamente 10⁻¹¹–10⁻¹⁰.

O ponto j_g0 = 3,0 / j_l0 = 1,4 não convergiu. Fica registrado como **sem estacionário** e não é interpolado: os
vizinhos j_l0 = 1,0 e 2,0 convergem, e a causa não foi investigada.

### 6.3 Estabilidade linear do estacionário discreto (P4.2) — PASS

O Jacobiano exato do passo é avaliado no estacionário (`PRIMS_LINEARIZATION_OUT`, J_FULL; e J_LAG com o fechamento
defasado, diferença relativa 1,4–2,1·10⁻⁴). O espectro é obtido por `linear_spectrum.py`, com a energia do modo
separada entre oleoduto e riser.

| Caso | tipo exp. | j_g0 / j_l0 (m/s) | n instáveis | máx Re λ (1/s) | período do modo (s) | T_exp / T_BBN (s) |
|---|---|---|---|---|---|---|
| T3C01 | OSC | 1,14 / 0,30 | 2 | +0,0544 | 30,2 | 50,6 / 38,1 |
| T3C02 | SS1 | 0,11 / 0,528 | 2 | +0,0742 | 39,6 | 85,6 / 80,4 |
| T3C03 | SS1 | 0,07 / 0,26 | 4 | +0,0918 | 80,4 | 228 / 397 |
| T3C04 | SS1 | 0,07 / 0,13 | 4 | +0,0958 | real | 271 / 556 |
| T3C05 | SS1 | 0,13 / 0,10 | 4 | +0,1446 | real | 291 / 335 |
| T3C06 | SS3 | 0,72 / 0,29 | 2 | +0,0717 | 38,6 | 62,9 / 52,7 |
| T3C07 | SS3 | 0,65 / 0,18 | 4 | +0,0749 | 46,9 | 80,4 / 67,4 |
| T3C08 | SS3 | 0,19 / 0,16 | 4 | +0,0894 | 94,7 | 151 / 211 |
| T3C09 | SS3 | 0,41 / 0,10 | 4 | +0,0824 | 74,5 | 112 / 119 |
| T3C10 | SS3 | 0,41 / 0,11 | 4 | +0,0832 | 72,7 | 113 / 119 |
| T3C11 | SS3 | 0,48 / 0,28 | 4 | +0,0802 | 46,9 | 76 / 72,2 |
| T3C12 | SS3 | 0,28 / 0,28 | 4 | +0,0864 | 57,1 | 94,6 / 120 |
| T3C13 | OSC | 1,16 / 0,547 | 2 | +0,0331 | 24,4 | — / 26,8 |
| **T3C14** | **SF (estável)** | 1,86 / 0,82 | **0** | **−0,0533** | 16,9 | — |
| T3C15 | OSC | 0,73 / 0,546 | 2 | +0,0510 | 28,6 | — / 35,3 |
| **T3C16** | **PF (estável)** | 0,114 / 1,39 | **0** | **−0,1767** | 93,8 | — |
| T3C17 | OSC | 0,46 / 0,84 | 2 | +0,0134 | 23,0 | 21,8 / 23,7 |
| T3C18 | OSC | 0,45 / 0,54 | 2 | +0,0631 | 32,6 | 32,0 / 45,7 |
| T3C19 | OSC | 0,27 / 0,536 | 2 | +0,0687 | 35,8 | 47,6 / 59,2 |
| T3C20 | OSC | 0,85 / 0,83 | 2 | **+3,3·10⁻⁵** (J_LAG +8,8·10⁻⁴) | 20,9 | 28,7 / 25,9 |
| T3C21 | OSC | 0,09 / 0,76 | 2 | +0,0444 | 28,5 | — / 35,5 |
| T4C01–T4C12 | SS1/SS2/SS3 | 0,03–0,50 / 0,10–0,57 | 2–4 | +0,043 … +0,071 | 32,7–100,7 | 63–301 / 44,5–560 |
| **T4C13** | **SLUG (estável)** | 0,70 / 0,84 | **0** | **−0,0237** | 20,6 | — |
| **T4C14** | **SLUG (estável)** | 0,14 / 1,38 | **0** | **−0,2172** | 117,7 | — |
| T4C15 | OSC | 0,23 / 0,81 | **0** | **−1,1·10⁻⁴** (J_LAG +1,0·10⁻³; **N101 +2,1·10⁻³**) | 23,7 | 29,0 / 22,7 |
| T4C16 | OSC | 0,67 / 0,30 | 2 | +0,0512 | 37,1 | 70,2 / 50,3 |
| T4C17 | OSC | 1,15 / 0,316 | 2 | +0,0348 | 29,6 | 28,8 / 37,4 |
| T4C18 | OSC | 0,47 / 0,65 | 2 | +0,0217 | 26,3 | 28,5 / 28,7 |
| T4C19 | OSC | 0,27 / 0,61 | 2 | +0,0335 | 29,4 | 38,6 / 35,3 |
| **T4C20** | **BF (estável)** | 0,127 / 0,835 | **0** | **−0,0029** | 23,6 | — |

- **Concordância estável × instável: 21/21 na Tabela 3 e 19/20 na Tabela 4 (40/41) em N51.** Os cinco casos
  experimentalmente sem golfada severa são estáveis no modelo:
  - T3C14 (golfadas SF);
  - T3C16 (tampão PF);
  - T4C13 e T4C14 (SLUG);
  - T4C20 (bolhas BF).
- **A discordância T4C15 e o caso T3C20 são marginais.** Seus valores de |Re λ| são 1,1·10⁻⁴ e 3,3·10⁻⁵ s⁻¹ (tempos
  de crescimento de horas), menores que a diferença J_LAG − J_FULL, e o sinal depende do Jacobiano. Em N101 os dois
  ficam instáveis (+2,1 e +2,0·10⁻³ s⁻¹, § 7.3), e a concordância passa a **41/41**.
- **O período linear não prevê o período do ciclo-limite.** Ele fica em 0,35–0,65 de T_exp, porque o SS1/SS3 é
  fortemente não linear (bloqueio e blowdown). Isso é esperado e não é usado como validação. Nos casos de vazão mais
  baixa (T3C04, T3C05) o autovalor dominante é real: o estacionário diverge sem oscilar.
- **Grade:** 34 dos 63 pontos são instáveis. A fronteira Re λ = 0 fica entre j_l0 = 0,7 e 1,0 m/s para j_g0 ≤ 1,
  entre 0,4 e 0,7 m/s em j_g0 = 2, e todos os pontos são estáveis em j_g0 = 3. É a forma da fronteira de estabilidade
  do modelo BBN (Fig. 22): estável acima de uma vazão de líquido quase independente de j_g0 em vazões baixas de gás,
  e estável em vazões altas de gás. A comparação é **qualitativa**: a figura do BBN não foi digitalizada.

### 6.4 Regime não linear: SS1, SS2/SS3 (P4.3/P4.4)

| Caso | tipo exp. | j_g0 / j_l0 | T_exp / T_BBN (s) | Re λ (N51) | PRIMS-F (critério congelado) | t (s) | T (s) | ΔP_b (bar) | L_s (m) | causa (post hoc) | reexecução LINEAR |
|---|---|---|---|---|---|---|---|---|---|---|---|
| T3C01 | OSC | 1,140 / 0,300 | 50,6 / 38,1 | 0,0544 | **NUMERICAL_FAILURE** | 123,6 | — | — | — | A: Fr_j = 3,5 | — |
| T3C02 | SS1 | 0,110 / 0,528 | 85,6 / 80,4 | 0,0742 | **SS1** | 1200,0 | 77,80 | 0,206 | 28,47 | — | — |
| T3C03 | SS1 | 0,070 / 0,260 | 228 / 397 | 0,0918 | **NUMERICAL_FAILURE** | 83,3 | — | — | — | B: selo/T1 | — |
| T3C04 | SS1 | 0,070 / 0,130 | 271 / 556 | 0,0958 | **NUMERICAL_FAILURE** | 56,2 | — | — | — | B: selo/T1 | — |
| T3C05 | SS1 | 0,130 / 0,100 | 291 / 335 | 0,1446 | **NUMERICAL_FAILURE** | 34,0 | — | — | — | A: Fr_j = 3,5 | NUMERICAL_FAILURE (A: Fr_j = 3,5, 34,7 s) |
| T3C06 | SS3 | 0,720 / 0,290 | 62,9 / 52,7 | 0,0717 | **NUMERICAL_FAILURE** | 79,3 | — | — | — | A: Fr_j = 3,5 | NUMERICAL_FAILURE (A: Fr_j = 3,5, 128,5 s) |
| T3C07 | SS3 | 0,650 / 0,180 | 80,4 / 67,4 | 0,0749 | **NUMERICAL_FAILURE** | 97,9 | — | — | — | A: Fr_j = 3,5 | — |
| T3C08 | SS3 | 0,190 / 0,160 | 151 / 211 | 0,0894 | **NUMERICAL_FAILURE** | 85,0 | — | — | — | A: Fr_j = 3,5 | NUMERICAL_FAILURE (A: Fr_j = 3,5, 87,9 s) |
| T3C09 | SS3 | 0,410 / 0,100 | 112 / 119 | 0,0824 | **NUMERICAL_FAILURE** | 77,3 | — | — | — | A: Fr_j = 3,5 | — |
| T3C10 | SS3 | 0,410 / 0,110 | 113 / 119 | 0,0832 | **NUMERICAL_FAILURE** | 75,8 | — | — | — | A: Fr_j = 3,5 | — |
| T3C11 | SS3 | 0,480 / 0,280 | 76 / 72,2 | 0,0802 | **NUMERICAL_FAILURE** | 96,6 | — | — | — | A: Fr_j = 3,5 | NUMERICAL_FAILURE (A: Fr_j = 3,5, 99,4 s) |
| T3C12 | SS3 | 0,280 / 0,280 | 94,6 / 120 | 0,0864 | **NUMERICAL_FAILURE** | 140,2 | — | — | — | A: Fr_j = 3,5 | NUMERICAL_FAILURE (B: selo/T1, 149,6 s) |
| T3C13 | OSC | 1,160 / 0,547 | 19,3–33,8 / 26,8 | 0,0331 | **NUMERICAL_FAILURE** | 196,6 | 24,25 | 0,457 | 0,00 | A: Fr_j = 3,5 | — |
| T3C14 | SF | 1,860 / 0,820 | — / — | −0,0533 | **STABLE** | 1200,0 | — | — | — | — | — |
| T3C15 | OSC | 0,730 / 0,546 | 25,3–41,9 / 35,3 | 0,0510 | **SS2** | 1200,0 | 34,39 | 0,529 | 6,01 | — | — |
| T3C16 | PF | 0,114 / 1,390 | — / — | −0,1767 | **STABLE** | 1200,0 | — | — | — | — | — |
| T3C17 | OSC | 0,460 / 0,840 | 21,8 / 23,7 | 0,0134 | **INDETERMINATE** (parado por custo aos 25,8 s) | — | — | — | — | — | — |
| T3C18 | OSC | 0,450 / 0,540 | 32,0 / 45,7 | 0,0631 | **SS2** | 1200,0 | 45,47 | 0,460 | 11,71 | — | — |
| T3C19 | OSC | 0,270 / 0,536 | 47,6 / 59,2 | 0,0687 | **SS1** | 1200,0 | 57,75 | 0,363 | 18,17 | — | — |
| T3C20 | OSC | 0,850 / 0,830 | 28,7 / 25,9 | +3,3·10⁻⁵ | **STABLE** | 1200,0 | 20,95 | 0,001 | 0,00 | — | — |
| T3C21 | OSC | 0,090 / 0,760 | 32,9–65,8 / 35,5 | 0,0444 | **SS1** | 1200,0 | 35,88 | 0,077 | 13,76 | — | — |
| T4C01 | SS3 | 0,460 / 0,160 | 81,4 / 92,3 | 0,0611 | **NUMERICAL_FAILURE** | 108,2 | — | — | — | A: Fr_j = 3,5 | NUMERICAL_FAILURE (A: Fr_j = 3,5, 109,5 s) |
| T4C02 | SS3 | 0,210 / 0,110 | 119 / 200 | 0,0676 | **NUMERICAL_FAILURE** | 94,1 | — | — | — | B: selo/T1 | — |
| T4C03 | SS2 | 0,500 / 0,320 | 66,7 / 58,2 | 0,0547 | **SS2** | 1200,0 | 56,87 | 0,538 | 7,19 | — | — |
| T4C04 | SS2 | 0,100 / 0,130 | 170 / 322 | 0,0702 | **NUMERICAL_FAILURE** | 97,2 | — | — | — | B: selo/T1 | — |
| T4C05 | SS2 | 0,260 / 0,140 | 116 / 145 | 0,0666 | **NUMERICAL_FAILURE** | 162,4 | — | — | — | A: Fr_j = 3,5 | NUMERICAL_FAILURE (B: selo/T1, 169,4 s) |
| T4C06 | SS2 | 0,120 / 0,100 | 225 / 334 | 0,0695 | **NUMERICAL_FAILURE** | 95,7 | — | — | — | B: selo/T1 | — |
| T4C07 | SS2 | 0,300 / 0,300 | 76,1 / 80,7 | 0,0612 | **SS1** | 1200,0 | 80,22 | 0,470 | 13,31 | — | — |
| T4C08 | SS1 | 0,070 / 0,290 | 109 / 137 | 0,0678 | não executado (duplicado da R24) | — | — | — | — | — | — |
| T4C09 | SS1 | 0,060 / 0,100 | 301 / 560 | 0,0714 | **NUMERICAL_FAILURE** | 104,5 | — | — | — | B: selo/T1 | — |
| T4C10 | SS1 | 0,104 / 0,570 | 63,0 / 44,5 | 0,0429 | **SS1** | 1200,0 | 42,75 | 0,086 | 12,84 | — | — |
| T4C11 | SS1 | 0,100 / 0,260 | 126 / 143 | 0,0666 | não executado (duplicado da R24) | — | — | — | — | — | — |
| T4C12 | SS1 | 0,030 / 0,290 | 136 / 153 | 0,0688 | **SS1** | 1830,0 | 158,13 | 0,097 | 36,59 | — | — |
| T4C13 | SLUG | 0,700 / 0,840 | — / — | −0,0237 | **STABLE** | 1200,0 | 20,62 | 0,000 | 0,00 | — | — |
| T4C14 | SLUG | 0,140 / 1,380 | — / — | −0,2172 | **STABLE** | 1200,0 | — | — | — | — | — |
| T4C15 | OSC | 0,230 / 0,810 | 29,0 / 22,7 | −1,1·10⁻⁴ | **STABLE** | 1200,0 | 23,70 | 0,000 | 0,00 | — | — |
| T4C16 | OSC | 0,670 / 0,300 | 70,2 / 50,3 | 0,0512 | **SS2** | 1200,0 | 49,18 | 0,603 | 3,67 | — | — |
| T4C17 | OSC | 1,150 / 0,316 | 28,8 / 37,4 | 0,0348 | **NUMERICAL_FAILURE** | 179,4 | — | — | — | A: Fr_j = 3,5 | — |
| T4C18 | OSC | 0,470 / 0,650 | 28,5 / 28,7 | 0,0217 | **SS2** | 1200,0 | 28,85 | 0,253 | 6,24 | — | — |
| T4C19 | OSC | 0,270 / 0,610 | 38,6 / 35,3 | 0,0335 | **SS2** | 1200,0 | 34,75 | 0,179 | 9,15 | — | — |
| T4C20 | BF | 0,127 / 0,835 | — / — | −0,0029 | **STABLE** | 1200,0 | 23,65 | 0,000 | 0,00 | — | — |


Transitórios dos 41 casos com a receita da § 6.1:

- Euler/Roe N51, Δt 0,0625, Bendiksen STEP + HEAD;
- binário `prims_f_r25_final`, cujo padrão é bit a bit igual ao do `prims_f_r26a`;
- reexecuções `bendiksen_transition='LINEAR'` com o `prims_f_r26a`.

A coluna "PRIMS-F" é a saída do classificador congelado. A coluna "causa" é uma **atribuição post hoc**, declarada
depois das corridas e que não altera a classificação. Ela usa o último instantâneo de campos antes da parada e a
última proposta recusada (`analysis/fail_causes.json`).

**Resultado.** Dos 41 casos, 38 foram classificados:

- **19 válidos:** 6 SS1, 6 SS2 e 7 STABLE;
- **19 paradas:** 13 da família A e 6 da família B;
- **T3C17** interrompido por custo (INDETERMINATE, § 11.2);
- **T4C08 e T4C11** não executados (duplicados da R24).

Duas corridas mortas pela emergência das 12:52 (T3C19, T4C07) foram retomadas dos arquivos de restart e costuradas.

**Ciclos estabelecidos (≥ 5 ciclos consecutivos com ΔT ≤ 1 % e ΔA ≤ 2 %): 12.**

- SS1: T3C02, T3C19, T3C21, T4C07, T4C10, T4C12;
- SS2: T3C15, T3C18, T4C03, T4C16, T4C18, T4C19.

Cada um tem de 6 a 29 ciclos estabelecidos.

- **Comparação modelo–modelo (BBN 2010, mesmo modelo de Burr): PASS.**
  - Nos 12 ciclos estabelecidos, o período difere do BBN em −3,9 a +3,4 % (média dos módulos 2,0 %), e ΔP_b em
    −7 a +8 %.
  - O caso 2 pela receita do mapa (insumos da Tabela 3, Euler/Roe N51) dá 77,81 s contra 80,4 s do BBN. A
    discretização Euler/Roe N51 com Δt 0,0625 subestima o período convergido em ≈ 1,7 s no mesmo caso (77,19 contra
    78,88 s, § 5).
  - O regime coincide com o que a coluna s_min do BBN indica (s_min = s_t ⇒ SS1; s_min < s_t ⇒ SS2) em **9 dos 12**
    casos. As exceções:
    - T4C07: SS1 com L_s = 13,3 m, logo acima de s_t = 12,55 m; o BBN dá s_min 10,19 m;
    - T4C18 e T4C19: SS2 com L_s de 6,2 e 9,2 m; o BBN dá s_min = s_t.

    O L_s do classificador (integral de j_l no topo durante o bloqueio, p. 656) não é a mesma grandeza que a coluna
    s_min da tabela, então essa comparação de regime é indicativa.
  - Os dois casos que o PRIMS-F N51 dá como estáveis (T3C20 e T4C15) têm, no BBN, oscilações pequenas (ΔP 0,15 e
    0,09 bar) e são **linearmente marginais** em N51. Em N101 os dois ficam instáveis (§ 7.3).
  - O PRIMS-F reproduz o modelo publicado na sua faixa de funcionamento. Isso verifica o conjunto equações + fechamentos
    + numérica contra uma implementação independente; não é validação experimental.
- **Comparação com o experimento: FAIL quantitativo.**
  - Período: −32 % a +42 % do experimental. Por caso: T4C10 −32 %, T4C16 −30 %, T4C03 −15 %, T4C19 −10 %, T3C02
    −9 %, T4C18 +1 %, T4C07 +5 %, T4C12 +16 %, T3C19 +21 %, T3C18 +42 %. T3C15 e T3C21 caem dentro da faixa
    experimental publicada (25,3–41,9 s e 32,9–65,8 s).
  - Nos mesmos casos, o erro do modelo BBN vai de −29 % a +43 % (coluna "Error" das Tabelas 3/4): o PRIMS-F herda
    os desvios do modelo.
  - ΔP_b: −86 % a −19 % do experimental, sempre abaixo. A amplitude dos casos SS1 (0,08–0,47 bar contra 0,32–0,83
    bar) é o déficit de inventário da § 6.5.
  - Tipo, contra os 19 resultados válidos:
    - estável × instável concorda em **17/19**; as duas discordâncias são os marginais T3C20 e T4C15;
    - o tipo exato concorda em **9/19**: 5 estáveis e 4 SS (T3C02, T4C10, T4C12 SS1; T4C03 SS2). T4C07 é SS2 no
      experimento e SS1 aqui.
  - Os 8 casos OSC experimentais com ciclo estabelecido aparecem como SS1 ou SS2, como no modelo BBN. O modelo 1-D não
    reproduz o tipo OSC observado.

**Paradas: duas famílias com mecanismos distintos (post hoc).**

- **Família A — transição de regime do Bendiksen, Fr_j = 3,5 no riser (13 casos).** São T3C01, T3C05–T3C13, T4C01,
  T4C05 e T4C17, além de 5 das 7 reexecuções LINEAR.
  - Com STEP, a parada é na recuperação do contorno de saída (3004, face 104) ou de células do riser, em Fr_j = 3,5000
    exato. É a lacuna sem raiz da § 3.3.
  - Com LINEAR há raiz, mas 4–18 células do riser ficam ao mesmo tempo na faixa (3,495; 3,505) e o Newton não
    converge (9214 = 8000 + 1200 + 14, a mesma recuperação no caminho de Roe). Nenhuma das 7 reexecuções LINEAR
    completou.
  - Ocorre no blowdown dos casos com gás moderado a alto (j_g0 0,13–1,16 m/s, j_l0 0,10–0,55 m/s): a mistura sai do
    riser com j > 3,5 √(gD) = 2,5 m/s.
  - T3C13 oscilava com T ≈ 24 s (BBN 26,8 s) e A ≈ 0,46 bar até parar em 196,6 s, com 5 células na faixa.
  - **Atribuição: CONSTITUTIVE_LIMIT.** A descontinuidade de C₀/V_gj em Fr = 3,5 é da correlação. A forma impressa não
    tem raiz e a transição do código original é íngreme demais para o passo implícito.
- **Família B — formação do selo na junção com o líquido do riser descendo (6 casos):** T3C03, T3C04, T4C02, T4C04,
  T4C06 e T4C09.
  - A parada é 1623/3623 (T1 sem passo amortecido admissível na face da junção, 53) com α ≈ 10⁻⁵ na base.
  - u_l < 0 em 45–51 das 51 células do riser: o líquido cai de volta, com a coluna inteira em contracorrente fraca, e
    o oleoduto ainda tem α 0,28–0,64.
  - Ocorre nos casos de vazão baixa (j_l0 0,10–0,26 m/s, j_g0 0,06–0,21 m/s) e nas reexecuções LINEAR de T3C12 e
    T4C05.
  - É insensível a Δt (0,03125), BDF2 e GAS (sondas `q04_*` e `M26G_T4C09`).
  - **Atribuição: NUMERICAL_FAILURE** do solver T1 da junção nesse estado. A contracorrente de líquido no riser
    (Bendiksen admite j < 0 com recuperação única) não é a causa primária.
  - No caso 2 o selo se forma sem esse refluxo: o líquido do riser nunca reverte (u_l ≥ 0,24 m/s nos 243 780
    estados de campo, § 3.4). A vazão de líquido maior é a diferença provável, mas não foi testada.
- **Região observada (post hoc, não pré-registrada).** Na caixa j_l0 ≥ 0,3 m/s e j_g0 ≤ 0,7 m/s, todos os 15 casos
  executados até o fim completaram com resultado válido; o 16º, T3C17, foi interrompido por custo. As duas famílias
  ficam fora dela: A com gás mais alto ou líquido ≤ 0,3, B com as duas vazões baixas.

**SS2/SS3 (P4.4).**

- As definições foram conferidas no BBN 2010 (p. 643–644, 656–657, segundo Wordsworth et al.). O modelo 1-D não
  separa SS3 de OSC (p. 657), por isso o classificador só chama SS3 um ciclo estabelecido **sem** bloqueio.
- **SS2 reproduzido** em T3C15, T3C18, T4C03, T4C16, T4C18 e T4C19. L_s fica entre 3,7 e 11,7 m, abaixo de s_t,
  com bloqueio e penetração em todo ciclo. O caso SS2 experimental T4C03 é reproduzido como SS2. T4C07 (SS2
  experimental) fica na margem SS1/SS2, e os outros três SS2 experimentais (T4C04–T4C06) param (famílias A/B).
- **SS3: nenhum caso estabelecido.** Os 7 casos SS3 da Tabela 3 e os 2 da Tabela 4 param na família A (o blowdown do
  SS3 é justamente o de vazão de gás alta) ou na B. O SS3 fica **não avaliado**, com limitação específica
  identificada: a transição Fr_j do Bendiksen.

**Ganho de malha nos casos que param:** não testado nesta rodada. Em N51 Euler/Roe a dissipação suaviza as frentes, e
nada indica que N101 evite as duas famílias, cuja causa é constitutiva (A) ou do solver da junção (B).


### 6.5 Auditoria do momento e origem da amplitude (P4.3)

`analysis/momentum_audit.json` e `figures/momentum_audit.png` usam o livro-razão do solver (`momentum_ledger.csv`, por
passo aceito: d(I₃)/dt, fluxos de face F₃ = p + Σρ_k α_k u_k², gravidade, atrito, resíduo). A parte convectiva vem dos
campos (células da base e do topo do riser). Os valores são médias ± RMS da flutuação, em kPa, nos 3 últimos ciclos:

| Riser | inércia d(I₃)/dt | gravidade | atrito | fluxo líquido nas faces | parte convectiva | Δp base–topo |
|---|---|---|---|---|---|---|
| caso 2 SS1, BDF2/MUSCL N201 | 0,00 ± 0,24 | −92,6 ± 6,6 [−96,7; −76,6] | −0,96 ± 0,29 | +93,5 ± 6,7 | −0,02 ± 0,09 | +93,4 ± 6,6 |
| T4C10 SS1, Euler/Roe N51 | 0,00 ± 0,12 | −93,9 ± 3,0 [−96,7; −88,4] | −1,03 ± 0,14 | +94,9 ± 3,1 | −0,01 ± 0,05 | +92,6 ± 3,1 |
| T3C18 SS2, Euler/Roe N51 | 0,00 ± 0,71 | −83,1 ± 15,7 [−96,7; −52,9] | −1,43 ± 1,13 (pico −4,8) | +84,5 ± 16,0 | −0,14 ± 0,45 | +82,6 ± 15,7 |

- O ciclo é **quase estático no riser**: a diferença de pressão equilibra a coluna hidrostática. O atrito vale 1–2 %
  da gravidade e chega a 5 % no blowdown do SS2. A inércia e o transporte convectivo ficam abaixo de 1 %, com picos de
  ≈ 2 kPa no SS2. No oleoduto (gravidade +9 kPa, atrito −2 a −3 kPa) a inércia é desprezível.
- **A excursão de P_b é a variação do inventário de líquido do riser.** A faixa do termo gravitacional, 20,1 kPa no
  caso 2, é a amplitude ΔP_b = 0,21 bar. O riser cheio (−96,7 kPa) perde 20 % da coluna por ciclo no caso 2, 9 % no
  T4C10 e 45 % no T3C18. No caso 2 o experimento tem ΔP = 0,51 bar, o que exige perder ≈ 50 % da coluna. **O déficit
  de amplitude está na quantidade de líquido expulsa no blowdown**, e não no atrito nem na inércia. Isso confirma a
  R25 (o déficit é do oleoduto–riser, não dos equipamentos) e localiza o mecanismo no transporte do blowdown, que é
  governado pelo fechamento de deslizamento do riser. A troca Bendiksen → Bhagwat muda a perda de 0,191 para 0,204
  (§ 3.6), longe de 0,5.
- **Fechamento do livro-razão por segmento.** Em 2 passos por ciclo, a formação (evento 1) e o desaparecimento ou
  cruzamento da frente (evento 4), os resíduos dos segmentos chegam a 0,3–5,8 kPa, com R₃,oleoduto ≈ −R₃,riser. É a
  atribuição do momento da subcélula da junção entre os segmentos no remapeamento. A soma oleoduto + riser fica em
  ≤ 26 Pa (Euler) e ≤ 61 Pa (BDF2) nesses passos (0,03–0,06 % da gravidade), e tipicamente em 10⁻⁷–10⁻² Pa. O
  resíduo do Newton do momento total é ≤ 3·10⁻⁷ Pa (`run_status`). **Observação, não defeito:** o livro-razão por
  segmento não separa a transferência do remapeamento. Uma coluna própria para ela fica como melhoria de diagnóstico.

**Figuras (campos 1-D do modelo, valor por célula, sem interpolação; não é CFD tridimensional):**

![balanço de momento do riser](../validation/diagnostics/ss1_mesh_20261123/evidence/r26/figures/momentum_audit.png)

![diagramas espaço–tempo de p, α, u_g, u_l](../validation/diagnostics/ss1_mesh_20261123/evidence/r26/figures/spacetime_r26.png)

Os diagramas espaço–tempo cobrem 2 ciclos do caso 2 (N201), do T4C10 (SS1) e do T3C18 (SS2), nos últimos 15 m do
oleoduto e no riser. u_g fica mascarado onde o gás está ausente (α < 10⁻⁴), porque ali o valor é do fechamento e não
é uma velocidade de transporte. Há também animações PyVista da fração de gás sobre a linha central da catenária
reconstruída, com o raio do tubo exagerado e indicado na tela: `figures/ss1_3d_T4C10_SS1_alpha.gif` e
`figures/ss1_3d_T3C18_SS2_alpha.gif` (2 ciclos cada), com instantâneos PNG nos eventos.

### 6.6 Separação dos níveis de evidência (P4.5)

| Nível | Evidência R26 | Situação |
|---|---|---|
| Verificação matemática | recuperação H(j) (raízes, multiplicidade, Hölder 0,001 do C3; § 3.2–3.3); hiperbolicidade (§ 3.5); positividade (§ 4.1) | PASS (domínio delimitado) |
| Verificação do código | 41/41 testes Fortran (inclui `test_bendiksen_transition`, 320 verificações), Jacobiano MUSCL em quádrupla, padrão byte-idêntico, restart bit a bit (§ 9) | PASS |
| Convergência numérica | caso 2: T_∞ = 78,88 ± 0,07 s, A_∞ = 0,2128 ± 0,0005 bar (§ 5) | PASS (1 caso) |
| Comparação modelo–modelo (BBN 2010) | 12 ciclos estabelecidos: período a −3,9 … +3,4 % do BBN (média 2,0 %), ΔP_b a −7 … +8 %; regime igual ao da coluna s_min em 9/12 | PASS |
| Validação experimental (Wordsworth via BBN) | estável × instável linear 40/41; regimes não lineares estável × instável 17/19 e tipo exato 9/19; período do caso 2 −7,9 %, amplitude 0,21 contra 0,51 bar | linear PASS; quantitativo FAIL |
| Domínio de aplicação | `PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md` | documentado |

## 7. P5 — Mapa-piloto de estabilidade

### 7.1 Domínio (P5.1)

O plano é (j_g0, j_l0) em eixos logarítmicos, como na Fig. 22 do BBN 2010. Estado de referência:

- j_g0 na condição padrão das tabelas do BBN (1 atm, 20 °C, ρ_g = 1,2040 kg/m³) e j_l0 com ρ_l = 997,05 kg/m³;
- P_s = 2,013 bar a, a média da Tabela 3, e T = 20 °C;
- geometria de Wordsworth (catenária) do deck `BCREF_E_N51`;
- EOS isotérmica de Burr, Bendiksen no riser e fechamento estratificado no oleoduto;
- N51 com Euler/Roe para os transitórios, e o equilíbrio e o Jacobiano exatos para o mapa linear.

A grade 8 × 8 cobre a faixa experimental das Tabelas 3 e 4 (j_g0 de 0,03 a 1,86 m/s; j_l0 de 0,10 a 1,39 m/s):
j_g0 ∈ {0,02; 0,05; 0,1; 0,2; 0,5; 1; 2; 3} e j_l0 ∈ {0,05; 0,1; 0,2; 0,4; 0,7; 1,0; 1,4; 2,0} m/s. Nenhuma
fronteira experimental foi inventada. A comparação usa os 41 pontos publicados, com o tipo observado.

### 7.2 Campanha (P5.2) e classificação automática (P5.3)

Por ponto da grade:

1. equilíbrio discreto (Newton, Δt = ∞);
2. espectro do Jacobiano exato;
3. classificação linear pelo sinal de max Re λ.

Nos 41 pontos publicados, além disso, foi feito o transitório completo (perturbação padrão de 1 % no momento da
junção, duração fixada a priori, § 6.1), classificado por `r26_classify.py` com os critérios congelados (§ 6.1).

- O **mapa linear** e o **mapa de regimes não lineares** são separados, como pede o P5.3. O primeiro diz se o
  estacionário discreto é estável. O segundo diz qual o regime do transitório.
- **Sem transitório nos pontos da grade.** O custo é de 25–50 min por ponto estável/estabelecido, e a taxa de falha
  numérica nas vazões baixas é alta (§ 6.4). Não houve, portanto, refinamento adaptativo das fronteiras não lineares.
  A dependência da perturbação e das condições iniciais perto da fronteira fica NOT_VERIFIED.
- **Interrupção nunca conta como estabilidade.** Nenhum ponto NUMERICAL_FAILURE ou CONSTITUTIVE_LIMIT é pintado nem
  interpolado como regime.

**Mapa não linear, nos pontos publicados:** 38 casos classificados (21 da Tabela 3 e 17 da Tabela 4).

- 19 válidos: 6 SS1, 6 SS2 e 7 STABLE;
- 19 paradas, atribuídas post hoc às famílias A (13) e B (6);
- T3C17 interrompido por custo (INDETERMINATE).

A tabela completa está na § 6.4. Classificação automática: `r26_classify.py`, com critérios congelados e hash
conferido em cada colheita.

### 7.3 Fronteiras, sensibilidade e figura (P5.4)

![mapa-piloto](../validation/diagnostics/ss1_mesh_20261123/evidence/r26/figures/map_pilot.png)

À esquerda, a estabilidade linear: 63 pontos da grade com estacionário, mais o ponto j_g0 = 3 / j_l0 = 1,4 sem
estacionário (×), e as condições da Tabela 3 (+). A curva Re λ = 0 é traçada só entre vizinhos que têm ambos espectro
válido. À direita, o regime não linear (cheio) contra o tipo experimental (contorno); "L" marca a reexecução com
`bendiksen_transition='LINEAR'`.

**Fronteira linear (sustentada pelos dados).**

- Fica entre j_l0 = 0,7 e 1,0 m/s para j_g0 ≤ 1 m/s (Re λ de +0,061 a −0,009 em j_g0 = 0,02; de +0,020 a −0,054 em
  j_g0 = 1).
- Fica entre j_l0 = 0,4 e 0,7 m/s em j_g0 = 2.
- Em j_g0 = 3 todos os pontos são estáveis.
- O instável à esquerda e abaixo, e o estável em vazões altas de líquido ou de gás, é a forma da Fig. 22 do BBN.
- Os dois casos experimentais estáveis da Tabela 3 (T3C14, T3C16) caem do lado estável. Os três da Tabela 4 (T4C13,
  T4C14, T4C20), a 2,7 bar e analisados na sua própria pressão, fora da grade, são estáveis no modelo.
- A única discordância, T4C15, e o caso T3C20 estão sobre a fronteira: |Re λ| < 2·10⁻⁴ s⁻¹, menor que a diferença
  J_LAG − J_FULL.

**Sensibilidade de malha nos pontos críticos (N51 → N101, `lin_map3.sh`).** O estacionário e o espectro foram
refeitos com 202 células nos 6 pontos da grade que cercam a fronteira e nos 2 casos marginais:

| Ponto | max Re λ N51 (1/s) | max Re λ N101 (1/s) | período do modo (s) N51 / N101 |
|---|---|---|---|
| j_g0 0,1 / j_l0 0,7 | +0,0566 | +0,0575 | 31,1 / 31,3 |
| j_g0 0,1 / j_l0 1,0 | −0,0138 | −0,0120 | 21,4 / 21,4 |
| j_g0 1,0 / j_l0 0,7 | +0,0200 | +0,0217 | 22,6 / 22,7 |
| j_g0 1,0 / j_l0 1,0 | −0,0541 | −0,0515 | 17,3 / 17,3 |
| j_g0 2,0 / j_l0 0,4 | +0,0070 | +0,0086 | 20,7 / 20,8 |
| j_g0 2,0 / j_l0 0,7 | −0,0349 | −0,0332 | 17,7 / 17,7 |
| T3C20 (OSC) | +3,3·10⁻⁵ | **+2,0·10⁻³** | 20,9 / 21,0 |
| **T4C15 (OSC)** | **−1,1·10⁻⁴** | **+2,1·10⁻³** | 23,7 / 23,7 |

- Os 6 pares da grade mantêm o sinal, e a fronteira fica no mesmo intervalo de j_l0. O refinamento desloca Re λ de
  +0,8 a +2,0·10⁻³ s⁻¹ (o N51 tem esse tanto de amortecimento numérico a mais), e o período do modo muda < 0,5 %.
- **T4C15 muda de sinal: em N101 o estacionário é instável, como no experimento (OSC).** T3C20 também se afasta da
  margem. A discordância linear da N51 era, portanto, erro de malha de um ponto marginal. Com N101 nesses pontos, a
  concordância linear fica **41/41**.
- Banda de incerteza numérica da fronteira linear: |Re λ| ≲ 2·10⁻³ s⁻¹ em N51.

**Concordância com o experimento:**

- linear, sinal de Re λ: **40/41** em N51 (21/21 na Tabela 3 e 19/20 na Tabela 4) e 41/41 com N101 nos dois
  pontos marginais;
- não linear, estável × instável: 17/19 resultados válidos; as discordâncias são T3C20 e T4C15, marginais e
  amortecidos em N51;
- não linear, tipo exato: 9/19;
- regiões do mapa não linear sem resultado: vazões baixas (B) e gás moderado a alto com líquido ≤ 0,3 m/s (A),
  ambas **não qualificadas**.

**Gate P5: mapa-piloto calculado (PASS como entregável).** A qualificação das fronteiras é parcial:

- fronteira linear sustentada e com sensibilidade de malha verificada nos pontos críticos;
- regimes não lineares **não qualificados** fora dos pontos estabelecidos;
- dependência da perturbação NOT_VERIFIED.

## 8. P6 — Matriz de qualificação e prontidão Catenary V1.0

A matriz completa, com componente, exigência, estado e evidência, está em
[PRIMSF_CATENARY_V1_QUALIFICATION_MATRIX.md](PRIMSF_CATENARY_V1_QUALIFICATION_MATRIX.md). O domínio e as limitações
estão em [PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md](PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md). Síntese:

| Componente | Exigido | R26 |
|---|---|---|
| Formulação Burr | preservada | PASS |
| Equilíbrio | qualificado | PASS |
| Conservação | verificada | PASS |
| Positividade | domínio demonstrado | PASS (WAVE); GAS só robustez |
| Contracorrente | qualificada ou delimitada | delimitada |
| Euler/BDF2, Roe/MUSCL | verificados | PASS |
| SUBCELL/ALE | qualificado | parcial (falha na formação do selo com refluxo) |
| Restart | determinístico | PASS |
| Convergência | incerteza fundamentada | PASS (caso 2) |
| SS1/SS2/SS3 | avaliados | SS1/SS2 avaliados (12 ciclos; PASS modelo–modelo, FAIL experimental); SS3 não avaliado (família A) |
| Mapas | calculados | linear PASS; não linear parcial |
| Limitações | documentadas | PASS |

### Classificação de prontidão: **RESEARCH_ONLY**

**Decisão: `RESEARCH_ONLY`.** Está definido um candidato a `CATENARY_V1_RC_RESTRICTED`, mas a versão restrita **não**
é proposta nesta rodada.

**Demonstrado no domínio declarado:**

- A formulação de Burr está preservada e verificada no código: 41/41 testes, padrão byte-idêntico e restart bit a bit.
- A convergência foi demonstrada no caso de referência, T_∞ = 78,88 ± 0,07 s.
- A análise de **estabilidade linear** concorda com o tipo experimental em todo o mapa publicado (41 casos, 41/41 com
  N101 nos pontos marginais), com sensibilidade de malha medida na fronteira.
- **O PRIMS-F reproduz o modelo publicado de Burr/BBN** em 12 ciclos-limite estabelecidos (SS1 e SS2), com
  período a ±4 % e ΔP_b a ±8 % do BBN.

**Gates essenciais ainda abertos para um transitório preditivo:**

1. **Cobertura.** O transitório não linear completa em 19 dos 38 casos executados. Os demais param
   nas famílias A (transição Fr_j = 3,5 do Bendiksen, limitação constitutiva) e B (formação do selo com refluxo de
   líquido, falha do solver T1). A família B atinge justamente as vazões baixas do SS1/SS2 experimental.
2. **SS3 não avaliado:** nenhum dos 9 casos SS3 completa.
3. **Sem guarda prévia de domínio.** As regiões excluídas terminam em recusas explícitas (nunca num resultado
   silencioso), mas só depois de rodar: nada recusa um deck fora do domínio antes da execução. O pedido exige
   regiões "protegidas por guardas" para uma versão restrita.
4. **Validação experimental quantitativa: FAIL.** ΔP_b fica 19–86 % abaixo do experimento, um déficit do inventário
   expulso no blowdown que vem do modelo. O fechamento constitutivo domina a incerteza do período (+6,5 % entre
   Bendiksen e Bhagwat).

**Candidato `CATENARY_V1_RC_RESTRICTED` (para uma próxima rodada).** Escopo:

- estabilidade linear do estacionário em todo o mapa;
- transitório SS1/SS2 no nível do modelo de Burr na região j_l0 ≳ 0,3 m/s e j_g0 ≲ 0,7 m/s, a 2–2,8 bar a, na
  geometria de Wordsworth, com a configuração numérica da § 4 do domínio.

Condições para propor: (i) guarda prévia de domínio no deck; (ii) correção ou recusa prévia da família B; (iii) estudo
de convergência em pelo menos um caso SS2 e um caso de outra pressão. A versão `CATENARY_V1_RC_QUALIFIED` exige,
além disso, um fechamento de deslizamento do riser com dados para o blowdown e a transição de regime, e validação
quantitativa da amplitude.

## 9. Regressões no binário final — PASS

`final26.sh` (`evidence/r26/regression/summary.txt`, `options.txt`, `pytest.log`, `unit_tests.log`). Todas as corridas
passaram pela guarda: `priority26.sh`, com o mesmo teto de 4.

| Item | Resultado |
|---|---|
| Binário do HEAD `7c8cba28` (árvore limpa) | `prims_f_r26_final` SHA-256 `15c9ad62…` **idêntico** ao de campanha `prims_f_r26a` |
| Testes Fortran (build de depuração, `-fcheck=all`) | **41/41 PASS**, incluindo `test_bendiksen_transition` (320 verificações) |
| pytest | 123 passed (`tests/`) + **22 passed** (`test_preflight` com `PRIMS_BIN`/`PRIMS_BASE` e `test_make_deck`); na R26 nenhum é mais pulado |
| Padrão byte-idêntico | 8 saídas e `run_status` (exceto tempos) idênticos à corrida de referência `R0_N51_dt0.125_T20`; a identidade r25_final × r26a já tinha sido verificada no início da rodada (`qBT_R25` × `qBT_R26`) |
| Opções R13–R18 | ASM, CS, PW, DELTA, IJU2, MEMO, NEWTONG, SPLIT, BDF2, PICARD e COUPLED+SPLIT, Bendiksen fixo, DYNAMIC_BURR, SUBCELL (R17) e LIMITED (R18) **bit a bit** iguais às corridas originais |
| Baseline | `R18_SS1_BASELINE` N51 130 s: 9 saídas bit a bit |
| Restart Euler | retomadas nos passos 509 e 841 bit a bit; recusas de arquivo truncado e de conjunto de opções diferente |
| Restart BDF2 | retomadas nos passos 985 e 1626 bit a bit (790 e 157 passos BDF2 depois); recusas; arquivo de Euler lido por corrida BDF2 (1º passo BE/EVENT) |
| Livro-razão do remapeamento | 2 remapeamentos de saída, 6 reinícios BDF2, \|balanço\| ≤ 4,2·10⁻¹² kg (líquido) e 4,9·10⁻¹⁴ kg (gás); restart através da saída bit a bit |
| R21/R22 | DOE A e C (19,9 s) e `XF_BDF2_130` (BDF2, duas saídas) bit a bit |
| R23 | FLUX (`P11V_FEE_SGR`), contornos tabelados (`DOE_C4_GAS_PS`, 444 s) e BDF2 + RESTART (`T2_F_dt0.0625`): linhas bit a bit |
| R24 | separador `DYNAMIC` (`D2_SEP`), alimentação + separador (`D4_BOTH`) e GAS (`P11W_FLUX_GAS`) bit a bit |
| R25 | `CRANFIELD` (`E6_LCPC`, 414–444 s): monitor, conservação e `cranfield.csv` bit a bit |
| R26 | `bendiksen_transition='LINEAR'` no SS1 de referência (60 s) idêntico ao STEP (monitor, campos, conservação, junção, livro-razão, restart); STEP idêntico ao `BCREF_E_N51` original; teste unitário da transição |

**Achado pré-existente, sem mudança na R26:** `restart_step0.dat` traz 67 bytes de memória não inicializada (valores
com cara de ponteiro) mais o checksum. Por isso esse arquivo difere entre execuções idênticas. Os demais restarts
são bit a bit. Isso fica registrado para correção futura; não afeta nenhum resultado.

## 10. Matriz de gates

| Fase | Gate | Estado | Evidência / motivo |
|---|---|---|---|
| P−1.1/1.2 | backup e integridade | **PASS** | 114 MB fora do VHDX; restauração de 16 refs e 22 HEADs verificada |
| P−1.3/1.4 | orçamento seguro por atividade | **PASS** | `guard26.sh`: orçamento da atividade separado do risco externo; emergência real às 12:52 tratada sem perda (§ 11) |
| P−1.5 | saída compacta | **PASS** | gzip verificado por SHA-256, razão 3,6–4,1, leitor `r26_io.py` |
| P−1.6 | guarda/checkpoint/restart | **PASS** | parada preventiva + retomada bit a bit (teste) e 4 retomadas reais após a emergência |
| P0 | baseline reproduzível | **PASS** | `R25_CATENARY_BASELINE.json`; auditoria dos critérios de ciclo |
| P1.1 | base experimental de contracorrente | **BLOCKED** | Ghiaasiaan 1995/1997 sem texto completo por fontes legítimas (registro OSTI 46152; ScienceDirect 403) |
| P1.2 | mecanismo do 1071 | **PASS** | 3 raízes a 40 dígitos; C3 Hölder 0,001; limitação matemática da correlação, não da implementação |
| P1.3 | domínio de recuperação | **PASS** (delimitado) | faixa múltipla de 12–14 % de U₃ acima da reversão; Bendiksen única para α < α_c fora de Fr = 3,5 |
| P1.4 | transferência adimensional | **PASS** | Eo 49 × 370, D* 7 × 19, La 0,14 × 0,05; mesma categoria não implica equivalência; SS1 de referência sem contracorrente |
| P1.5 | fechamento alternativo | **PASS** (domínio demonstrado) | Bendiksen com transição LINEAR do código original (opt-in, 320 verificações, hiperbólico); cruzamento sustentado de Fr = 3,5 não qualificado; regime-dependente rejeitado |
| P1.6 | influência sobre SS1 | **EXPLORATORY** | Bhagwat +4,94 s (+6,5 %), Chexal 1071 em 108,8 s; nenhum fechamento escolhido pelo experimento |
| P2.1 | positividade GAS/ACOUSTIC | **PASS** (positividade) / **FAIL** (precisão do GAS) | derivação; 1625 isolado; GAS ativo em ≈ 1/3 das faces, +1,7 % em T em N51, erro O(Δs) que cai com a malha |
| P2.2 | RESERVOIR/3621 | **BLOCKED** (mecanismo específico demonstrado) | configuração H7 com λ₂(U_L1) > s em todas as 2285 recusas |
| P2.3 | Jacobianos em alta precisão | **PASS** (MUSCL quádrupla) / **NOT_VERIFIED** (U₃ célula 64) | 306 colunas; Jacobiano exato do limitador confirmado como causa do custo do GAS (−64 % de iterações de Newton) |
| P2.4 | qualificação integrada | **PASS** no domínio / **FAIL** formação do selo em vazões baixas | tabela § 4.4 |
| P3.1 | ordem e erro temporal | **PASS** | escada de Δt; BDF2 p = 1,42 explicado; Euler e BDF2 com o mesmo limite |
| P3.2 | ordem espacial ou comportamento não assintótico | **PASS** (não assintótico demonstrado) / N401 **INDETERMINATE** (custo) | erro espacial do período < quantum de Δt; etapas convergem com p ≈ 1,9 |
| P3.3 | incerteza numérica | **PASS** (caso 2) | T_∞ = 78,88 ± 0,07 s |
| P4.1 | matriz rastreável | **PASS** | 41 casos BBN 2010 (Tab. 3 e 4), fonte por caso; correção 33 → 41 documentada |
| P4.2 | equilíbrio e estabilidade | **PASS** | 104 estacionários em N51 + 8 em N101; espectro exato; 40/41 (N51), 41/41 com N101 nos marginais |
| P4.3 | SS1 preditivo em casos independentes | **PASS** (modelo–modelo) / **FAIL** (preditivo, contra o experimento) | 6 SS1 estabelecidos em casos independentes, período a ±4 % do BBN; ΔP_b 41–86 % abaixo do experimento; auditoria do momento localiza o déficit no inventário expulso |
| P4.4 | SS2/SS3 | **PASS** (SS2) / **NOT_VERIFIED** (SS3, limitação específica identificada) | 6 SS2 estabelecidos (T4C03 = SS2 experimental); os 9 casos SS3 param nas famílias A (transição Fr_j) e B |
| P4.5 | critérios congelados | **PASS** | `CRITERIA_R26.json` antes dos resultados; níveis de evidência separados (§ 6.6) |
| P5 | mapa-piloto | **PASS** (entregável) / **Parcial** (fronteiras não lineares) | linear com sensibilidade de malha; não linear só nos pontos publicados, sem interpolação |
| P6 | prontidão | **RESEARCH_ONLY** | § 8 |
| Regressões | suíte completa no binário final | **PASS** | § 9 |

## 11. Incidentes, decisões de operação, espaço e próximos passos

### 11.1 Incidentes (registrados em `operations/incidents/`)

- **Emergência de disco às 12:52:09 (causada pelo operador, tratada pela guarda sem perda).**
  - Causa: um `grep -o` em Git-Bash com repetição limitada `.{0,30000}` sobre o transcript da sessão (212 MB)
    construiu um autômato enorme. O `grep.exe` chegou a 15 GB de memória privada.
  - Efeito: o Windows expandiu o pagefile de 14,3 para 25,0 GB, e C: chegou a 0,3 GB livres às 12:55.
  - Resposta da guarda: abaixo de 5120 MB (4124 MB) entrou em **EMERGENCY**, matou os 4 solvers e saiu, como
    projetado.
  - Resposta do operador: o processo foi morto por PID (o encerramento da tarefa do Windows não mata os filhos do
    pipeline Git-Bash). O pagefile voltou a 19,6 GB e depois a 15,3 GB sem intervenção administrativa.
  - Integridade: o VHDX ficou inalterado (236 356 MB), sem erro de E/S no ext4.
  - Retomada: as 4 corridas mortas (G26_E_N51, P3T_E51_dt015, M26_T4C07, M26_T3C19) foram retomadas dos arquivos de
    restart (`resume26.sh` confere o marcador de fim), e as séries foram costuradas para a análise (`r26_stitch.py`,
    `STITCH.txt`).
  - Lição registrada: nunca usar repetições limitadas grandes em `grep -o` sobre arquivos grandes.
- **Teto de 4 corridas excedido por < 1 min (13:04:20).** Na saída de PAUSE para OK, 6 solves estacionários leves
  rodaram juntos: o `lin_map2.sh` contava só processos de solver, e não os seus pontos ainda no preflight. Corrigido:
  o script passa a contar os próprios pontos em voo.
- **Fila de baixa prioridade sem vaga.** A regressão final esperou 1,5 h num `slot26.sh LIGHT` que nunca ganhava o
  lock contra ≈ 25 jobs. Foi relançada pelo `priority26.sh`, com o mesmo teto de 4, sem repetir build e testes
  unitários já concluídos.

### 11.2 Decisões de operação (registradas em `operations/incidents/dequeued.txt`)

| Item | Decisão | Motivo |
|---|---|---|
| P3S_M401 (N401 BDF2/MUSCL) | parado após 9,25 s simulados | 0,0049 s/s ⇒ ≈ 37 h para 650 s; INDETERMINATE (custo), não resultado |
| P3S_R401, M26_T4C08, M26_T4C11 | retirados antes de começar | N401 Roe de prioridade menor; T4C08/T4C11 já simulados na R24 |
| M26_T3C17 | morto aos 25,8 s | 1,1 s de CPU por iteração de Newton (44 s de parede por s simulado); INDETERMINATE (custo) |
| 10 reexecuções LINEAR automáticas | retiradas antes de começar | 7 de 7 reexecuções LINEAR pararam nas mesmas famílias A/B |
| PS_LINEAR / PS_STEP | canceladas | substituídas pela reprodução offline da recuperação |
| W26_E_N101 | recusada pelo solver na partida | erro de deck do operador (estado inicial N51 com `nodes=101`); a referência WAVE N101 é a `S_E_N101` da R22 |
| P3T_R101_dt03 (BDF2/Roe N101, Δt 0,03125) | retirada no fechamento | classe HEAVY nunca admitida: orçamento de 746–834 MB < 1024 MB depois do incidente; BLOCKED |

### 11.3 Espaço e memória

| Grandeza | Início (08:24) | Mínimo | Fechamento (17:16) |
|---|---|---|---|
| C: livre | 15,7 GB | 0,3 GB às 12:55 (incidente § 11.1); 4,1 GB na amostra da guarda | 10,5 GB |
| pagefile alocado | 14,4 GB | — (máximo 25,0 GB às 12:52) | 15,3 GB |
| VHDX weg-linux | 236 356 MB | — | 236 356 MB (inalterado durante toda a rodada) |
| ext4 usado | 202,7 GB | — | 205,9 GB (+3,2 GB, dentro da folga do VHDX) |
| `RES/r26` | — | — | 3,15 GB (CSV > 2 MB comprimidos e verificados; nenhum resultado apagado) |
| carga de commit do Windows | 37,2 / 46,4 GB | — | 39,5 / 47,4 GB |

Os compartilhamentos de rede X: e Q: não foram usados, e nenhuma ação administrativa foi feita (VHDX, fstrim, pagefile,
desligamento do WSL). As evidências versionadas em `evidence/r26/` ocupam ≈ 118 MB (3422 arquivos, `SHA256SUMS`).

### 11.4 Próximos passos

1. **Formação do selo com refluxo de líquido no riser (família B):** tratar o estado do solver T1 da junção com
   α → 0 na base e u_l < 0 na coluna inteira. É o bloqueio dos casos SS1/SS2 de vazão baixa, o núcleo do mapa
   experimental.
2. **Transição Fr_j = 3,5 do Bendiksen (família A):** buscar dados ou fonte para a transição de Bendiksen (1984). Só
   com fonte se pode alterar a largura da faixa ou adotar outra forma contínua. O sistema implícito com a transição
   do código original não converge quando várias células ficam na faixa.
3. **Cota de positividade "GAS só em faces evanescentes"** (β = |u_g| com U₂ → 0, WAVE nas demais): pela derivação da
   § 4.1 mantém a positividade, e pelo achado de precisão elimina o erro O(Δs) do GAS.
4. **Verificação prévia de domínio** do deck contra `PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md`: condição para uma
   versão restrita.
5. Dados de contracorrente inclinada (Ghiaasiaan 1995/1997) por acesso institucional; N401 e N101 com Δt 0,03125 Roe
   em hardware com mais memória e disco; coluna U₃ da célula 64 em quádrupla com leitura do restart.

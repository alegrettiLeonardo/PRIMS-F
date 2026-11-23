# PRIMS-F — SS1: dependência de malha, piso H7, MUSCL e contracorrente inclinada (P0/P1/P2)

Rodada de 23/11/2026, máquina `BRJGSD461043` (WSL `weg-linux`, usuário `leonardoab`).
Branch `implementation/ss1-mesh-muscl-countercurrent-20261123`, worktree
`~/Documentos/PRIMS-F-ss1-mesh-20261123`, criada a partir de
`origin/implementation/t1-seal-jacobian-20261122` = `cf746ef`. Sem push, merge ou alteração do PR #5.
Evidência bruta: `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/` (abaixo `RES/`); cópias leves em
[validation/diagnostics/ss1_mesh_20261123/evidence/](../validation/diagnostics/ss1_mesh_20261123/evidence/).

**Não mudou:** EOS, propriedades, geometria, fechamentos (estratificado 1, CHEXAL_1992 5), condições de
contorno, critérios de admissibilidade e recusa, `tol_res = 1e-10`, tolerância da face 1e-11, Armijo.
**Mudou:** um diagnóstico opt-in em `scr/main.f90` (linearização do operador semidiscreto, ativado só por
`PRIMS_LINEARIZATION_OUT`), byte-idêntico ao `cf746ef` quando desligado (§8), e ferramentas/evidência em
`validation/diagnostics/ss1_mesh_20261123/`.

## Resumo executivo

1. **Git (Gate Git-A/B PASS).** O WSL não alcança o GitHub (TLS reset pela rede); o `fetch` foi feito por
   espelho `git clone --mirror` no Windows e `git fetch <espelho> +refs/heads/*:refs/remotes/origin/*` no
   WSL. `main` local avançou por fast-forward `4572f95 → f3717dd` (= `origin/main`), sem divergência nem
   perda. A branch experimental remota estava em `cf746ef` (um commit de documentação além de `4966eb6`,
   compatível) e foi usada como base.
2. **P0.1 PASS.** As três campanhas (`T95_dt0.125_j2`, `T95_dt0.0625_j2`, `N201_dt0.125_T130`) estão
   **concluídas e versionadas** em `cf746ef` (status final, monitor, guarda, eventos); os dados brutos
   (`fields`, `steps`, checkpoints, binários) da máquina anterior são `MISSING_REMOTE_EVIDENCE`. Nenhuma
   reexecução foi necessária. Reprodutibilidade entre máquinas (MKL → OpenBLAS): mesma sequência de Δt e
   |Δp_in| ≤ 4,7e-10 Pa em 0–20 s.
3. **P0.2 PASS (discrepância identificada e corrigida).** Geometria, EOS, fontes, contornos, operador de
   junção e perturbação (em coordenada física) são equivalentes nas malhas, e os inventários iniciais
   coincidem a 1e-5 kg. **Mas a IC legada é a EDO estacionária contínua amostrada nos centros, não o
   equilíbrio discreto:** R(U₀) ≠ 0 com desvio O(h) em relação ao estacionário discreto
   (Δp_in = 109 / 52 / 25 Pa; ΔM_l = 1,89 / 1,11 / 0,60 g em 51 / 101 / 201 nós). **Essa é a semente
   efetiva da instabilidade, e ela diminui com a malha por construção.**
4. **P0.3 PASS (causa da não convergência identificada).**
   - O estacionário discreto do SS1 (T1 + LIQUID_BRIDGE + Chexal) existe em todas as malhas e, com ΔP = 0,
     permanece **exatamente** estacionário por 150 s (variação de p_in 0,0 Pa).
   - Ele é **linearmente instável no discreto**: um par oscilatório σ₁ = 0,0684 / 0,0690 / 0,0693 s⁻¹,
     T₁ = 49,1 / 49,5 / 49,7 s (51 / 101 / 201 nós), convergente com ordem ≈ 1 (σ₁ → ≈ 0,0696 s⁻¹,
     T₁ → ≈ 49,9 s).
   - Modos curtos do riser:
     - o modo 2 (T ≈ 11 s) é amortecido em N51 (−0,0028 s⁻¹) e instável em N101/N201
       (+0,016 / +0,026 s⁻¹);
     - o modo 3 (T ≈ 6,6 s) extrapola para crescimento positivo.
     - A difusão numérica de 1ª ordem suprime esses modos, e o amortecimento cai com ordem 1 em h.
   - A gaussiana de 1 % no momento não é a semente: sem ela, N51 sela em 53,06 s (com ela, 53,18 s).
   - **Com uma semente física independente da malha** (estacionário discreto + ΔP = 250 Pa, w = 2 m),
     **o primeiro selo converge em malha e em Δt:**
     - malha (Δt = 0,125 s): 28,81 / 28,43 / 28,18 s, contra 53,2 / 94,4 / 96,6 s com a IC legada;
     - Δt em N101: 29,17 / 28,43 / 28,08 s (Δt 0,25 / 0,125 / 0,0625), ordem ≈ 1,05;
     - estimativa contínua ≈ 27,4–27,8 s, incerteza ≈ 1 s.
   - Amplitude da semente (mesma forma), com o mesmo resultado em N51 e N101:

     | ΔP (Pa) | primeiro selo |
     |---|---|
     | 50 | 67,56 / 67,93 s (o primeiro vale, em ≈ 33 s, não sela) |
     | 250 | 28,81 / 28,43 s |
     | 1000 | 19,81 s (N51) |
   - O salto de 41 s entre 51 e 101 nós na IC legada é ≈ um período do modo instável: com semente menor, o
     vale de G_g em ≈ 53 s não chega a zero e o selo "pula" um ciclo (evento de limiar).
5. **P0.4 PASS (protótipo) / integração NOT_VERIFIED.** Protótipo independente reproduz o piso de U₁
   (1,5e-10 em Δt/Δs = 0,18, linear em Δt) e mostra que as incógnitas deslocadas W₁ = ρ − ρ_ref ou p
   reduzem o piso a ≈ 4e-14 (≈ 3500×), com conservação no arredondamento e Jacobiano idêntico (dU/dW = I).
   Não integrado ao solver (refatoração de todas as recuperações de primitivas).
6. **P1.1 BLOCKED.** O caminho implícito verificado recusa `use_muscl` (`simulate`, linha 1942); não há
   MUSCL implícito a qualificar. Requisitos registrados (§6).
7. **P1.2.**
   - Primeiro selo: **PASS com semente física** (item 4).
     - Erro temporal de 1ª ordem, ≈ 0,36 s em Δt = 0,0625.
     - Erro de malha ≈ 0,25–0,4 s em N201; os dois erros são aproximadamente aditivos.
     - N401 não foi feito: estacionário discreto caro demais nesta rodada (NOT_VERIFIED).
   - Período e amplitude: **NOT_VERIFIED.** Há um único intervalo SEAL→SEAL (N101: 36,24 s,
     Δp_base = 40,4 kPa), de partida, terminado pela mesma recusa de contracorrente inclinada.
   - Modos de falha numéricos pós-selo, localizados mas não resolvidos (§4.2):
     - descontinuidade de F₃* da face T1 em N51 (≈ 11 Pa entre iterados a 1e-9);
     - 1625 em H7 em N201;
     - piso + PREPARE_DISSIPATION em N101 com Δt 0,25.
8. **P1.3 BLOCKED.** Nenhuma fonte com dados de contracorrente inclinada ar–água em D ≈ 50 mm acessível;
   a restrição Chexal foi mantida.
9. **P2 NOT_VERIFIED.** Sem ciclo-limite. Definição registrada: Δp_exp = 0,51 bar é amplitude
   **na base do riser** (B_SS1), não p_in.

---

## 0. Sincronização Git

| Passo | Resultado |
|---|---|
| Diagnóstico inicial | `~/Documentos/PRIMS-F` limpo em `main` = `4572f95`, sem stash; 21 worktrees anteriores preservadas; `origin` = `https://github.com/alegrettiLeonardo/PRIMS-F.git` |
| `git fetch` no WSL | **falha** ("Recv failure: Connection reset by peer", também `curl https://github.com`); o token do `gh` no WSL é inválido |
| Contorno | Windows alcança o GitHub: `git clone --mirror` em diretório temporário; no WSL, `git fetch --prune <espelho> '+refs/heads/*:refs/remotes/origin/*'`. O remoto `origin` não foi alterado |
| `main` | `git merge --ff-only origin/main` (equivalente ao `pull --ff-only` sem rede): `4572f95 → f3717dd`; `main` era ancestral (sem divergência) |
| Experimental | `origin/implementation/t1-seal-jacobian-20261122` = `cf746ef`; `4966eb6` é ancestral; único commit adicional `cf746ef` é documentação/evidência final da P1.3 (compatível) |
| Nova worktree | `git worktree add -b implementation/ss1-mesh-muscl-countercurrent-20261123 ~/Documentos/PRIMS-F-ss1-mesh-20261123 origin/implementation/t1-seal-jacobian-20261122` (nome e caminho verificados como inexistentes antes) |

**Gate Git-A: PASS. Gate Git-B: PASS.** Nenhum reset, clean, push, merge ou remoção de worktree.

## 1. Ambiente e campanhas anteriores (P0.1)

Ambiente (`RES/env/`): Intel Core Ultra 7 265 (4 núcleos no WSL), 13 GB, gfortran 13.3.0,
**OpenBLAS** (a rodada 6 usou MKL), Python 3.12.3, NumPy 1.26.4, SciPy 1.11.4,
`OMP/OPENBLAS_NUM_THREADS=1`. Build release e `check_all` OK; `make test` **31/31**; Python **123 OK**;
CLI **8/8**. Binário de campanha `RES/bin/prims_f_cf746ef` (SHA-256 `91d52b44…`; difere do
`a6f52b16…` da rodada 6 por compilação/ligação em outra máquina).

**Reprodutibilidade entre máquinas** (`R0_N51_dt0.125_T20` × `T95_dt0.125_j2` versionado, 0–20 s):
mesma sequência de instantes (160 amostras), sem rejeições; máx |Δp_in| = 4,7e-10 Pa, |ΔM_l| = 1,1e-13 kg,
|Δṁ_g,base| = 1,1e-15 kg/s. Arredondamento (MKL × OpenBLAS), não bit a bit.

Matriz das campanhas da rodada 6 (fonte: `validation/diagnostics/t1_seal_jac_20261122/evidence/`, `cf746ef`;
binário `prims_f_jac2_ececf68`, SHA-256 `a6f52b16…`):

| Campanha | Malha | Δs duto/riser (m) | Δt_max (s) | Eventos | Término | CPU (s) | Estado |
|---|---|---|---|---|---|---|---|
| `T95_dt0.125_j2` | 51+51 | 1,125 / 0,246 | 0,125 | SEAL 53,18 → PEN 70,18 → BLOW 87,46 → SEAL 93,83 | 1071 (CHEXAL_DOMAIN) em 93,95 s | — | CONCLUÍDA (FAIL físico de domínio) |
| `T95_dt0.0625_j2` | 51+51 | 1,125 / 0,246 | 0,0625 | SEAL 53,33 | 3625 (face, 1625) em 70,45 s | 2641 | CONCLUÍDA (FAIL numérico) |
| `N201_dt0.125_T130` | 201+201 | 0,286 / 0,062 | 0,125 | SEAL 96,56 | 3621 (face, 1621) em 97,97 s | 2612 | CONCLUÍDA (FAIL numérico) |

Monitores, `run_status`, `GUARD_STATUS`, eventos e últimas rejeições estão versionados. **Dados brutos**
(`fields`, `steps`, checkpoints, binários, fixtures `RES/fixtures/*`) da máquina anterior:
**MISSING_REMOTE_EVIDENCE**. Nenhuma das três foi reexecutada: os estados finais são definitivos e a
reprodução de 0–20 s qualifica o ambiente.

**Gate P0.1: PASS.**

## 2. Equivalência entre malhas e equilíbrio discreto (P0.2)

### 2.1 O que é igual

| Item | Verificação | Resultado |
|---|---|---|
| Deck | `diff` dos decks 51/101/201 | só `nodes`, `n_riser`, `time_dim`, `regime`, `out_dir` |
| Geometria | `geometry_audit.py` (checkpoints) | Σ larguras = 57,4 m (duto) e 12,546 m (riser) nas três; duto −2°; riser: θ no centro = atan(s/C_A) a ≤ 3,7e-15 rad (catenária exata), 76,3–76,4° no topo |
| EOS, propriedades, fontes, contornos, junção | mesmo `main`/deck | idênticos (T1, LIQUID_BRIDGE, 16 passos, IMPLICIT, Chexal 5, estratificado 1) |
| Inventário inicial | monitor t = 0 | M_l = 79,36396 / 79,36395 / 79,36395 kg; M_g = 0,178965 kg (iguais a 1e-5 kg) |
| Perturbação legada | `main.f90:460` | gaussiana em coordenada **física** (centro na junção, largura 0,15 L_r), multiplicativa em U₃ |
| p_in(0) | 290 189 / 290 157 / 290 141 Pa | diferença = deslocamento de meia célula do primeiro centro (≈ 114 Pa/m × Δs/2) |

### 2.2 O que não é igual: a IC não é o equilíbrio discreto

A IC legada é a solução da EDO estacionária **contínua** amostrada nos centros. O resíduo discreto
R_i(U₀) = F_{i+1/2} − F_{i−1/2} − Δs_i S_i não é nulo. O estacionário discreto de cada malha
(`SS_N*`: Euler implícito com Δt = 1e4 s, ΔP = 0, sem gaussiana; Newton até `tol_res`) foi obtido em
todas as malhas. Nele, ṁ_g na base = entrada = saída = 2,8714440172e-4 kg/s (≤ 1e-12 relativo), e o
desvio da IC legada é:

| Malha | Δp_in = p_ss,h − p_IC (Pa) | ΔM_l (g) | ΔM_g (mg) |
|---|---|---|---|
| 51 | 109,2 | 1,89 | 37 |
| 101 | 51,8 | 1,11 | 17 |
| 201 | 25,2 | 0,60 | 8,2 |

- Ordem 1 em h (razões 2,11 e 2,06).
- Na malha 51, o fluxo de gás na base em t = 0 é 1,51× o da entrada: a gaussiana atua sobre a face T1.
- **A semente efetiva da instabilidade é O(h)** e, portanto, depende da malha **por construção**. Este é
  o defeito de inicialização.
- **Correção (sem mudar física):** IC = estacionário discreto da própria malha + perturbação física
  independente da malha, p(s,0) = p_ss,h(s) + ΔP·½[1 − tanh((s − L_p)/w)], w = 2 m
  ([make_perturbed_ic.py](../validation/diagnostics/p0p1c_20261119/make_perturbed_ic.py), rodada de
  20/11).
  - Projeção conservativa exata: integral de δp conservada a ≤ 3,5e-15.
  - Erro L2 da projeção 1,27 / 0,64 / 0,32 % (ordem 1).
  - Variação do inventário de gás 0,082 % com ΔP = 250 Pa.
- Ferramenta auxiliar: [ckpt_to_u.py](../validation/diagnostics/ss1_mesh_20261123/ckpt_to_u.py). Ela
  extrai U_ss do checkpoint atômico; um passo de 0,01 s a partir dele (`SSX_N*`) dá um snapshot de campos
  consistente, porque o `fields.csv` de N101 ficou truncado na interrupção.

**Gate P0.2: PASS.** A discrepância foi identificada e corrigida pela IC, sem alterar código.

## 3. Sensibilidade e estabilidade linear (P0.3)

### 3.1 Controles da semente (N51, Δt_max = 0,125 s)

| Execução | IC | Primeiro SEAL (s) | Observação |
|---|---|---|---|
| legado (`T95_dt0.125_j2`) | EDO amostrada + gaussiana 1 % | 53,18 | rodada 6 |
| `C0_N51_legacyIC_amp0` | EDO amostrada, **sem** gaussiana | 53,06 | a gaussiana não é a semente |
| `P0_N51_control` | estacionário discreto, ΔP = 0 | — | **150 s exatamente estacionário** (variação de p_in = 0,0 Pa; ṁ_g base = entrada) |
| `P250_N51` | estacionário discreto + 250 Pa | 28,81 | semente física |
| `P50_N51` | + 50 Pa | 67,56 | o vale em 33,2 s fica em ṁ_g = 2,16e-4 kg/s e não sela; selo um ciclo depois |
| `P50_N101` | + 50 Pa (N101) | 67,93 | mesmo vale em 32,6 s (2,14e-4 kg/s), sem selo: **o salto de ciclo é consistente entre malhas para a mesma semente física** |
| `P1000_N51` | + 1000 Pa | 19,81 | |

- O instante do primeiro selo decresce com a amplitude e **salta um ciclo** entre 50 e 250 Pa.
- A semente legada de N51 equivale a ≈ 109 Pa em p_in (com outra forma). Ela cai nessa faixa de limiar,
  o que explica por que N51 sela no vale de ≈ 53 s e as malhas finas (52 e 25 Pa) não.

O arredondamento não dispara a instabilidade em 150 s. Com σ₁ ≈ 0,07 s⁻¹, 1e-16 cresce a ≈ 1e-12.
Toda a dinâmica até o selo vem da IC.

### 3.2 Linearização do operador semidiscreto

Diagnóstico novo (`scr/main.f90`, `write_semidiscrete_linearization`): com `initial_u_file` = estacionário
discreto e `PRIMS_LINEARIZATION_OUT=<arquivo>`, o binário avalia R = −L(U) pelo próprio `assemble`
(U_old = U, Δt = 1). Monta dL/dU por diferenças centrais, h = 1e-5·max(|U_k|, piso_k), e para sem
integrar.
- **LAG:** dissipação congelada no estado base.
- **FULL:** dissipação re-preparada em cada estado perturbado, a derivada do operador realmente
  integrado quando Δt → 0.
- M = I (médias de célula).
- Autovalores: [linear_spectrum.py](../validation/diagnostics/ss1_mesh_20261123/linear_spectrum.py),
  com Δt = 1 adimensional, de modo que λ_dim = λ/ω_t.

Estacionariedade max|L(U_ss)|/escala = 3,6e-11 / 7,3e-11 / 1,8e-10. ‖J_LAG − J_FULL‖/‖J_FULL‖ =
2,1e-4 / 7,6e-5 / 2,7e-5.

Pares de autovalores mais à direita, FULL (s⁻¹; T = 2π/Im):

| Modo | N51 | N101 | N201 | razão das diferenças | extrapolação (p ≈ 1) |
|---|---|---|---|---|---|
| 1: Re | **+0,06839** | **+0,06897** | **+0,06927** | 1,94 | ≈ +0,0696 |
| 1: T (s) | 49,08 | 49,48 | 49,68 | 2,0 | ≈ 49,9 |
| 2 (T ≈ 11,1 s): Re | −0,00279 | **+0,01643** | **+0,02624** | 1,96 | ≈ +0,036 |
| 3 (T ≈ 6,6 s): Re | −0,0800 | −0,0282 | −0,0010 | 1,92 | ≈ +0,027 |
| 4 (T ≈ 4,7 s): Re | −0,234 | −0,128 | −0,071 | 1,86 | ≈ −0,005 |

LAG e FULL diferem ≤ 0,6 % em Re do modo 1 (tabelas completas em `evidence/analysis/lin/`).

Leitura:
- **O estacionário discreto do SS1 é linearmente instável em todas as malhas**, com um modo fundamental
  oscilatório (T₁ ≈ 50 s, e-folding ≈ 14,4 s) que **converge com ordem ≈ 1**. É consistente com a
  intermitência severa do SS1, mas **não é prova de instabilidade do contínuo**: só autovalores
  discretos foram calculados.
- **Os modos curtos do riser são amortecidos pela difusão numérica de 1ª ordem.** O amortecimento cai com
  ordem 1 em h. O modo 2 já é instável em N101 e N201, e o 3 extrapola para crescimento positivo. Em
  malhas mais finas, mais modos ficam ativos.
  - Isso afeta diretamente a convergência de ciclos (formas de onda e amplitudes).
  - Também levanta a questão de se Re λ permanece limitado quando k → ∞ (boa colocação do problema
    linearizado com o fechamento de deriva): **NOT_VERIFIED**.
- Localização: os autovetores escalados pelas escalas do solver concentram-se no riser (> 98 %).

### 3.3 Mesma semente física em três malhas

ΔP = 250 Pa, w = 2 m, Δt_max = 0,125 s, mesmo binário:

| Malha | Primeiro SEAL (s) | PEN (s) | BLOW (s) | 2º SEAL (s) | Término |
|---|---|---|---|---|---|
| 51 | 28,807 | 35,557 | — | — | 53,98 s: Newton (F₃* da face T1 descontínuo, §4.2) |
| 101 | 28,432 | 36,172 | 58,051 | 64,676 | 65,01 s: 1071 CHEXAL_DOMAIN, célula 184 (contracorrente inclinada) |
| 201 | 28,182 | — | — | — | 32,12 s: 3625 (face 203, 1625) em H7 |
| 401 | NOT_VERIFIED | | | | estacionário discreto interrompido por custo (147 s simulados com Δt ≈ 1,7 s e 19 Newton/passo) |

Comparação com a IC legada (mesmo Δt):

| Malha | SEAL legado (s) | SEAL semente física (s) |
|---|---|---|
| 51 | 53,18 | 28,81 |
| 101 | 94,43 | 28,43 |
| 201 | 96,56 | 28,18 |

- **Com semente física, o primeiro selo converge em malha.** Diferenças 0,375 e 0,250 s (1,3 % e 0,9 %).
- **Ressalva de resolução:** as diferenças são múltiplos de Δt = 0,125 s (o selo é detectado no passo
  aceito). A ordem aparente (≈ 0,6) e a extrapolação não são confiáveis com esta resolução. O refino
  em Δt (§4.1) mostra que o erro temporal domina o de malha em Δt = 0,125 s.
- **Trajetórias antes do selo:**
  - M_l(20 s) = 79,0736 / 79,0638 / 79,0597 kg;
  - p_in(20 s) = 288 903 / 288 789 / 288 737 Pa, com diferenças de 114 e 52 Pa, das quais ≈ 33 e 16 Pa
    são deslocamento de centro de célula.

### 3.4 Por que a IC legada não converge

- A semente legada decresce como h: 109 → 52 → 25 Pa.
- O selo é um **evento de limiar**: G_g,base = 0. Ele ocorre no primeiro vale da oscilação em que a
  amplitude é suficiente.
- Na malha 51 o vale de ≈ 53 s já alcança zero.
- Nas malhas 101 e 201 o mesmo vale fica em 1,8e-5 e 1,4e-4 kg/s (60 s) e não sela. O selo ocorre no vale
  seguinte, ≈ 41 s depois (≈ um período não linear; T₁ linear ≈ 49 s).
- Logo, **o instante do primeiro selo é descontínuo na amplitude da semente** e salta por ciclos. Não é
  erro de truncamento do esquema que se possa extrapolar.
- O mesmo fenômeno foi visto no OSC (rodada de 20/11, "o instante do evento salta por ciclos").
- A IC legada, por construção, mede a resposta à sua própria semente O(h), não a convergência do
  modelo.

Isso não exclui contribuições da difusão numérica (§3.2). Mas ela **não** é necessária para explicar o
salto de 41 s: com semente física, Roe de 1ª ordem converge no primeiro selo.

**Gate P0.3: PASS.** Desequilíbrio inicial (O(h)), tratamento das fontes (geometria exata; a IC é
equilíbrio do contínuo, não do discreto), difusão numérica (amortecimento dos modos curtos) e
sensibilidade física (modo instável convergente; evento de limiar) foram separados com evidência
independente.

## 4. Convergência espaço–tempo e eventos (P1.2)

### 4.1 Tempo (semente física ΔP = 250 Pa)

Primeiro SEAL (s):

| Malha | Δt_max 0,25 | 0,125 | 0,0625 | diferenças | razão | ordem | Richardson (p observado) |
|---|---|---|---|---|---|---|---|
| 51 | 29,669 | 28,807 | 28,451 | 0,862; 0,356 | 2,42 | 1,28 | ≈ 28,20 |
| 101 | 29,169 | 28,432 | 28,076 | 0,737; 0,356 | 2,07 | 1,05 | ≈ 27,74 |
| 201 | — | 28,182 | — | | | | |

- **Erro temporal de 1ª ordem (Euler implícito).** Em Δt = 0,0625 s ainda é ≈ 0,36 s.
- **Malha.** A diferença N51 − N101 é a mesma (0,375 s) em Δt 0,125 e 0,0625: os erros de malha e tempo
  são aproximadamente aditivos.
- Estimativa combinada:
  - N201 com Δt 0,0625 ≈ 28,18 − 0,36 ≈ 27,8 s;
  - limite contínuo ≈ 27,4–27,8 s, com incerteza ≈ 1 s (≈ 3 %), limitada pela quantização em Δt e
    pela ausência de N401.
- Na fase H4 pré-selo, o Δt fica em Δt_max (sem rejeições): o refino temporal é limpo até o selo.
- **Distinção pressão × eventos:**
  - p_in(t) converge com ordem ≈ 1 em h e Δt (rodada 6; aqui as diferenças em 20 s caem 114 → 52 Pa);
  - o evento SEAL converge **só com semente independente da malha**, com ordem ≈ 1 em Δt.
- Eventos posteriores (PEN, BLOW, 2º SEAL) não têm sequência completa em mais de uma discretização
  (§4.2): NOT_VERIFIED.

### 4.2 Modos de falha numéricos

| Execução | Instante | Código | Local | Diagnóstico |
|---|---|---|---|---|
| P250_N51 | 53,98 s (pós-PEN, j_g,out ≈ 5 m/s) | Newton, proposta com status 0 | face T1 53\|54 | Newton offline (`newton_floor`): R₃ alterna ±1,63e-9 (célula 54) e ∓3,56e-10 (célula 53), razão = Δs_duto/Δs_riser. É **um único F₃*** que salta ≈ 11 Pa entre iterados a 1e-9. No estado congelado, a face é única e regular: H4, G_g* = 0,638 kg m⁻² s⁻¹, A/B/C concordam a 1e-10 Pa (`OPS`). Descontinuidade da face em U: **mecanismo NOT_VERIFIED** |
| P250_N201 | 32,12 s (H7) | 3625 = FACE + 1625 | face 203\|204 | falha de avaliação de mapa elementar da face (mesma classe da Δt 0,0625 da rodada 6); NOT_VERIFIED |
| P250_N101 | 65,01 s (2º selo) | 1071 | célula 184 | CHEXAL_DOMAIN: contracorrente no trecho inclinado (§7), igual à rodada 6 |
| P250_N101_dt0.25 | 35,30 s (pós-PEN) | término `PREPARE_DISSIPATION`; última rejeição: Newton com proposta status 0 e ‖R‖ = 1,09e-10 | — | resíduo no nível de `tol_res` (piso, §5) seguido de falha da preparação da dissipação; NOT_VERIFIED |

## 5. Piso de resíduo em H7 (P0.4)

Protótipo independente, sem código do PRIMS-F:
[h7_floor_prototype.py](../validation/diagnostics/ss1_mesh_20261123/h7_floor_prototype.py).
Coluna líquida fracamente compressível (limite α → 0 de uma célula do PRIMS-F), adimensionalizada como o
PRIMS-F (nCl² = 22 081, π_P = 361,8), Euler implícito, Rusanov com dissipação LAGGED, Newton de passo
pleno (sem busca linear, para não esconder o piso). O resíduo é o **mesmo** nas três formulações:
R(U) = U^{n+1} − U^n + Δt/Δs [F] − Δt S.

| Incógnita armazenada | Transformação | dU/dW | quantum de p |
|---|---|---|---|
| A: U₁ = ρ (PRIMS-F) | p = P₀ + nCl²(U₁ − ρ₀) | I | nCl²·ulp(ρ₀) = 4,9e-12 |
| B: W₁ = ρ − ρ_ref | p = P₀ + nCl² W₁ (sem cancelamento) | I (deslocamento constante) | nCl²·ulp(W₁) ≈ 1,5e-16 |
| C: V₁ = p | U₁ = ρ₀ + (p − P₀)/nCl² no resíduo | diag(1/nCl², 1) | ulp(p) ≈ 4,4e-16 |

Resultado (`RES/p04/h7_floor_prototype.json`):

| Δt/Δs | piso A | previsto (Δt/Δs)·π_P·δp_q | piso B | piso C | \|balanço de massa\|/fluxo (A/B/C) |
|---|---|---|---|---|---|
| 0,01 | 7,6e-12 | 1,8e-11 | 2,8e-15 | 2,4e-15 | ≤ 2,2e-13 |
| 0,10 | 8,3e-11 | 1,8e-10 | 2,8e-14 | 2,8e-14 | ≤ 2,4e-13 |
| **0,18** | **1,5e-10** | 3,2e-10 | **4,2e-14** | **5,5e-14** | ≤ 3e-14 |
| 1,00 | 8,1e-10 | 1,8e-9 | 2,5e-13 | 2,2e-13 | ≤ 2,7e-13 |

- A reproduz o piso observado no PRIMS-F (≈ 1e-10 em Δt/Δs = 0,18) e sua linearidade em Δt.
- B e C reduzem o piso ≈ 3500× com o mesmo resíduo conservativo; a massa fecha no arredondamento.
- **Condicionamento:** J_A ≡ J_B (deslocamento constante). A diferença de cond(J·D) na tabela do JSON
  (2e8 × 2e5) é só da escolha de escala de coluna D; não é ganho de condicionamento. Em C, dU₁/dp = 1/nCl²
  é absorvido pela escala de coluna. **O ganho é de representação, não de condicionamento.**
- **Conservação:** em B, Σ W₁Δs difere de Σ U₁Δs por constante; em C, a massa é U₁(p) no resíduo, e o
  balanço fecha a ‖R‖ ≤ tol_res.
- **Evidência cruzada no solver:** no estacionário discreto com Δt grande (SS_N*), o Δt fica preso em
  40–80 s pelas rejeições com ‖R‖ ≈ 1,16e-10, o mesmo piso ∝ Δt.
- **Integração no PRIMS-F: NOT_VERIFIED.** Exige trocar o armazenamento de U₁ (ou um incremento
  δU₁ = U₁ − U₁ⁿ por passo) em todas as recuperações de pressão (célula, face Roe, face T1/selo, contornos,
  Jacobianos). Variante menos invasiva registrada: Newton em δU₁ com p avaliado como
  p(U₁ⁿ) + nCl²·δρ_l (EOS afim), mantendo U₁ⁿ armazenado; a soma U₁ⁿ + δU₁ só é feita na aceitação.
- **Gate P0.4: PASS no protótipo; integração NOT_VERIFIED.** `tol_res`, EOS e o resíduo não foram alterados.

## 6. MUSCL (P1.1)

- O handoff da rodada 6 dizia que "MUSCL de 2ª ordem já existe como opção". **Não no caminho verificado:**
  `simulate` recusa `use_muscl=.true.` ("FV1 verified path requires use_muscl=.false.",
  `module_simulate_pipe_riser.f90:1942`). O código MUSCL existente (`module_roe_solver.f90`,
  característico com MC/Superbee adaptativo) pertence ao caminho explícito legado e nunca foi qualificado.
- O Newton atual monta um sistema tridiagonal em blocos (estêncil de 3 pontos). MUSCL implícito exige:
  1. estêncil de 5 pontos (Jacobiano pentadiagonal ou correção de defeito com Jacobiano de 1ª ordem);
  2. limitadores não diferenciáveis no Newton (semissuavidade, como na troca H4/H7);
  3. reconstrução hidrostática/bem-balanceada na catenária (gravidade forte no riser);
  4. traços de 1ª ordem nas células 53|54 para a T1/selo (que exige `CENTER` e sem limitador no riser);
  5. positividade de α ≈ 1e-14 nas células de H7.
- Os testes independentes pedidos (estados uniformes, conservação, positividade, equilíbrio
  fluxo–gravidade) só fazem sentido sobre uma implementação; não há uma no caminho implícito.
- **Prioridade revista pela P0.3:** a não convergência do primeiro selo **não** era causada pela ordem do
  esquema, e sim pela semente dependente da malha (§3). Com semente física, Roe de 1ª ordem já converge.
  O argumento em favor do MUSCL passa a ser a supressão dos modos curtos do riser (§3.3).
- **Gate P1.1: BLOCKED** (implementação inexistente no caminho implícito; requisitos acima).

## 7. Contracorrente inclinada (P1.3)

- A recusa `CHEXAL_DOMAIN` (61 → 1071) em ≈ 92,2 s é contracorrente no trecho superior da catenária,
  65–76° da horizontal. O CHEXAL_1992 implementado admite contracorrente só em tubo vertical (p. 262).
- Busca desta rodada:
  - **Ghiaasiaan, Taylor, Kamboj & Abdel-Khalik (1995)**, *Nucl. Sci. Eng.* 119(3), OSTI 46152: ar–água
    em contracorrente, 25–27 °C, 160 kPa, tubo de **19 mm**, inclinações 0, 8, 28, 45 e 60° da vertical
    (cobre os 14–25° da vertical do topo da catenária), j_l ≤ 0,10 m/s, j_g ≤ 1,5 m/s. Mapas de regime e
    fração de vazio média do trecho; a página não informa correlação nem dados tabelados.
  - Bhagwat & Ghajar (2014), *IJMF* 59:186–205: afirma determinar C₀ e V_gj também para
    contracorrente, mas o PDF não foi acessível (DNS do servidor). NOT_VERIFIED.
  - Registro da rodada 3 (`validation/experimental_airwater/`) mantido: Ousaka et al. (2006) é limite de
    inundação (16/26 mm, 30–60°).
- **Por que não basta:**
  - D = 19 mm contra 52,5 mm. A escala de V_gj com √(gD) seria extrapolação não qualificada.
  - São dados de média de trecho, sem pontos locais acessíveis, e falta o texto completo.
  - Não há dado independente para qualificar.
- **Gate P1.3: BLOCKED.** Restrição Chexal mantida; nada foi extrapolado do vertical.

## 8. Ciclos e comparação experimental (P2)

- Só P250_N101 completou um intervalo SEAL→SEAL: T = 36,24 s, Δp_base = 40,4 kPa (Δp_in = 40,2 kPa).
  - É o **primeiro intervalo após a partida** (transiente), não um ciclo-limite.
  - Termina na mesma recusa de contracorrente inclinada da rodada 6.
- Intervalos legados N51 (IC legada), recalculados com Δp na base do riser:

  | Δt (s) | T (s) | Δp_base (kPa) | Δp_in (kPa) |
  |---|---|---|---|
  | 0,5 | 38,48 | 38,1 | 37,7 |
  | 0,25 | 39,78 | 41,1 | 40,8 |
  | 0,125 | 40,65 | 42,6 | 42,3 |

- **Definições confirmadas no registro B_SS1** (`benchmark_sources.json`, BBN2010 Tab. 3, caso 2, p. 653):
  - T_exp = 85,6 s;
  - Δp_exp = 0,51 bar "reported amplitude **at riser bottom**" (pico a pico). A comparação deve usar
    `p_riser_base_Pa`, não p_in como na rodada 6; ambos estão tabelados acima.
  - j_l = 0,528 m/s (deck: 0,53) e T = 19,7 °C (deck: 20,1 °C): diferenças mantidas.
  - Valores de Wordsworth et al. (1998) via BBN2010 são medições; nenhum valor simulado de BBN2010 foi usado
    como alvo.
- **Gate P2: NOT_VERIFIED.** Não há ciclo-limite:
  - contracorrente inclinada BLOCKED (§7);
  - modos de falha numéricos da face T1 em N51/N201 (§4.2);
  - dependência dos modos curtos em h (§3.2) ainda por quantificar.
  - Nenhuma comparação de T ou Δp com o experimento foi feita.

## 9. Regressões e testes

| Verificação | Resultado |
|---|---|
| Build release / `check_all` (Fortran 2018, `-fcheck=all -ffpe-trap`) | OK (`cf746ef` e final) |
| `make test` | **31/31 PASS** (`cf746ef` e binário final) |
| Python `unittest` (`PYTHONPATH=scripts`) | **123 OK** (ambos) |
| CLI (`tests/*_cli.py`) | **8/8 PASS** (ambos) |
| Default do binário final (`afca0fcd…`) × `cf746ef` (SS1 N51, Δt 0,125, 0–20 s, mesma máquina) | **byte-idênticos**: `monitor`, `conservation`, `fields`, `boundary_conditions`, `junction_transmission`, `momentum_ledger`, `checkpoint`, `rejected_proposals`, `steps` 1–12, contrato (exceto `input_file`) |
| T2/Bhagwat/T1 | cobertos por `make test` (`test_junction_t1`, `test_junction_seal`, `test_chexal_*`, `test_steady`) e pelos CLI; o caminho default não foi alterado (só um bloco opt-in antes de `simulate`) |
| Conservação | balanço de massa nas execuções de campanha (`balance_*` no monitor): ver `evidence/runs/*/monitor.csv.gz`; protótipo P0.4 ≤ 3e-13 |
| Jacobianos H4/H7, RH, momento integral | inalterados desde a rodada 6 (`test_junction_seal`, 38 asserções, PASS) |

## 10. Matriz de status

| Item | Status | Evidência |
|---|---|---|
| Git-A (`main` = `origin/main`, ff, sem perda) | **PASS** | §0 |
| Git-B (worktree isolada na base `cf746ef`) | **PASS** | §0 |
| Ambiente, builds e suítes nesta máquina | **PASS** | §1, §9 |
| P0.1 matriz das campanhas anteriores | **PASS**; dados brutos MISSING_REMOTE_EVIDENCE | §1 |
| P0.1 reprodutibilidade entre máquinas | **PASS** (≤ 4,7e-10 Pa) | §1 |
| P0.2 equivalência física das malhas | **PASS** | §2.1 |
| P0.2 equilíbrio discreto da IC | **FAIL na IC legada (O(h)), corrigido** pela IC estacionária discreta + semente física | §2.2 |
| P0.3 origem da semente | **PASS**: IC (controle ΔP = 0 exato por 150 s; gaussiana irrelevante) | §3.1 |
| P0.3 estabilidade linear discreta | **PASS**: modo 1 instável, convergente (σ₁ ≈ 0,0696 s⁻¹, T₁ ≈ 49,9 s) | §3.2 |
| P0.3 modos curtos do riser | **Aberto**: amortecimento numérico O(h); modos 2–3 tendem a instáveis; limitação de Re λ em k → ∞ NOT_VERIFIED | §3.2 |
| P0.3 causa da não convergência do primeiro selo | **PASS**: semente O(h) + evento de limiar (salto de ciclo) | §3.4 |
| P0.4 piso H7: reformulação consistente e conservativa | **PASS (protótipo)**; integração NOT_VERIFIED | §5 |
| P1.1 MUSCL | **BLOCKED** (sem MUSCL no caminho implícito) | §6 |
| P1.2 primeiro selo em malha (semente física) | **PASS com ressalva** de resolução Δt | §3.3 |
| P1.2 primeiro selo em Δt | **PASS**: ordem ≈ 1,05 (N101), erro ≈ 0,36 s em Δt 0,0625 | §4.1 |
| P1.2 N401 | **NOT_VERIFIED** (custo do estacionário discreto) | §3.3 |
| P1.2 PEN/BLOW/2º SEAL em mais de uma discretização | **NOT_VERIFIED** (modos de falha numéricos) | §4.2 |
| P1.2 período e amplitude | **NOT_VERIFIED** (um intervalo, N101) | §8 |
| P1.2 modos de falha pós-selo (face T1) | **Identificados, NOT_VERIFIED** | §4.2 |
| P1.3 contracorrente inclinada | **BLOCKED** | §7 |
| P2 ciclos e Baliño 2010 | **NOT_VERIFIED** | §8 |

## 11. Commits, binários e comandos

Commits locais (branch `implementation/ss1-mesh-muscl-countercurrent-20261123`, base `cf746ef`; sem push):

| Commit | Conteúdo |
|---|---|
| `7d34420` | feat(diag): linearização semidiscreta opt-in (`scr/main.f90`) e ferramentas |
| `e6ba7b7` | docs(ss1): este relatório, handoff e evidência leve |
| HEAD | docs: registro dos hashes |

Binários em `RES/bin/` (não versionados):

| Binário | Origem | SHA-256 |
|---|---|---|
| `prims_f_cf746ef` | base, sem alterações | `91d52b4485ac092eea24eb3d78747cad3bf7911576f97c380447796a91f1c655` |
| `prims_f_final_candidate` | com o diagnóstico opt-in (= `prims_f_lin_dirty` final) | `afca0fcd2b10901df40b4604a19b98aed8abe3ce827513b633da0e9869954fc4` |

Todas as campanhas transientes usaram `prims_f_cf746ef`; as linearizações usaram o binário com o
diagnóstico.

Comandos (worktree; `D=validation/diagnostics/ss1_mesh_20261123`, `RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123`):

```bash
make -j4 FC=gfortran LIBS='-llapack -lblas' && make check_all FC=gfortran LIBS='-llapack -lblas' && make test
PYTHONPATH=scripts python3 -m unittest discover -s tests -p 'test_*.py'
# caso derivado do deck da rodada 6 (T1 + LIQUID_BRIDGE + IMPLICIT, Δt_max 0,125 s):
$D/run_case.sh NOME MAX_WALL_S chave=valor ...
# estacionário discreto, IC perturbada, transiente:
$D/run_case.sh SS_N101 7200 nodes=101 n_riser=101 perturbation_amplitude=0.0 dt_start_s=1.0e4 dt_max_s=1.0e4 time_dim=3.0e4
python3 $D/ckpt_to_u.py $RES/runs/SS_N101/checkpoint.dat U_ss.txt
$D/run_case.sh SSX_N101 3600 nodes=101 n_riser=101 initial_u_file="'U_ss.txt'" time_dim=0.01 field_interval_s=1.0
python3 validation/diagnostics/p0p1c_20261119/make_perturbed_ic.py $RES/runs/SSX_N101 250.0 2.0 343.0 U.txt U.json
$D/run_case.sh P250_N101 21600 nodes=101 n_riser=101 initial_u_file="'U.txt'" time_dim=130.0
# linearização e espectro:
PRIMS_LINEARIZATION_OUT=LIN_N101.bin bin/prims_f deck_com_initial_u_file_dp0.nml
python3 $D/linear_spectrum.py spectrum.json LIN_N51.bin LIN_N101.bin LIN_N201.bin
# análises:
python3 $D/monitor_compare.py out.json A=run_a B=run_b ...
python3 $D/interval_metrics.py out.json A=run_a ...
python3 $D/geometry_audit.py out.json N51=run ...
python3 $D/repro_compare.py run_novo monitor_ref.csv.gz 20 out.json
python3 $D/h7_floor_prototype.py out.json
```

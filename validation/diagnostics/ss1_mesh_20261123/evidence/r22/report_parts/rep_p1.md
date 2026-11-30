## 3. P1 — Robustez numérica

Cada falha da rodada 21 foi **reproduzida a partir do seu restart com as opções originais** antes de qualquer
alteração, a causa foi localizada com um binário de depuração construído numa cópia das fontes (nunca usado em
campanha) e a correção é uma opção nova, desligada por padrão. Nenhuma correção usa piso, recorte, remoção de
massa ou relaxamento de tolerância; as recusas originais continuam valendo quando a opção está desligada.

| Falha (R21) | Fixture | Causa demonstrada | Opção (padrão → nova) | Resultado na fixture |
|---|---|---|---|---|
| 3133, N101 BDF2, 113,84 s | `r21/DOE_B_N101/restart.dat` (`X3133_REPRO`) | passo de saída da frente do riser: traço líquido na saída durante o passo inteiro | `riser_head_exit` NONE → `REMAP` | passa (@XB@) |
| 6204, N101 BDF2+MUSCL, 115,23 s | `XD_N101_FIX/restart_step916.dat` (`X6204_DBG2`) | chute inicial da secante da decomposição na lacuna de Froude de Bendiksen | `front_split_start` CELL → `ROBUST` | passa (125 s; 396 partidas alternativas) |
| 6200, Δt 0,015625 s, 24,47 s (Euler) e 24,38 s (BDF2) | `r21/TR_A_N51_dt0.015625_T40`, `TR_B_N51_dt0.015625` | referência da frente (traço da junção) cai abaixo do conteúdo de gás da célula: não é cruzamento | `riser_head_dissolve` NO_LIQUID → `NO_JUMP` | @X6200@ |
| 9623, BDF2 Δt 0,125 s, 28,398 s | `r21/TR_B_N51_dt0.125/restart.dat` (`X9623_REPRO`, `X9623_DBG`) | componente gasosa do autovetor acústico é arredondamento em U2 = 1,5·10⁻³⁹ | `eigen_gas_row` LAPACK → `STRUCTURED` | passa (60 s, `X9623_SGR2`) |

### 3.1 Saída da frente do riser e refluxo (P1.1)

**O 3133 da N101 não é refluxo.** Os campos antes da parada mostram a frente de gás chegando ao topo, no
primeiro blowdown, com um pico estreito de vazio logo atrás dela (α_B = 0,53–0,55 em N101 com BDF2; 0,62 com
BDF2 + MUSCL; com Euler, α_B ≈ 0,05 em N51 e em N101), produzido pelo BDF2, que não é monótono (§4.4). Com
`riser_head_outlet='TRACE'` a face de saída vê o traço líquido enquanto a frente está na última célula — durante
o **passo inteiro**, mesmo quando a frente cruza a face no meio dele. No passo 1860 a parte líquida tinha 19,6 mm
e a frente andou 105 mm: a face só deveria ver líquido em 19 % do passo. O líquido retirado em excesso levou a
célula de saída de α ≈ 0,5 para 0,85, além do ponto singular do fechamento de Bendiksen (α C₀ = 1), com
u_l = −2,0 m/s; a análise espectral do contorno recusou o estado (133 = espectro inválido).

Nas faces internas o mesmo excesso é desfeito pelo remapeamento conservativo do cruzamento. Na saída não havia
célula seguinte. A integral exata do fluxo de saída no passo é

  τ F_L + (Δt − τ) F_B = Δt F_L − (Δt − τ)(F_L − F_B) = Δt F_L − (Δt − τ) s (U_L − U_B),

pela condição de Rankine–Hugoniot da frente (F_L − F_B = s (U_L − U_B)), e (Δt − τ) s = |φ| Δx é o avanço além
da face. Como a média da célula é U = U_B + φ (U_L − U_B), a correção é exatamente **U := U_B**: o mesmo
remapeamento de `riser_move`, com a célula além da face fora do domínio. `riser_head_exit='REMAP'` faz isso,
registra a quantidade em `riser_head_exit.csv` (com os resíduos de Rankine–Hugoniot do par usado) e ela aparece
na coluna de bookkeeping do balanço global como correção da integral do fluxo de saída. Não é remoção nem
criação de massa: é líquido que não saiu.

@EXIT_TABLE@

**Refluxo verdadeiro: contorno de reservatório (EXPERIMENTAL).** Na saída, a característica acústica u − c
sempre entra (1 dado: P_s). Quando a onda de vazio λ₂ também entra são necessários 2 dados; o segundo é a
composição do fluido do reservatório. `outlet_backflow='RESERVOIR'` exige `outlet_reservoir_alpha` ∈ (0,1) (não
há valor padrão) e constrói o estado da face com P_s, α do reservatório e o fluxo volumétrico j do candidato de
saída, de modo que os dois fluxos de massa são contínuos onde a onda de vazio para; o estado só é usado se o seu
próprio espectro também tiver duas características entrando, senão a recusa original (132) permanece.

@RESERVOIR_TABLE@

Limites encontrados: (i) uma composição de gás quase puro (α = 0,95) está fora do domínio regular do fechamento
de Bendiksen (α C₀ > 1) e é recusada (133); (ii) a sequência saída → refluxo → saída **não pôde ser fechada**:
como o riser está quase cheio de líquido, j é praticamente uniforme ao longo dele e a inversão no topo chega à
junção em menos de 0,1 s, onde o solver T1/H4/H7 recusa a configuração de ondas (3621: exige λ₂, λ₃ > 0 no
riser). O bloqueio para refluxo real é a junção, não o contorno de saída. **No SS1 não ocorre refluxo na saída
em nenhuma corrida desta rodada** (j_l mínimo na saída > 0; §5).

### 3.2 Decomposição da célula da frente (P1.2)

A decomposição com Rankine–Hugoniot resolve uma equação escalar g(m_S) = 0 para o momento da parte de mistura,
por secante iniciada no momento da média da célula. Esse valor não é um estado da parte de mistura: numa
célula 81 % líquida, a mistura (α_B = 0,51, metade da densidade) recebe o dobro da velocidade, u_l = 1,71 m/s,
u_g = 3,46 m/s, j = 2,60 m/s, Fr_j = 3,62. No ramo Fr ≥ 3,5 de Bendiksen o mesmo momento dá j = 2,46 m/s,
Fr_j = 3,42: nenhum dos dois ramos é consistente (a lacuna do fechamento descontínuo, já conhecida da rodada
15), a recuperação de velocidades devolve "sem raiz" e a decomposição era dada como inexistente. A raiz existe
(j_S ≈ velocidade do líquido à frente, ≈ 0,9 m/s, Fr ≈ 1,3). `front_split_start='ROBUST'` troca o ponto de
partida não avaliável pelo próximo avaliável de (1−α) m, (1−α) m/2, 0 e, se um iterado cair na lacuna, divide o
passo ao meio em direção ao último ponto avaliável (≤ 40 vezes). A equação, a tolerância (10⁻¹⁰ relativo) e a
raiz aceita não mudam; sem caminho avaliável a falha continua sendo reportada. Não há redução de ordem: a
reconstrução MUSCL não é tocada (as faces de células rastreadas já eram de primeira ordem).

### 3.3 Formação do selo com Δt pequeno (P1.3)

Em 24,4 s (primeiro desbloqueio da partida) um filete marginal de gás passa pela junção por poucos passos; a
frente é criada na célula da base com α_B = 0,0275 e, 1,3 ms depois, a junção quase fecha e o traço cai para
α_B = 0,0013, abaixo do vazio médio já presente na célula (0,005). A decomposição (α_B | líquido) passa a exigir
φ = 1 − w/α_B = −3,06, fora do intervalo (−1, 2) de "no máximo uma face por passo": status 6200, em qualquer Δt
(não é cinemático: a frente andou 0,7 mm, 0,3 % da célula). Com Δt maior o mesmo filete é difundido e o caso
cai na dissolução `NO_LIQUID` da rodada 20. `riser_head_dissolve='NO_JUMP'` acrescenta um critério sem
parâmetro: φ ≤ −1 **e** s Δt < Δx (a frente não pode ter cruzado uma célula inteira) ⇒ a referência não é o
estado atrás da frente, o salto (α_B | líquido) não existe; a frente deixa de ser rastreada e nenhum estado é
alterado. Um φ ≤ −1 com s Δt ≥ Δx continua recusado (6200) e o passo é refeito com Δt menor.

@X6200_TABLE@

### 3.4 Ponte líquida quase degenerada e fluxo gasoso (P1.4, P1.5)

O estado da falha 9623 não é degenerado pela largura da ponte (φ = 8,9·10⁻⁵): o solve da junção
(líquido | riser, incógnitas p_L*, p_M) tem resíduo **linear** ao longo da direção de Newton e o passo completo
o anula, mas qualquer passo positivo, até 10⁻⁹ dele, falha na avaliação. A célula da base do riser tem
U2 = 1,5·10⁻³⁹; a curva acústica linearizada U_M = U_R + Δp r₃/(∇p·r₃) usa o autovetor do `dgeev`, cuja
componente gasosa tem erro absoluto ε|r| ~ 10⁻¹⁶ (o QR deflaciona acoplamentos abaixo de ε‖A‖), muito maior
que o valor verdadeiro, proporcional a U2. Para um dos sinais de Δp a massa de gás fica negativa. Não há
raiz múltipla nem troca de ramo: a raiz de Newton é a única do sistema linear.

A linha do gás de A = ∂F/∂U é A(2,:) = u_g e₂ + U2 ∇u_g, já montada nessa forma fatorada por `DFduj`. Para
um autopar (λ, r) com λ ≠ A₂₂ vale a identidade exata

  r₂ = (A₂₁ r₁ + A₂₃ r₃)/(λ − A₂₂),

que `eigen_gas_row='STRUCTURED'` usa para os dois autovetores acústicos (o da onda de vazio, com r₂ = O(1), é
mantido), com a inversa L = R⁻¹ por cofatores (cada entrada é soma de dois produtos de entradas de R, o que
preserva a escala ∝ U2; a eliminação gaussiana não garante isso). Em aritmética exata os autopares são os
mesmos. É a mesma causa do "piso de arredondamento" do fluxo gasoso de Roe das rodadas 19–21: a linha do gás de
|A| = R|Λ|L tinha entradas fora da diagonal com erro absoluto ~10⁻¹⁶ em vez de O(U2).

**Referência independente** (`r22_eigen_reference.py`, mpmath, 60 dígitos; a matriz em dupla precisão é tomada
como exata; autovetor = produto vetorial de duas linhas de A − λI):

@EIGEN_TABLE@

@FLUX_TABLE@

Limite do método: as outras linhas de |A| têm erro relativo ~10⁻⁹ nos dois modos (condicionamento de R em
baixo Mach), inalterado. O erro local do gás ε_g monitorado por `gas_residual_scale='FLUX'` continua disponível
em `run_status.txt` (faixas de U2).

### 3.5 Jacobianos (P1.6)

- **Coluna U3 da célula da frente do riser (célula 64, passo 832 de `r20/GBC_N51`).** Hipótese testada: erro da
  diferença central interna de `front_cell_jac` (passo relativo 10⁻⁶), que é como a coluna "analítica" dessa
  célula é montada. Três binários com passo interno 10⁻⁵, 10⁻⁶ e 10⁻⁷ deram o mesmo resultado na auditoria:

@JAC_TABLE@

  A hipótese está **refutada** (o valor não depende do passo interno). O dado decisivo é outro: nos passos de
  auditoria ≤ 10⁻⁸ a diferença (5,8·10⁻⁶ e 7,8·10⁻⁶) é **menor que a estimativa de erro da própria referência**
  (1,6·10⁻⁵ e 3,4·10⁻⁴), e no passo resolvido (10⁻⁵, erro da referência 7·10⁻⁶) a coluna concorda em 7·10⁻⁸.
  Não há defeito demonstrado nessa coluna. Por que a diferença não cresce como 1/h, como nas colunas vizinhas,
  fica **NOT_VERIFIED** (candidato: erro de término da secante da decomposição, amplitude ~10⁻¹⁴, determinístico
  em pequena escala). A verificação em precisão quádrupla dessa célula exige ler um restart binário de dupla
  precisão no binário quádruplo, o que não existe.
- **Auditoria quádrupla com MUSCL:** não executada nesta rodada (**NOT_VERIFIED**, sem evidência nova); as 37
  colunas de gás evanescente verificadas na R21 permanecem válidas (o caminho padrão é idêntico bit a bit).
- **Contorno com refluxo, EOS isotérmica:** o Jacobiano do contorno é por diferenças do próprio fluxo de
  contorno (inclui o ramo `RESERVOIR`, não suave na troca de ramo); a EOS entra só por `cfg%nCg`.

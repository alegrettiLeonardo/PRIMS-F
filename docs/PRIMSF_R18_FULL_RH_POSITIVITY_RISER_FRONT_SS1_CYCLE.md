# PRIMS-F — Rodada 18: Rankine–Hugoniot completo, fluxo de gás com positividade e frente de penetração no riser

Data: 25/11/2026. Branch `implementation/ss1-mesh-muscl-countercurrent-20261123`, mesmo worktree.
Sem push, MR ou merge; `main` (`f3717dd`) e PR #5 intocados. Binário final `ec1049bffe62c3e2…` (`prims_f_r18_final`).

## 1. Resultado

**O caso SS1 com riser Bendiksen chega a um ciclo-limite de severe slugging.** É o primeiro da campanha. A formulação
é a de Burr: um único domínio conservativo, drift-flux, massa das duas fases e momento da mistura com inércia. Todas
as novidades são opções desligadas por padrão.

| Malha, variante | Ciclos | Período (s) | Selado (s) | x máx. (m) | ΔP fim do oleoduto (bar) | Massa (kg) |
|---|---|---|---|---|---|---|
| N51, fluxo limitado | 6 | 69,71 | 51,25 | 3,14 | 0,256 | 2e-11 |
| N51, fluxo limitado + R-H completo | 6 | 69,73 | 51,32 | 3,14 | 0,256 | 2e-11 |
| N51, limitado + frente de penetração | 6 | 70,89 | 52,44 | 3,23 | 0,262 | 2e-11 |
| N51, limitado + frente de penetração + R-H | 6 | 71,00 | 52,54 | 3,24 | 0,262 | 2e-11 |
| N101 limitado + frente de penetração | 5 | 71,39 | 52,81 | 3,33 | 0,265 | 5e-12 |
| N201 limitado + frente de penetração | 5 | 72,09 | 53,44 | 3,43 | 0,269 | 3e-12 |

Médias dos três últimos ciclos de cada corrida. Massa: maior desvio do balanço de líquido da corrida.

Referências do caso (Baliño, Burr e Nemoto 2010, Tabela 3, caso 2): experimento 85,6 s e 0,51 bar; modelo publicado
80,4 s, 0,22 bar e x máx. 2,92 m. O período calculado é cerca de 17 % menor que o experimental e 11 a 12 % menor que o do modelo
publicado; a amplitude no fim do oleoduto (0,26 bar) fica entre a do modelo publicado e a experimental. **Nada foi ajustado para aproximar esses números**, e a diferença não foi
investigada nesta rodada. O fechamento do riser é o de Bendiksen, que o deck marca como não qualificado para o selo
(`junction_seal_unqualified_riser=.true.`); com Chexal a recusa 1071 da rodada 15 continua antes do primeiro ciclo.

Respostas aos itens da autorização:

1. **Rankine–Hugoniot completo na frente do oleoduto.** Implementado (`front_momentum_jump='RANKINE_HUGONIOT'`). O
   resíduo da condição de salto do momento cai de 250–550 Pa para ~3e-7 Pa. O efeito no ciclo é de 0,02 s no período.
2. **Falha de Roe em 61,29 s.** Diagnosticada e resolvida com um fluxo de gás conservativo que respeita o limite da
   célula doadora e mantém Roe sempre que Roe o respeita (`gas_flux_positivity='LIMITED'`).
3. **Cauda de gás no riser.** O campo de vazio com Bendiksen é linearmente degenerado (contato). Mas a cauda do SS1
   **não é uma descontinuidade**: o gás na junção cai continuamente a zero antes do selo e a cauda é uma rampa.
   Rastreá-la como frente nítida falha (testado). Ela fica a cargo do fluxo com positividade.
4. **Frente de penetração de gás.** É uma descontinuidade de contato real (0 → 0,053 em um passo) e foi rastreada
   (`riser_front='HEAD'`), com a mesma reconstrução e o mesmo remapeamento da frente do oleoduto.
5. **Comparação.** Rastreamento sozinho no riser não é viável (item 3). Só positividade funciona em N51 e para na
   segunda reabertura em N101 e N201. Positividade com a frente de penetração rastreada funciona em N51 e N101; N201
   e N401 estão descritos na Seção 7.

## 2. P0 — Rankine–Hugoniot completo na frente do oleoduto

Na rodada 17 os dois trechos da célula de frente estavam à mesma pressão. Agora o trecho líquido tem pressão própria.
Com M = (1−α_S) ρ_lS (u_l − ṡ) o fluxo de massa de líquido relativo à frente:

    gás:       α_S ρ_g (u_g − ṡ) = 0
    líquido:   ρ_L (u_L − ṡ) = M
    momento:   π_P (p_L − p_S) = M (u_l − u_L)           (salto de pressão dinâmica, ≥ 0)

e as três médias da célula, (1−φ)U_S + φU_L = U:

    U2 = (1−φ) α_S ρ_g(p_S)
    U1 = ρ_l(p_S) [1 − α_S(1−φ)] + φ (p_L − p_S)/c_l²
    U3 = (1−φ) m_S + φ ρ_L u_L

São cinco incógnitas (p_S, φ, m_S, p_L, u_L) e cinco equações, com ṡ = u_g e u_l dados pelo fechamento em U_S. A
solução é um ponto fixo em d = p_L − p_S, cujo efeito nas massas é d/(ρ_l c_l²) ~ 1e-7: converge em 2 a 3 iterações.
Como o par (U_S, U_L) satisfaz as três condições de salto e reproduz as três médias, a célula de frente é um trecho
de solução fraca exata e o momento é conservado sem resíduo.

| Corrida SS1 N51 até 61,3 s | Salto de momento máx. | Cruzamento | Posição final |
|---|---|---|---|
| pressão única (rodada 17) | 514 Pa | 57,432 s | 2,057 m em 61,293 s |
| R-H completo | 3e-7 Pa | 57,432 s | 2,069 m em 61,348 s |

Teste unitário: células fabricadas com o salto de pressão, para sete valores de φ incluindo 1,2 e −0,3; as três
condições de salto (momento a 1e-10 de π_P p) e as três médias (1e-12).

O padrão de `SUBCELL` continua sendo a pressão única, para que as corridas da rodada 17 se reproduzam bit a bit.

## 3. P1 — Falha de Roe em 61,29 s e fluxo de gás com positividade

### 3.1 Diagnóstico

A opção `gas_flux_positivity='PROBE'` avalia o limitador sem alterar o fluxo. Na corrida da rodada 17 ele só seria
acionado nos seis últimos passos, todos na face entre as células 54 e 55 (base do riser). No passo que falha:

| Grandeza na face 54\|55 em 61,2928 s | Valor |
|---|---|
| gás na célula doadora (54) | 2,1e-23 kg/m³ |
| gás na célula vizinha (55) | 1,5e-13 kg/m³ |
| fluxo de gás de Roe | 8,3e-16 kg/m²s |
| fluxo de gás upwind | 1,7e-23 kg/m²s |
| limite da doadora β U2 (β = 1498 m/s) | 3,2e-20 kg/m²s |
| peso de Roe admissível ψ | 3,8e-5 |

O fluxo de Roe tira da célula 54 vinte e seis mil vezes mais gás do que o limite permite. Euler implícito passa a pedir
massa de gás negativa, a busca linear com positividade reduz o passo de Newton a 1e-14 e Δt colapsa.

### 3.2 Limite assintótico de gás evanescente

No Jacobiano do modelo drift-flux (Flåtten e Munkejord 2006, Eq. 45, variáveis m_g, m_l, I), a linha do fluxo de gás é

    (1/ϱ) [ m_g m_l μ_g + ζ m_l v_g ,  m_g m_l μ_l − m_g v_l ,  m_g ],      ϱ = m_g + ζ m_l.

Quando m_g → 0 ela tende a (v_g, 0, 0): o vetor do gás é autovetor à esquerda com autovalor v_g, e a equação do gás
desacopla em ∂_t m_g + ∂_x(m_g v_g) = 0, com v_g dado pelo estado do líquido. O fluxo exato desse limite é o da
célula doadora. Na matriz de Roe os termos de acoplamento da linha do gás são proporcionais ao m_g **médio** das duas
células e multiplicam os saltos de líquido e de momento. Quando a doadora tem dez ordens de grandeza menos gás que a
vizinha, esses termos deixam de ser limitados pelo conteúdo da doadora. É o que a tabela acima mostra.

O artigo não trata a transição para fase única com gás exatamente evanescente: o seu teste de tubo parte de
α_g = 1e-5 e mantém 1e-8 kg/s de gás na entrada.

### 3.3 Fluxo limitado

Para cada face de Roe, com β o raio espectral da face:

    F2_up  = max(F2(U_L), 0) + min(F2(U_R), 0)            (upwind por célula doadora)
    admissível:  −β U2_R ≤ F2 ≤ β U2_L
    F2* = F2_up + ψ (F2_Roe − F2_up),   ψ = 1 se F2_Roe é admissível; senão o maior ψ que o torna admissível.

- **Conservativo:** um único fluxo por face. Massa de líquido e momento continuam com Roe.
- **Positividade:** F2* = c_L U2_L − c_R U2_R com 0 ≤ c ≤ β, logo Euler implícito dá
  U2ⁿ⁺¹ (1 + 2βΔt/Δs) ≥ U2ⁿ > 0 para qualquer Δt.
- **Roe nas regiões regulares:** o limite vale mil vezes o fluxo upwind típico (β é a velocidade acústica), então ψ = 1
  fora da cauda evanescente. Na corrida de 500 s só com fluxo limitado ele atua em 81 de 4228 passos, todos na face da base do riser. Com a
  frente de penetração rastreada atua também na face logo acima dela enquanto ela sobe (570 de 4160 passos em N51).
- Sem recorte, sem piso, sem remoção de massa: nenhum estado é alterado. Tolerâncias inalteradas.
- Jacobiano: linha do gás ψ·(linha de Roe) + (1−ψ)·(linha upwind, analítica); a derivada de ψ não é carregada.

### 3.4 Outras três falhas de fase evanescente, encontradas em sequência

Com o fluxo limitado a corrida passou de 61,3 s e expôs, uma a uma, três falhas que não são do fluxo:

| Parada | Causa | Opção |
|---|---|---|
| Δt ~ 0,005 s de 61 a 87 s | uma massa de gás de 1e-23 encurta o passo de Newton do domínio inteiro (regra dos 90 %) | `newton_gas_update='EXPONENTIAL'`: massa de gás decrescente atualizada como U2·exp(λ dU2/U2) |
| 86,8 s, status 3090 | Jacobiano por diferenças do contorno de saída: o passo ≤ 0,2·U2 cai abaixo do arredondamento quando U2 < 4e-22 | `boundary_jacobian_u2='FORWARD'`: estêncil unilateral para o lado de mais gás quando U2 < 1e-12 |
| 96,9 s, reabertura | Jacobiano da junção em relação ao gás do riser com passo relativo sobre 1e-25 | `junction_seal_ijac_u2='PRESSURE'` (já existia, rodada 12) |

Com a atualização multiplicativa a corrida até cerca de 90 s cai de cerca de 4800 para cerca de 770 passos. Nenhuma das três altera estados ou
tolerâncias; a primeira muda o caminho do Newton, as outras duas só o Jacobiano.

## 4. P2 — Estrutura característica da cauda de gás

### 4.1 O campo

`tail_wave_structure.f90` usa o Jacobiano do próprio solver em 24 estados do riser por fechamento (α de 0,02 a 0,5,
u_l de 0,4 e 1,2 m/s, três inclinações). Para cada campo k, N_k = d ln|λ_k| / d ln q ao longo da sua curva integral
(q = α para o campo de vazio, q = p para os acústicos). N = 0 é linearmente degenerado.

| Fechamento do riser | máx. \|λ₂ − u_g\| | N₂ | \|N₁\|, \|N₃\| | variação de λ₂ na curva até α→0 | fim da curva contra o estado líquido de R-H |
|---|---|---|---|---|---|
| Bendiksen | 4e-7 m/s | −6e-7 a −1e-9 | ≥ 0,78 | 2e-7 (relativa) | 4e-7 m/s e 2e-4 Pa |
| Bhagwat | 0,11 m/s | −0,31 a −0,001 | ≥ 0,79 | 0,20 (relativa) | 2e-5 m/s e 1,6 Pa |

Com Bendiksen o campo de vazio é linearmente degenerado, λ₂ = u_g, e a curva integral até líquido puro coincide com o
estado dado pelas três condições de salto: uma descontinuidade nesse campo é um contato. Isso concorda com o Apêndice A
de Flåtten e Munkejord (2006): para Zuber–Findlay com líquido incompressível os autovalores são exatamente
λ₁ = v_g e λ₂,₃ = u ± c. Com Bhagwat o campo é genuinamente não linear (a cauda seria um choque e a frente de
penetração uma rarefação), e por isso o rastreamento no riser só é aceito com Bendiksen.

### 4.2 A cauda do SS1 não é uma descontinuidade

Antes do selo o gás que passa pela junção cai continuamente a zero:

| t (s) | 44,1 | 47,1 | 49,1 | 50,1 | 51,1 | 51,56 (selo) |
|---|---|---|---|---|---|---|
| α no traço do riser da junção | 0,230 | 0,219 | 0,152 | 0,098 | 0,031 | 0 |

No selo o riser tem uma rampa: α = 0,011 na primeira célula, 0,039 na terceira, 0,099 na oitava, 0,25 no topo. Um
campo linearmente degenerado transporta esse perfil sem torná-lo íngreme. Não há salto na borda inferior do gás.

A tentativa de rastreá-la como frente nítida (patch `patch18d.py`, corridas `FT18_A` e `FT18_B`, guardados como
evidência) falha 0,3 s depois do selo: a fração de vazio de referência, tomada da célula de cima, cai de 1,4 % para
0,06 % e a reconstrução deixa de fazer sentido (status 6200). **Não foi incorporada ao código.**

### 4.3 A frente de penetração é uma descontinuidade

Na reabertura a junção passa de zero a α = 0,053 em um passo (96,9 s) e depois sobe devagar (0,076 em 2,5 s). Sem
rastreamento essa frente fica espalhada por cinco a oito células em 0,4 s.

## 5. P3 — Frente de penetração rastreada no riser

`riser_front='HEAD'` (exige `SUBCELL`, fluxo limitado e riser Bendiksen). Quando a frente do oleoduto chega à junção,
a célula da base do riser passa a ser reconstruída como mistura embaixo e líquido em cima, sempre com as três
condições de salto. A fração de vazio de referência é a do traço do riser da junção enquanto a frente está na base,
e a da célula de baixo depois. Cruzamentos de face são o mesmo remapeamento conservativo. As células à frente são
células comuns do riser: o gás evanescente delas nunca é removido, e a face entre a parte líquida da célula de frente
e a vizinha usa o fluxo limitado.

No primeiro ciclo de N51 a frente é criada em 96,90 s, cruza as 50 faces do riser a 1,01–1,46 m/s (o gás expande ao
subir) e sai pelo topo em 107,87 s.

Há um ganho de robustez que não era o objetivo: com a frente rastreada, o estado do riser visto pela junção na
reabertura tem α finito. Sem ela, a busca de raiz da solução H4 parte de α ~ 1e-22 e falha na segunda reabertura em
N101 (169,3 s) e N201 (99,7 s), com status 9623. A opção `junction_h4_start='EXPAND'` (recomeçar a busca do primeiro
z resolúvel de 1e-3·4ᵏ) foi implementada e **não resolveu** esses dois casos; fica no código, desligada.

## 6. Comparação em N51 (Euler implícito, Δt ≤ 0,125 s)

| Variante | Resultado |
|---|---|
| rastreamento no riser sem fluxo limitado (cauda e frente) | inviável: a cauda é uma rampa; falha 0,3 s após o selo |
| fluxo limitado | 6 ciclos em 500 s; período 69,71 s; x máx. 3,14 m; ΔP 0,256 bar |
| fluxo limitado + R-H completo | 69,73 s; 3,14 m; 0,256 bar |
| fluxo limitado + frente de penetração | 70,89 s; 3,23 m; 0,262 bar |
| fluxo limitado + frente de penetração + R-H completo | 71,00 s; 3,24 m; 0,262 bar |

Rastrear a frente de penetração aumenta o período em 1,2 s (1,7 %) e x máx. em 0,10 m. O salto de pressão dinâmica
altera o período em 0,1 s ou menos.

![ciclos em N51](../validation/diagnostics/ss1_mesh_20261123/evidence/r18/fig/cycles_n51.png)

Pressão no fim do oleoduto e distância da frente à junção nas quatro variantes de N51.

## 7. Malhas

Deck `B14_BEN_N101` e decks `DLT_N201`/`DLT_N401` com riser Bendiksen; cada malha parte do seu estado estacionário
discreto mais a semente de 250 Pa. Variante: fluxo limitado + frente de penetração + opções de fase evanescente.

| Malha | Fim | Ciclos | Período (s) | x máx. (m) | ΔP (bar) | Passos aceitos / rejeitados |
|---|---|---|---|---|---|---|
| N51 | COMPLETED em 500 s | 6 | 70,89 | 3,23 | 0,262 | 4160 / 48 |
| N101 | COMPLETED em 400 s | 5 | 71,39 | 3,33 | 0,265 | 4316 / 408 |
| N201 | COMPLETED em 400 s | 5 | 72,09 | 3,43 | 0,269 | 6747 / 1122 |

**Não há convergência de malha demonstrada.** De N51 para N101 o período sobe 0,50 s e de N101 para N201 sobe
0,70 s; x máx. cresce 0,10 m a cada refinamento e a amplitude 0,003 a 0,004 bar. Os incrementos não diminuem. O passo
de tempo máximo é o mesmo nas três malhas (0,125 s), então erro temporal e espacial não estão separados; isso fica
para a próxima rodada. O que se pode afirmar é que o ciclo existe nas três malhas e que as diferenças entre elas
são de 1 a 2 % no período e de 6 % em x máx.

O primeiro ciclo de N101 e N201 é diferente do de N51: há um selo curto em 25 s (2,4 a 3,5 s) antes do primeiro
ciclo completo. As médias da tabela são dos três últimos ciclos.

**N401** (`N401_HEAD`, mesma variante): em execução no fechamento desta rodada; às 08:45 de 25/11/2026 estava em
171 s de 400 s, com três selos e duas reaberturas, e Δt entre 0,01 e 0,05 s. Não há resultado de ciclo para N401
neste relatório. Saída em `RES/r18/runs/N401_HEAD`. O estado estacionário discreto de N401 com Bendiksen foi obtido
a partir do de N201 prolongado (`SS_BEN_N401b`, pressões estacionárias a 12 dígitos).

Variante só com fluxo limitado nas malhas finas (mesmas opções, sem `riser_front`):

| Corrida | Fim |
|---|---|
| `M18_N101` (sem `junction_h4_start`) | 169,29 s, segunda reabertura, status 9623 |
| `N101_POS` (com `junction_h4_start='EXPAND'`) | 169,29 s, segunda reabertura, status 9623 |
| `N201_POS` (com `EXPAND`) | 99,74 s, segunda reabertura, status 9624 |

Uma primeira tentativa de N401 só com fluxo limitado (`M18_N401`) partiu de um estado estacionário que não tinha
convergido (`SS_BEN_N401`, parada em 7,85 s) e foi descartada; não é citada como evidência.

![ciclos nas três malhas](../validation/diagnostics/ss1_mesh_20261123/evidence/r18/fig/cycles_mesh.png)

Pressão no fim do oleoduto e distância da frente à junção em N51, N101 e N201 (fluxo limitado + frente de penetração).

## 8. Literatura consultada

- **Flåtten e Munkejord (2006)**, ESAIM: M2AN 40, 735–764 (cópia Numdam lida): modelo e Jacobiano (Eqs. 2–5, 45–47),
  condições de Roe, teste de tubo com transição para quase fase única, Apêndice A (autovalores para Zuber–Findlay
  com líquido incompressível, Eqs. 175–178). Usado nas Seções 3.2 e 4.1.
- **Evje e Flåtten (2007)**, SIAM J. Appl. Math. 67, 487–511: **não foi possível ler**. Os três endereços tentados
  devolveram 403 ou 502 e não achei cópia aberta. Nada neste relatório vem desse artigo; a estrutura do campo de
  vazio foi demonstrada numericamente com o Jacobiano do solver (Seção 4.1). Se houver um PDF, confiro as conclusões.

## 9. Regressão

| Verificação | Resultado |
|---|---|
| build release e `check_all` | release rc=0; check_all rc=0 |
| hash release / `check_all` | `ec1049bffe62c3e2…` / `bb7bca47a573210b…` |
| testes Fortran (`make test`) | PASS: 33/33 tests; `test_front_subcell` com 181 verificações |
| testes Python | Ran 123 tests in 0.327s: OK |
| testes de deck; de preflight | deck tests rc=0; preflight tests rc=0 Ran 16 tests in 1.012s  OK |
| regressões de CLI | CLI total=8 failed=0 |
| **comportamento padrão** contra `R0_N51_dt0.125_T20` | 11 arquivos idênticos byte a byte |
| opções das rodadas 10–13 | iguais bit a bit: ASM, CS, PW, DELTA, IJU2, MEMO, NEWTONG, SPLIT, BDF2, PICARD, COUPLED+SPLIT |
| riser Bendiksen com a frente na face, 30 s | BENDIKSEN fixed: r18 final == round-14 run R0q_BEN_T30_MEMO (bitwise) |
| `DYNAMIC_BURR` (rodada 16) | DYNAMIC_BURR fixture: r18 final == round-16 run FX16_BEN_DYN3 (monitor, checkpoint, junction, regime bitwise) |
| `SUBCELL` da rodada 17 | SUBCELL round 17: r18 final == S17H_BEN_SUB_N51 (monitor, checkpoint, junction, front bitwise) |
| corrida limitada do checkpoint `b551060` (500 s) | LIMITED checkpoint: r18 final == P18D_LIM of binary r18c (monitor, checkpoint, junction, front, limiter bitwise) |
| frente de penetração: binário final contra `r18f` | N51_HEAD vs HD18_C (binary r18f) bitwise=1; N51_HEAD_RH vs HD18_C_RH (binary r18f) bitwise=1 |

A recusa 1071, as tolerâncias, a EOS e os contornos não foram alterados.

## 10. Não feito e limites

- A diferença para o experimento (período 17 % menor, amplitude metade) não foi investigada. Não é validação.
- BDF2 não foi rodado; `SUBCELL` segue exigindo Euler implícito.
- Riser Chexal: sem alteração; a recusa 1071 ocorre antes do ciclo.
- A variante só com fluxo limitado não é robusta em N101/N201 (busca H4 com gás evanescente no riser).
- A referência de α da frente de penetração é defasada de um passo e de primeira ordem, como a da frente do oleoduto.
- A cauda de gás continua difundida numericamente (upwind de primeira ordem); só deixou de quebrar a positividade.
- **Defeito conhecido de diagnóstico:** os contadores que as rodadas 17 e 18 acrescentaram a `run_status.txt`
  (`front_*`, `gas_flux_*`, `riser_head_*`, `junction_h4_*`) ficaram dentro do bloco do BDF2 e não são escritos com
  Euler implícito. A tabela da Seção 3 do relatório da rodada 17 os lista como saída; isso não vale. Todas as
  contagens deste relatório vêm de `front.csv`, `riser_front.csv` e `gas_flux_limiter.csv`. A correção exige novo
  binário e nova regressão e ficou para a próxima rodada.
- Contracorrente inclinada: frente de trabalho independente, sem alteração nesta rodada.

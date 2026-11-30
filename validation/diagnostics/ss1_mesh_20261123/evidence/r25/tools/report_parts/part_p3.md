## 5. P3 — Robustez e convergência

### 5.1 GAS × limite acústico (P3.1) — positividade fundamentada; precisão assintótica NOT_VERIFIED

**Derivação.** Balanço discreto do gás na célula i (Euler implícito; com ALE, V e as faces móveis entram como
Vⁿ⁺¹U2ⁿ⁺¹ − VⁿU2ⁿ + Δt(G_{i+½} − G_{i−½}) = 0 com G = U2(u_g − w), e a GCL garante que um estado uniforme é preservado):

U2_iⁿ⁺¹ − U2_iⁿ + (Δt/Δx)(G_{i+½} − G_{i−½}) = 0.

O fluxo limitado da R18 escreve-se G_{i+½} = c⁺ U2_i − c⁻ U2_{i+1} com 0 ≤ c± ≤ β (combinação convexa ψ do fluxo de Roe
e do upwind, ψ escolhido para que o fluxo fique no intervalo [−β U2_{i+1}, β U2_i]). Substituindo:

U2_iⁿ⁺¹ [1 + (Δt/Δx)(c⁺_{i+½} + c⁻_{i−½})] = U2_iⁿ + (Δt/Δx)(c⁻_{i+½} U2_{i+1}ⁿ⁺¹ + c⁺_{i−½} U2_{i−1}ⁿ⁺¹),

isto é, a matriz do sistema do gás é uma M-matriz (diagonal dominante, fora da diagonal ≤ 0): **U2ⁿ⁺¹ ≥ 0 sempre que
U2ⁿ ≥ 0, para qualquer Δt**, desde que a solução convergida respeite o limite (é o que o fluxo ψ impõe). Com BDF2 o lado
direito ganha −γ(U2ⁿ − U2ⁿ⁻¹): a positividade só segue se (1 + γ)U2ⁿ − γU2ⁿ⁻¹ ≥ 0 — exatamente a admissibilidade de
histórico (`bdf2_admissibility='HISTORY'`, recuo para Euler). **Não é garantia global:** as faces de junção (T1/H4/H7,
`match`) e as frentes SUBCELL têm fluxos próprios fora do limitador; a positividade de face isolada não se estende a
elas.

**Por que WAVE drena e GAS não.** Célula sem entrada de gás com o limite ativo numa face: U2ⁿ⁺¹ = U2ⁿ/(1 + βΔt/Δx).
Com β = max(velocidade de onda, |u_g|) ≈ 380 Δx/Δt o gás cai 1/380 por passo — velocidade de transporte sem
significado físico (o fluxo de Roe da onda acústica, não o gás). Com `GAS`, β = max(|u_g,L|, |u_g,R|): o limite ainda
contém o fluxo upwind (|F2(U_L)| ≤ |u_g,L| U2_L), mantém a M-matriz e um limite ativo nunca transporta gás mais
depressa que o próprio gás (consistência). Distinção de velocidades: a velocidade física de transporte do gás é u_g
(ou u_g − w em ALE); a estrutura característica do Roe (λ ≈ u ± c) governa a dissipação, não o transporte de massa
de uma fase evanescente.

**Evidência numérica.** (i) Armadilha de underflow (§ 2.4): `GAS` sem nenhum underflow em 70 s; `WAVE` a partir de
55,94 s. (ii) R24: com `GAS` FLUX completa 650 s desde t = 0 (5 ciclos, 72,79 s, balanço 6·10⁻¹¹ kg) e FLUX e FLOOR dão o
mesmo ciclo. (iii) Efeito e custo (A/B isotérmico R24): +1,27 s (1,6 %) no período em N51/Δt 0,0625, 1105 rejeições
contra 1, 2× o tempo de parede; ΔP 0,208 contra 0,204 bar. O desvio do período sob refinamento (h, Δt) **não foi
medido** (campanhas pesadas bloqueadas, § 1): a precisão assintótica do `GAS` permanece NOT_VERIFIED e a opção fica
experimental, não padrão. Casos pedidos ainda não exercitados com `GAS`: refluxo, MUSCL, BDF2 longo, contornos
dinâmicos (este último só pela fixture desde t = 0 da R24).

### 5.2 RESERVOIR/3621 (P3.2) — NOT_VERIFIED (não executado nesta rodada)

Sem trabalho novo. Nota de topologia (P1.4/P1.7): o líquido devolvido ao riser por refluxo viria do S104 pela entrada
lateral superior; com o nível abaixo da entrada (setpoint a meio span) o refluxo seria de gás, não homogêneo — a
composição externa de `outlet_backflow='RESERVOIR'` (α_reservatório fixo) não representa essa conexão.

### 5.3 Jacobiano em quádrupla (P3.3) — NOT_VERIFIED

Não executado. O Jacobiano dos equipamentos e controladores foi auditado por DF em dupla (§ 2.3: 1,24·10⁻⁶ contra erro
da referência 3,3·10⁻⁵); a referência em quádrupla dos novos ramos (controladores, linha de gás, saturação) fica pendente.

### 5.4 Refinamento temporal N101 (P3.4) — NOT_VERIFIED (checkpoint válido, campanha pesada bloqueada)

O restart da corrida `H2_F_N101_dt0.03125` interrompida em 137 s existe (`restart_step*.dat` com marca de fim). A
retomada até 650 s é uma campanha pesada (N101, BDF2, Δt 0,03125: horas); pelo critério do guarda (C: ≥ ≈ 12 GB com a pior
taxa observada) ela não pôde começar nesta rodada (C: entre 3,3 e 12,9 GB, pagefile até 22,1 GB, § 1).

### 5.5 N401 (P3.5) — NOT_VERIFIED (mesmo motivo)

### 5.6 Convergência conjunta (P3.6) — EXPLORATORY (sem dados novos)

Sem novos níveis, o envelope da R24 se mantém: temporal em N51 bem determinado (Euler Richardson 77,89 s; BDF2 77,96 s),
espacial sem regime assintótico com Roe (ordem 0,47–0,62 até N201), BDF2/MUSCL N101 → N201 +0,015 s, **T∞ ≈ 78,8 ± 0,1 s
EXPLORATORY**, sem GCI. A contribuição numérica ao período está delimitada a ≈ ±0,5 s (diferença entre esquemas e
malhas até N201) e à amplitude < 2 %; ela não explica a diferença para o experimento (85,6 s, 0,51 bar), mas a
convergência conjunta formal continua não demonstrada (eventos, frentes, remapeamentos e limitadores de 1ª ordem).

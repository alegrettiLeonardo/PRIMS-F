## 4. P2 — Modelagem dinâmica acoplada

### 4.1 Sistema S104/S101 (P2.1) — PASS (implementado e conservativo; parâmetros de controle sintéticos)

Opção nova `separator_model='CRANFIELD'` (commit `52c2936`), ao lado dos modelos `CONSTANT` e `DYNAMIC` da R24, que não
mudaram (padrão byte-idêntico; § 7). Estados por vaso, SI, gás ideal isotérmico a T_s, líquido com a EOS do deck:

- S104: Ṁ_g4 = ṁ_g,riser − ṁ_gl; Ṁ_l4 = ṁ_l,riser − ṁ_V126; V_l4 = M_l4/ρ_l(p4); V_g4 = V_s − V_l4;
  p4 = M_g4 R T/V_g4; nível z = V⁻¹(V_l4) pela relação exata do § 3.3.
- Linha de gás S104 → S101: ṁ_gl = C_g Φ(p4, p1) (restrição isentrópica, crítica/subcrítica, antissimétrica: o gás pode
  voltar do S101 para o S104).
- S101: Ṁ_g1 = ṁ_gl − ṁ_vent; p1 = M_g1 R T/V_1 (V_1 constante: nível do S101 ideal, hipótese); vent para a
  atmosfera ṁ_vent = C_v y_P Φ(p1, p_atm).
- V126: ṁ_V126 = K_v y_L sgn(Δp) √(ρ_l |Δp|), Δp = p4 + ρ_l g (z + Δz) − p1 (Δz: fundo do S104 acima da entrada do S101).

Fluxos compartilhados com sinais opostos (face de saída ↔ S104, linha S104 ↔ S101); o pipe-riser vê o inventário do
sistema (M_g4 + M_g1, M_l4) e as descargas (vent e V126 — esta passada adiante pelo nível ideal do S101), de modo que o
balanço acoplado do solver não muda. Equilíbrio do deck (p4 = P_s, vazões médias, nível no setpoint, válvulas nas
aberturas dadas) fixa K_v, C_g, C_v e p_sp = P_s − Δp_linha: nada ajustado. Todos os parâmetros de controle, válvula e
volume são obrigatórios no deck (sem valores padrão escondidos).

**Acoplamento implícito.** Para uma pressão tentativa p4 (secante externa já existente da condensação estática da R24),
o resíduo resolve (1) o balanço de gás do S101 em p1 — estritamente crescente em p1 (inventário, abertura e vazão do vent
crescem; a vazão da linha diminui) — e (2) o balanço de líquido do S104 em M_l4 — estritamente crescente (nível → abertura
e carga) —, ambos por regula falsi de Illinois com salvaguarda de bisseção, e devolve o balanço de gás do S104. Todas as
EDOs (massas e estados dos controladores) usam o esquema do passo, x − xⁿ − γ(xⁿ − xⁿ⁻¹) − Δt_ef F(xⁿ⁺¹) = 0 (Euler: γ = 0).
O Jacobiano de contorno por DF contém dp4/dU (§ 2.3). Saídas: `cranfield.csv` (26 colunas por passo aceito), linha
`cranfield_final_*` no run_status, registro `CRANv001` no restart.

**Verificação** (`tests/test_cranfield_equipment.f90`, 136 417 verificações, 40/40 testes Fortran): volume exato a 4ε,
área = dV/dz, inversa nível(V) a 10⁻¹³ m; equilíbrio do deck como ponto fixo (resíduo a 64ε, p1 = p_sp, vazões das
válvulas = vazões do deck a 10⁻¹², persiste 50 passos); conservação do inventário a 3·10⁻¹⁶ (Euler) e 7·10⁻¹⁶ (BDF2)
durante golfada de 2,5× e surto de gás de 12×; ordem temporal com forçamento suave: Euler 0,996/0,92/1,00 e BDF2
2,03/2,00/2,01 (p4, p1, nível; erro do Euler em p1 troca de sinal em Δt ≈ 5 s); anti-windup (§ 4.2); inundação
reportada como `EQ_SEP_FLOODED` (nunca recortada); remapeamento de saída. **Achado:** quando o nível do S104 desce, o
colchão de gás expande, p4 cai abaixo de p1 e a linha de gás **inverte** (o gás volta do S101); a lei de orifício
(∝ √Δp) não é diferenciável em vazão nula e a ordem temporal das variáveis do gás degrada através dessas inversões —
não suavidade física, não regularizada. Na escala da bancada, uma golfada comprime o colchão do S104
(V_g ≈ 0,06 m³) a ≈ 1,2 kPa/s por cada 0,34 L/s de líquido acumulado, comparável à perda de carga da linha de gás.

### 4.2 Controle de nível PID (P2.2) — PASS

v = u₀ + K_p (e + x_I/T_i + T_d dε/dt), dε/dt = (e − ε)/T_f, e = (z − z₀ − sp·span)/span (ação direta);
u = min(1, max(0, v)) (curso físico da válvula); dx_I/dt = e + T_i/(K_p T_t)(u − v) (anti-windup por back-calculation,
T_t = T_i por padrão); dy/dt = (u − y)/τ (atuador; τ = 0: y = u). A equação implícita da integral é estritamente
crescente em x_I: sua raiz é a do ramo não saturado ou, se esse satura, a do ramo saturado — consistência provada e
verificada (resíduo a 8ε, v ≥ 1 ou ≤ 0 no ramo, continuidade de x_I através da fronteira de saturação a 10⁻⁸ relativo).
Anti-windup: 150 s com a válvula totalmente aberta deixam v = 1,025 contra o equilíbrio de back-calculation 1,020
(sem anti-windup a integral de e ≈ 0,3 em 150 s levaria v muito acima de 1). τ_L = 0 (controle ideal, restrição
algébrica da R24) não é um PID: continua disponível no modelo `DYNAMIC` e é distinto.

### 4.3 Controle de pressão do S101 (P2.3) — PASS (implementação e resposta) / fase: § 4.5

PI do mesmo tipo (T_i = 0: proporcional puro, alternativa compatível com um Masoneilan 2700 sem reset), ação direta
(p1 ↑ → abre o vent), erro em bar, curso [0,1], atuador de 1ª ordem; vent crítico/subcrítico para a atmosfera
(a 2,06 bar(a) a razão p_atm/p1 = 0,49 < 0,528: crítico). Interação S101–S104 pela linha de gás e pela carga da V126.

### 4.4 Identificabilidade (P2.4) — limitações demonstradas

1. **Conhecidos diretamente:** geometria do S104, topologia, modelos comerciais dos controladores e válvulas.
2. **Derivados da geometria:** V_s, relação nível–volume, span (0,50 m).
3. **Determinados pelo equilíbrio:** K_v y_eq, C_g (dado Δp_linha), C_v y_P,eq, p_sp. **Não** determinam a dinâmica.
4. **Resultado analítico (novo):** com válvula linear e sem saturação, ṁ_V126 = ṁ_ref (y/y_eq) √(Δp/Δp_eq) e
   y = y_eq + K_p(e + …) (u₀ = y_eq) dão ṁ_V126 = ṁ_ref [1 + (K_p/y_eq)(e + x_I/T_i + …)] √(Δp/Δp_eq): **só a razão
   K_p/y_eq entra** na dinâmica fora da saturação; K_p e y_eq são separáveis apenas por eventos de saturação
   (ṁ_max = ṁ_ref/y_eq √(…)). O mesmo vale para K_c/y_P,eq no vent. Logo, mesmo com séries perfeitas de nível e vazão,
   ganho e abertura de equilíbrio não são identificáveis separadamente sem saturação.
5. **Identificáveis por ensaios independentes (não publicados):** resposta ao degrau das malhas (Montgomery faz um
   teste de 10 min do controlador de pressão, p. 72, não registrado), decaimento de pressão do S101 (V_1), curva da V126.
6. **Não identificáveis com os dados disponíveis:** T_i, T_d, τ dos atuadores, V_1, Δz, Δp_linha, V_EG, setpoints. As
   séries da Fig. 10 do BBN (P_b, P_s, Q_g) não medem as entradas do S104 (vazões de saída do riser): identificar o
   S104/S101 por elas exigiria o próprio modelo do riser (circular). A matriz de sensibilidade dos § 4.5 (SVD) mostra
   quais combinações as saídas observadas distinguem.

## 3. P1 — Reconstrução da instalação experimental

### 3.1 Auditoria bibliográfica (P1.1) — PASS

Fonte lida diretamente: Montgomery, J. A. (2002), *Severe Slugging and Unstable Flows in an S-Shaped Riser*, tese de
doutorado, Cranfield University. Arquivo `Downloads/Montgomery_Thesis_2002.pdf` (e cópia idêntica "(1)"), SHA256
`d5a5db2f701e28437cd67a4571d8f5b338b8f3d358dc350d082bbbb3105aaaf0`, 270 páginas. **Página impressa = índice do PDF − 18**
(p. 47 = PDF 65). Texto extraído com pypdf (camada de OCR; tabelas rotacionadas do Ap. D1 ilegíveis); figuras 3.1,
3.6 e a Tabela 6.1 conferidas na imagem da página. Seções lidas integralmente: 2.7 (p. 45–46), 3.1–3.4 (p. 47–74),
6.1 (p. 161–163), observações e recomendações do cap. 6 (p. 185–186), 7.4 (p. 191–193), Ap. C (p. 226–228), Ap. F
(p. 250–252). Documentação de fabricantes: o manual do controlador Masoneilan 2700 não está publicado (o próprio
fórum control.com registra a indisponibilidade); o "Control and Readout 452+" não foi localizado. Nenhum valor nominal
de catálogo foi usado como ajuste da campanha.

**Tabela de parâmetros e proveniência** (CONFIRMED = lido na fonte; DERIVED = calculado de valores confirmados;
TRANSFER_HYPOTHESIS = valor de Montgomery cuja validade na campanha de Wordsworth/BBN não está provada; UNKNOWN):

| Parâmetro | Valor | Unidade | Fonte/página | Incerteza | Status |
|---|---|---|---|---|---|
| Three Phase Facility: pressão máxima | 25 | bar(g) | Mont. p. 47 | — | CONFIRMED |
| fluidos | ar, água (biocida), óleo BP 7269 | — | p. 47 | — | CONFIRMED |
| oleoduto: comprimento, inclinação | 57,4; −2 | m; ° | p. 52; BBN p. 652 | — | CONFIRMED (iguais nas duas fontes) |
| diâmetro interno | 52,5018 | mm | Ap. F p. 251 (2" sch 40, p. 52) | — | CONFIRMED |
| rugosidade | 0,1 (modelo de Mont.) / 4,6·10⁻⁵ (BBN) | mm / m | p. 251 / BBN p. 654 | fontes divergem | CONFIRMED (cada uma na sua fonte) |
| riser Lazy-S: altura, comprimento, perfil | 9,982; 18; Tab. 3.2 (31 pontos) | m | p. 52–53 | — | CONFIRMED (Lazy-S); **não** é a catenária do BBN (9,886/6,435 m) |
| topo: curva 90° + trecho horizontal | 3 | m | p. 53 | — | CONFIRMED (Lazy-S); catenária: UNKNOWN |
| S104: vertical, diâmetro interno | 0,5 | m | p. 53 | arredondado na fonte | CONFIRMED |
| S104: altura cilíndrica; altura de cada tampo semielipsoidal | 0,5; 0,0762 | m | p. 53 | — | CONFIRMED |
| S104: volume total πa²(H + 4b/3) | 0,11812 | m³ | § 3.3 | ±2 % se D e H arredondados ao cm | DERIVED |
| S104: entrada do riser | lateral, metade superior | — | Fig. 3.6 p. 52 | cota exata não informada | CONFIRMED (posição: UNKNOWN) |
| S104: medição de nível | d/p cell IDP10, 0–4,905 kPa | — | Tab. 3.3 p. 54 | — | CONFIRMED |
| S104: span de nível = 4,905 kPa/(ρ g) | 0,50 (= altura cilíndrica) | m água | — | — | DERIVED |
| S104: posição das tomadas, V_EG (eq. 3.30) | — | m, m³ | p. 68 (só simbólico) | — | UNKNOWN (hipótese: tomadas nas costuras do cilindro) |
| S104: controlador de nível | Control and Readout 452+, PID | — | p. 53 | — | CONFIRMED (modelo); ganhos, setpoint, ação: UNKNOWN |
| S104: válvula de líquido V126 | Masoneilan série 35002 Camflex, atuada | — | p. 53, 55, Fig. 3.6 | — | CONFIRMED; Cv, característica, atuador: UNKNOWN |
| FL4 (líquido de saída, a montante de V126) | ABB MagMaster, 0–21,6 / 0,36–36 m³/h | — | Tab. 3.3 / p. 55 | faixas divergem na fonte | CONFIRMED |
| FG3 (gás de saída) | Quadrina QFG/25B, 6–60 m³/h | — | p. 54–55 | abaixo da faixa a leitura é errática (p. 69) | CONFIRMED; balanço de gás só qualitativo (p. 69) |
| linha de gás S104 → recombinação → S101 | topologia | — | Fig. 3.6, Fig. 3.1, p. 53 | — | CONFIRMED |
| perda de carga da linha de gás na vazão média | ≈ 1–10 | Pa | estimativa: FG3 (≈ 25 mbar a Q_max) escalado com Q² | ordem de grandeza | DERIVED (estimativa) |
| desnível S104 → entrada do S101 | ≈ 8–10 | m | S104 no topo do riser (9,98 m); cota do S101: não informada | — | UNKNOWN (faixa DERIVED) |
| S101: separador trifásico horizontal com vertedouro | — | — | Fig. 3.1–3.3 p. 48–49 | — | CONFIRMED |
| S101: volume, volume de gás | — | m³ | não informado | — | UNKNOWN |
| S101: controle de pressão | Masoneilan 2700 + Camflex 35002 na saída de ar para a atmosfera | — | p. 49 | — | CONFIRMED (estrutura P ou PI: UNKNOWN) |
| S101: controle de pressão "lento" | ajuste prévio da válvula para a vazão esperada | — | p. 72 (passo 7) | qualitativo | CONFIRMED |
| S101: controle de nível | 2 × Masoneilan 12000 (interface e nível total) | — | p. 49 | — | CONFIRMED; dinâmica UNKNOWN |
| S101: pressão mínima de operação | 0,5 | bar(g) | p. 50 | — | CONFIRMED |
| acoplamento S101 → S104 | > 15 bar(g): atuação do nível do S101 perturba P_S104 até provocar blowdown | — | p. 73 | — | CONFIRMED (evidência de acoplamento) |
| variação de P_s em SS1 (Lazy-S) | ≈ −0,1 (5 % da média) | bar | Fig. 3.9 p. 60 | leitura de figura | CONFIRMED |
| causa declarada da variação de P_s | entregas rápidas de líquido/gás + controle de nível S104 + controle de pressão S101 | — | p. 59–60 | interpretação do autor | CONFIRMED |
| compressor C101 | Atlas Copco DR4, 600 m³/h FAD, 18 bar(g) | — | p. 47 (BBN: 350 ft³/min ≈ 595 m³/h) | — | CONFIRMED |
| reservatório T103 | 2,54 (Mont.) / 2,57 (BBN) | m³ | p. 47 / BBN p. 652 | 1,2 % entre fontes | CONFIRMED (cada valor na sua fonte) |
| válvula agulha V113 a montante da medição | estrangula até condição crítica (procedimento de Mont.) | — | p. 48, 73 | — | CONFIRMED (Lazy-S) |
| regra da pressão do reservatório | P_REC = 2 (P_S + 1,2) | bar(a) | Eq. (3.32) p. 73 | — | CONFIRMED |
| razão crítica do ar (γ = 1,4) e margem da regra | 0,528; razão de projeto 0,5 | — | Eq. (3.32) | margem de 5 % | DERIVED |
| configuração "buffer" (T103 após a medição) | alternativa de ensaio | — | p. 48 | qual configuração no SS1 do BBN: não informado | CONFIRMED (existência) |
| medição de gás de entrada | FG1 1–8, FG2 6–60 m³/h; P1/P2, T1/T2 | — | p. 50–51 | — | CONFIRMED |
| hipótese da medição de entrada | sem acumulação entre medição e entrada (eq. 3.12) | — | p. 63 | — | CONFIRMED (hipótese do autor) |
| bomba de água P102 | Worthington D-Line volumétrica, 35 m³/h, 6 bar(g), by-pass V107 de volta à sucção | — | p. 47 | — | CONFIRMED; vazão líquida líquida dependente da pressão: mecanismo DERIVED, magnitude UNKNOWN |
| aquisição | 10 Hz; 25 min por ensaio | — | p. 55–56, 73 | — | CONFIRMED |
| programa | 140 ensaios a 2, 4 e 7 bar(a) | — | p. 74 | — | CONFIRMED |
| Caso A (SS1, 2 bar(a)) | U_GS 0,99; U_LS 0,2 m/s; T 195,9 s [184,2–207,5]; blowdown 12,8 s; golfada 85,3 L | — | Tab. 6.1 p. 163 | IC 99 % da fonte | CONFIRMED |
| Caso A, modelo genérico | líquido 0,422 kg/s; gás 7,423·10⁻⁴ kg/s; 2,064 bar(a); 20,77 °C | — | Ap. F p. 252 | gás ≈ 7× menor que U_GS = 0,99 m/s a 2,064 bar(a) | **inconsistência da fonte (UNRESOLVED)** |

### 3.2 Wordsworth × Montgomery × BBN (P1.2) — PASS (correspondência fundamentada, com hipóteses explícitas)

- **Wordsworth et al. (1998)**: campanha em riser **catenária** na Three Phase Facility de Cranfield; é a fonte dos
  dados usados por BBN (2010). Não lido (não acessível); Montgomery não descreve essa campanha (Wordsworth aparece
  só nas referências e no Ap. C, como documentação da operação da Facility).
- **Montgomery (2002)**: riser **Lazy-S** (Caltec, 1999) na mesma Facility; descreve o S104, o S101, a alimentação e
  os controles.
- **BBN (2010)**: modelo e comparação com Wordsworth; descreve a bancada (p. 650–653) sem dados de equipamento.

| Equipamento | Wordsworth/BBN (catenária) | Montgomery (Lazy-S) | Classificação |
|---|---|---|---|
| Three Phase Facility (C101, T103, V113, medição FG1/FG2, P102, S101) | mesma Facility (BBN p. 650–652; Ap. C de Mont.) | idem | **CONFIRMED comum** (valores do T103 preservados por fonte: 2,57 / 2,54 m³) |
| oleoduto 57,4 m, −2°, 2" | BBN p. 652–654 | p. 52 | **CONFIRMED comum** |
| riser | catenária 9,886/6,435 m | Lazy-S 9,982 m, 18 m | **modificado** (não transferir geometria) |
| separador de topo | gás pelo topo medido por FG3; nível por d/p → controlador → válvula atuada (BBN p. 652) | S104 com a mesma instrumentação (FG3, d/p, válvula atuada) | **TRANSFER_HYPOTHESIS** (mesma função e tags; identidade física e ajustes não provados) |
| controle de pressão do S101 | "oscilação de P_s devida à atuação do sistema de controle" (BBN p. 653) | Masoneilan 2700 (p. 49) | estrutura CONFIRMED comum; ajuste UNKNOWN |
| operação da V113 | BBN p. 653: "pressure oscillations ... interacted with the inlet flow systems, causing oscillations in the flowrate of air and water" | escoamento crítico imposto pela Eq. (3.32) | **não transferível**: a evidência do BBN contradiz uma V113 crítica na campanha de Wordsworth |
| bomba de água com by-pass | oscilação da vazão de água relatada (BBN p. 653) | P102 + by-pass V107 (p. 47) | mecanismo CONFIRMED comum; magnitude UNKNOWN |

### 3.3 Separador superior S104 (P1.3) — PASS

Geometria conferida na fonte (p. 53): cilindro vertical de diâmetro interno 0,5 m (a = 0,25 m), altura do corpo
H = 0,5 m e dois tampos semielipsoidais de altura b = 0,0762 m (3"). Com z medido do fundo do tampo inferior:

V(z) = πa²(z²/b − z³/(3b²)) para 0 ≤ z ≤ b; V(z) = πa²(2b/3 + z − b) para b ≤ z ≤ b + H;
V(z) = πa²(2b/3 + H + w − w³/(3b²)), w = z − b − H, para b + H ≤ z ≤ 2b + H.

A área A(z) = dV/dz = πa²(2z/b − z²/b²) / πa² / πa²(1 − w²/b²) é contínua nas costuras (πa² dos dois lados) e se anula
no fundo e no topo (a derivada de A é descontínua nas costuras: tampo curvo × cilindro). V_s = πa²(H + 4b/3) =
**0,11812 m³** (verificado no teste a 4ε). Nível–volume: V_l(h) = V(z₀ + h), V_g = V_s − V_l; o span do d/p (0–4,905 kPa
= 0,50 m de água) coincide com a altura do corpo cilíndrico, de modo que a hipótese adotada é z₀ = b (tomadas nas
costuras); com o setpoint a meio span, V_l = 0,05906 m³ e V_g = 0,05906 m³ (metade do vaso). O volume gasoso
operacional é portanto ≈ 0,06 m³, não 0,118 m³. Setpoint, posição exata das tomadas, cota da entrada do riser e V_EG
não são publicados (UNKNOWN). A inversa h(V) é resolvida por Newton salvaguardado por bisseção (teste: |h(V(h)) − h|
≤ 10⁻¹³ m em 37 pontos dos três trechos).

### 3.4 Separador principal S101 (P1.4) — PASS (topologia) / parâmetros UNKNOWN

Topologia (Fig. 3.1, 3.6; p. 48–49, 53): o gás do S104 (topo → FG3) e o líquido (fundo → FL4 → V126) são
recombinados a jusante das medições e retornam pela linha de retorno da seção de testes ao S101 (entrada por V117).
No S101 o ar é separado, filtrado e ventado à atmosfera através da válvula Camflex comandada pelo controlador de
pressão Masoneilan 2700 (V118, com by-pass manual V119); a pressão do S101 "controla a pressão da Facility e da seção
de testes como um todo" (p. 49). O nível total e a interface são controlados por dois Masoneilan 12000 com válvulas
Camflex (V120/V121). Não há volume, setpoint ou ajuste publicados. **Hipótese de pressão constante do S101: rejeitada
como fundamentação** — a própria fonte atribui a variação de P_s (−0,1 bar, 5 %) ao controle de pressão do S101 e ao
controle de nível do S104 (p. 59–60) e registra acoplamento S101 → S104 em alta pressão (p. 73). O modelo adotado
(§ 4.1) mantém o S101 como inventário de gás com controle de pressão e, como hipótese explícita, o nível do S101
ideal (volume de gás constante).

### 3.5 Controladores (P1.5) — estrutura identificada, parâmetros UNKNOWN

| Malha | Controlador (fonte) | Sensor | Atuador | Ação | Estrutura adotada no modelo | Parâmetros |
|---|---|---|---|---|---|---|
| nível S104 | Control and Readout 452+ PID (p. 53) | d/p IDP10 0–4,905 kPa (Tab. 3.3) | V126 Camflex 35002 | direta (nível ↑ → abre) | PID ISA, filtro derivativo, anti-windup por back-calculation, curso [0,1], atuador de 1ª ordem | Kp, Ti, Td, setpoint, Cv, característica, τ do atuador: UNKNOWN |
| pressão S101 | Masoneilan 2700 (p. 49) | — (pneumático) | Camflex 35002 na saída de ar | direta (p ↑ → abre) | P ou PI (Ti = 0 desliga a integral), mesmas não linearidades | banda, reset, setpoint, Cv: UNKNOWN; "resposta lenta" (p. 72): qualitativo |
| nível S101 | 2 × Masoneilan 12000 (p. 49) | — | Camflex 35002 | — | ideal (hipótese: V_g do S101 constante) | UNKNOWN |

A saturação do curso da válvula (0 ≤ u ≤ 1) é uma limitação física do atuador; não há recorte de massa ou de estado.
O controle "ideal" da R24 (τ_L = 0, inventário de líquido constante) é uma restrição algébrica distinta de um PID real
e continua disponível no modelo `DYNAMIC`.

### 3.6 Alimentação T103/V113 (P1.6) — PASS (Lazy-S) / não transferível para Wordsworth

Configuração padrão (p. 48): C101 → T103 (2,54 m³) → V113 → medição (FG1/FG2, P1/P2, T1/T2) → ponto de mistura →
seção de testes (com válvulas de retenção NRV103/NRV104 junto à mistura, Fig. 3.1). Montgomery impõe a V113 crítica
com P_REC = 2(P_S + 1,2) bar(a) (Eq. 3.32): a 2,064 bar(a), P_REC = 6,53 bar(a) e a razão máxima p_med/P_REC = 0,5 está
abaixo da crítica ideal 0,528 (γ = 1,4) por apenas 5 %; o escoamento só deixaria de ser crítico se a pressão de
entrada passasse de 0,528 P_REC = 3,45 bar(a). A característica real da agulha (coeficiente de descarga, regime de
transição) não é publicada; o modelo usa a restrição isentrópica ideal. A pressão máxima do compressor (18 bar g) não
é a pressão de operação. **Vazão medida × injetada:** com a V113 crítica, a vazão através dela é constante; a
diferença instantânea entre a medição e a entrada vem da acumulação no volume entre a medição e o ponto de mistura
(eq. 3.12 a ignora); esse volume é tubulação (UNKNOWN, ordem de litros) e já é o `VOLUME_VALVE` da R24 — não há
outro volume de buffer no domínio (o oleoduto de 57,4 m é o volume compressível modelado), portanto não há dupla
contagem. Para a campanha de Wordsworth/BBN, o relato de oscilação das vazões de ar e água (BBN p. 653) é evidência
de que a V113 **não** estava crítica e de que a bomba volumétrica com by-pass entregava vazão dependente da pressão:
parâmetros UNKNOWN; ver § 4.4 (identificabilidade). Efeito medido no modelo (§ 4.5, item 5): um volume a montante da
V113 crítica não altera nada (E7 bit a bit = vazão constante); um volume **entre** a restrição crítica e o oleoduto
troca gás com ele através da restrição, alonga o ciclo (+4,8 a +9,9 s) e faz a vazão de entrada oscilar com a fase da
Q_g medida.

### 3.7 Tubulações externas (P1.7) — PASS (arquitetura) / dinâmica estimada

| Trecho | Geometria | Inventário | Efeito estimado | Tratamento |
|---|---|---|---|---|
| curva 90° + 3 m horizontais até o S104 (Lazy-S) | 2", 3 m | 6,5 L (11 % do V_g do S104) | atrito na produção da golfada ≈ 0,01 bar; atraso ≈ 1–3 s | não modelado (fora do domínio; hipótese declarada); P7/P8 medem a curva (p. 55) |
| linha de gás S104 → S101 (FG3, recombinação) | não publicada | pequeno | Δp ≈ 1–10 Pa na vazão média, ∝ ṁ² no blowdown | restrição isentrópica concentrada (`cran_gasline_dp_Pa`) |
| linha de líquido V126 → S101 | desnível ≈ 8–10 m | cheia de líquido + gás recombinado | domina o Δp da V126 (≈ 0,8–1 bar) | carga hidrostática concentrada (`cran_ret_dz_m`) |
| medição de gás → ponto de mistura | não publicada | litros | ver § 3.6 | `VOLUME_VALVE` (R24) |

Nenhum trecho externo com dinâmica distribuída relevante foi identificado com dados que permitam uma malha 1D; os
trechos são concentrados e declarados como hipóteses.

### 3.8 P&ID reconstruído e correspondência com o modelo

Tags da tese (Fig. 3.1 e 3.6; p. 47–55); entre colchetes, o elemento do PRIMS-F. Só o trecho entre o ponto de mistura
e o topo do riser é resolvido pelas EDPs de Burr (domínio contínuo único); todo o resto é concentrado.

```
 AR:   C101 (18 bar g) ─► T103 (2,54 m³) ─► V113 agulha, crítica pela Eq. 3.32 ─► FG1/FG2, P1/P2, T1/T2
          ─► tubulação de medição → mistura (volume UNKNOWN)            [gas_feed_model='VOLUME_VALVE' ou vazão constante]
          ─► NRV103 ─┐
 ÁGUA: S101 ─► P102 (by-pass V107) ─► medição ─► NRV104 ─┤                        [vazão de líquido imposta]
                                                         ▼
          ponto de mistura ═► oleoduto 57,4 m, −2°, D 52,5 mm ═► riser            [EDPs de Burr, volumes finitos, SUBCELL]
          (catenária no BBN/Wordsworth; Lazy-S em Montgomery) ═► curva 90° + 3 m ─► S104 (entrada lateral superior)
                                                                                  [face de saída: condensação estática]
 S104 (D 0,5 × H 0,5 m + tampos 0,0762 m, V_s 0,11812 m³)                         [cran_s104_*, nível por V⁻¹ exata]
   ├─ d/p IDP10 (0–4,905 kPa) ─► LC 452+ PID ─► V126 Camflex 35002 (FL4 a montante)   [cran_lc_*, cran_lv_*]
   │      líquido ─► V126 ─► linha de retorno (desnível) ──────────────┐             [cran_ret_dz_m]
   └─ gás pelo topo ─► FG3 ─► recombinação a jusante da V126 ──────────┤             [linha isentrópica reversível,
                                                                       ▼              cran_gasline_dp_Pa]
 S101 trifásico (entrada por V117)                                               [cran_s101_gas_m3; nível ideal]
   ├─ PC Masoneilan 2700 ─► Camflex V118 (+ by-pass manual V119) ─► ar para a atmosfera   [cran_pc_*, vent crítico]
   └─ LC Masoneilan 12000 × 2 ─► V120/V121 (interface e nível total)              [não modelados: nível ideal]
```

Nenhuma válvula de retenção foi identificada na linha de gás S104 → S101 nas Fig. 3.1/3.6 (as retenções NRV103/104
estão no ponto de mistura). Por isso o modelo permite o refluxo de gás do S101 para o S104 (§ 4.1), que de fato ocorre
nos casos do § 4.5; uma retenção não documentada mudaria esse comportamento (hipótese a confirmar).

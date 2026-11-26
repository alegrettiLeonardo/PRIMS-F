## 5. P3 — Validação física do SS1

Referências lidas diretamente: BBN 2010, Tabela 3 (caso 2), §7 e Figs. 10, 17, 19 e 20. Experimento: T = 85,6 s
(FFT da pressão na base), ΔP = 0,51 bar, α_p máx. 0,55. Modelo publicado: T = 80,4 s, ΔP = 0,22 bar,
x máx. = 2,92 m, nível de líquido sempre no topo do riser (s_u = s_t). Nenhum parâmetro do PRIMS-F foi ajustado.

### 5.1 Decomposição em quatro etapas (P3.1)

Eventos (os mesmos do BBN, §7: "o ciclo começa quando a passagem de gás na base do riser é bloqueada"):
selo → riser sem gás (formação) → gás chega à base do riser (produção) → frente de gás chega ao topo
(penetração) → novo selo (blowdown). No PRIMS-F: `seal`/`unseal` de `front.csv`, fim do gás no riser por
`monitor.csv`, saída da frente rastreada por `riser_front.csv` (`r19_cycle_qualification.py`, critérios da
rodada 19 congelados). Resolução dos eventos: um passo aceito (0,0625 s); as durações são médias dos ciclos
estabelecidos nas tabelas do DOE e o último ciclo na tabela abaixo.

@STAGES_TABLE@

**Onde a EOS isotérmica acrescenta os +5,5 s.** Efeito principal da EOS por etapa (DOE 2³): formação −0,45 s,
produção +4,92 s, penetração +0,52 s, blowdown +0,58 s. Ou seja, +4,5 s no intervalo selado (formação +
produção) e +1,1 s na penetração + blowdown.

**Mecanismo do intervalo selado (demonstrado, não ajustado).** Com a junção selada nenhum gás sai do oleoduto:
a duração do intervalo é exatamente ΔM_g/ṁ_g0 (colunas "Selado" e "ΔM_g/ṁ_g0": diferença ≤ 0,12 s, um ou dois
passos). O volume de gás do oleoduto é o mesmo no selo e no desbloqueio (a frente de líquido está na junção nos
dois instantes: V_g = 0,0696–0,0697 m³ em todos os casos) e a pressão do gás é quase uniforme, de modo que
M_g = p V_g/K e

  T_selado ≈ V_g (p_desbloqueio − p_selo) / (K ṁ_g0).

A última coluna mostra que essa expressão reproduz o intervalo selado dos oito casos em ≤ 0,45 s. Dois fatores
com sinais opostos: (i) 1/K: o gás isotérmico é 39,8 % mais denso (K 117 649 → 84 163 m²/s²), então a mesma
subida de pressão exige 39,8 % mais massa; (ii) Δp: a pressão de desbloqueio é a mesma (3,02 bar, coluna cheia
de líquido), mas a pressão no selo é maior com a EOS isotérmica (2,82 contra 2,77 bar), porque o blowdown
esvazia menos o riser (§5.2): Δp cai de 0,256 para 0,199 bar (−22 %). Produto: 1,398 × 0,775 = 1,08, isto é,
+8 % no intervalo selado (53,2 → 57,6 s). A relação concentrada serve só para interpretar os campos do modelo
distribuído; o solver não foi alterado.

**Comparação com o BBN.** O caso H (BDF2 + MUSCL, Burr) dá 14,1 / 45,3 / 11,4 / 8,6 s contra 14,3 / 47,3 /
10,5 / 8,3 s do modelo publicado. A diferença restante de período (−1,1 s em H; −3,2 s em E) está na produção
(−2,0 s em H), e é compatível em sinal e ordem com as entradas do deck (ṁ_g0 1 % menor encurta o intervalo
selado; ver a corrida com os parâmetros do BBN, §5.4).

### 5.2 Amplitude de pressão (P3.2)

Definição alinhada: pressão na base do riser (sensor P4 da Fig. 9 do BBN), máximo − mínimo do ciclo, absoluta.
O balanço de momento da mistura integrado nas células do riser separa p_base − p_topo em gravidade, atrito
(Fanning homogêneo, como no solver), inércia temporal d/dt ∫U3 ds e diferença de fluxo convectivo
(`r22_physics.py`, a partir de `fields.csv` a cada 0,5 s; a soma dos termos fecha com a diferença de pressão
das células em ≤ 0,006 bar, que é o erro de amostragem temporal da derivada).

@PRESSURE_TABLE@

Leituras sustentadas pelos números:

1. **A excursão é hidrostática.** 95 % de ΔP é a variação do termo de gravidade; a inércia temporal responde por
   4 % (0,008–0,015 bar), o atrito e o termo convectivo por menos de 0,5 %. O máximo (3,06 bar) é a coluna
   cheia de líquido e coincide com o BBN (3,06) e com o experimento (≈ 3,1). **Toda a discrepância está no
   mínimo**: 2,79–2,85 bar no PRIMS-F, 2,84 no BBN, ≈ 2,55 no experimento (lido da Fig. 10b).
2. **ΔP mede quanto líquido o blowdown retira do riser.** Vazio médio do riser no mínimo de pressão: 0,24–0,25
   (dissertação), 0,19 (Burr); ΔP = 0,51 bar exigiria ≈ 0,5 (0,51 bar / 0,967 bar de coluna cheia). O
   experimento esvazia cerca de metade do riser; os dois modelos, entre um quinto e um quarto.
3. **Por que a EOS isotérmica melhora o período e piora a amplitude.** São o mesmo efeito: o gás mais denso
   (K menor) expande menos volume por unidade de massa liberada e o blowdown é mais fraco (Fr máx. 1,41 → 1,21;
   pico de líquido −14 %); o riser fica mais cheio no selo, a pressão no selo é maior (o que reduz ΔP) e o
   intervalo selado seguinte precisa de mais massa por pascal (o que aumenta T).
4. **O que não explica a diferença para o experimento:** a discretização (efeitos de BDF2 e MUSCL em ΔP:
   +0,006 e +0,005 bar), a inércia (0,01 bar; o BBN, sem inércia, dá o mesmo ΔP), o atrito, a EOS (−0,06 bar,
   sinal contrário) e a transmissão conservativa da junção (salto de p ≤ 0,004 bar).
5. **Hipóteses que restam, com a evidência disponível:** (a) fechamento drift-flux de Bendiksen no blowdown —
   é comum ao BBN e ao PRIMS-F, e os dois dão o mesmo ΔP ≈ 0,2–0,26 bar: é o principal suspeito, mas não foi
   testado com outro fechamento (Chexal recusa a contracorrente inclinada, §5.5); (b) condições experimentais
   que o modelo não tem: a vazão de gás de entrada não é constante (Fig. 10a: Q_g0 oscila entre ≈ 0,2 e
   ≈ 0,5 L/s, com pico no blowdown, ≈ +12 % do gás do ciclo concentrado nessa etapa) e a pressão do separador
   oscila ≈ ± 0,07 bar (Fig. 10b), em fase com a descarga. Nenhuma das duas foi simulada (o contorno de
   entrada do PRIMS-F é de vazão mássica constante). **Classificação: causa caracterizada quanto ao mecanismo
   (líquido retirado no blowdown), origem (fechamento × contorno experimental) NOT_VERIFIED.**

### 5.3 Blowdown (P3.3)

- **Onde está o α máximo.** O maior vazio local do ciclo (0,33 com a EOS da dissertação, 0,26–0,28 com Burr)
  ocorre na **última célula do riser, ~4 s depois do selo**, durante a formação: é o gás remanescente do
  blowdown anterior expandindo ao sair pelo topo, não a frente de penetração. O Fr máximo (1,2–1,4, com
  α ≈ 0,08–0,11) ocorre na mesma célula. As rodadas 19–20 reportaram esses valores sem localizá-los.
- **Vazio atrás da frente de penetração.** Nos ciclos estabelecidos a frente nasce com α_B = 0,04–0,06 (o α
  transmitido pela junção, por ponto fixo) e chega ao topo com α_B ≈ 0,05 com Euler (N51 e N101, Roe e MUSCL),
  0,08–0,12 com BDF2 em N51 e **0,33–0,56 com BDF2 em N101**. A diferença é do integrador, não da física: o
  BDF2 não é monótono e acumula um pico de vazio atrás da descontinuidade rastreada (§4.4). Os valores que
  pararam as corridas N101 da rodada 21 (α_B = 0,52–0,55 com BDF2; 0,62 com BDF2 + MUSCL, nos dois primeiros
  blowdowns) são esse pico; era ele que levava a célula de saída além de α C₀ = 1 no passo de saída (§3.1). O
  BBN só mostra α na base e no nível (Fig. 20a–b: máximos 0,245 e 0,30), sem perfil para comparar.
- **Vazões de saída.** j_l na saída: 0,12–0,21 a 0,82–1,02 m/s (BBN, Fig. 20f: 0,18 a 0,88 m/s); j_g máximo
  0,24–0,32 m/s (BBN, Fig. 20e: 0,27 m/s). Com a EOS de Burr os dois intervalos coincidem com os do BBN
  (0,18–0,21 a 0,82–0,87 m/s; 0,24–0,25 m/s). **Não há refluxo na saída em nenhum caso.**
- **Hipóteses.** (1) Discretização: desloca o blowdown em ≤ 0,6 s e ΔP em ≤ 0,006 bar — sustentado como efeito
  pequeno. (2) EOS: efeito grande e explicado (§5.1–5.2) — sustentado. (3) Fechamento: suspeito principal da
  amplitude, não testado — não sustentado nem refutado. (4) Contorno de saída: sem refluxo, sem efeito —
  refutado como causa. (5) Condições experimentais (entrada de gás e separador oscilantes): documentadas na
  fonte, não simuladas. (6) Interações: nulas dentro da dispersão no DOE.

### 5.4 Sensibilidade às entradas publicadas no BBN (EXPLORATORY)

@BBNP_TEXT@

### 5.5 Chexal em contracorrente inclinada e casos independentes (P3.4, P3.5)

**NOT_IMPLEMENTED nesta rodada**, por decisão de orçamento (o caminho crítico consumiu a campanha). Nenhuma
evidência nova: valem as conclusões das rodadas 15–21 (Chexal publicado preservado, guarda 1071, variantes
NEMOTO_PRINTED / NEMOTO_JF0 / CHEXAL_PUBLISHED intactas e na suíte de regressão). Casos independentes
(BBN, Nemoto, Malekzadeh) e mapas de estabilidade não foram executados; a corrida com os parâmetros do BBN
(§5.4) é a única extensão além do deck SS1.

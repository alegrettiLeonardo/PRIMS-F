## 4. P2 — DOE 2³ e convergência

### 4.1 DOE fatorial 2³ (P2.1)

Fatores (−1 / +1): t = integração temporal (Euler implícito / BDF2 com `HISTORY`), h = reconstrução espacial
(1ª ordem / MUSCL van Leer), e = EOS do gás (dissertação / Burr isotérmica). N51, Δt máx. 0,0625 s, 800 s,
mesmas vazões mássicas, mesmo deck, estado inicial = estacionário discreto da própria EOS + 250 Pa. Critérios de
ciclo-limite da rodada 19, congelados (≥ 5 ciclos estabelecidos consecutivos; |ΔT| ≤ 0,5 %, |ΔΔp| ≤ 0,5 %,
|Δx| ≤ 1 %, retorno de Poincaré ≤ 5·10⁻³). Os oito casos usam o conjunto de opções R21 (sem as correções
opt-in desta rodada), para que A–D sejam as mesmas corridas da rodada 21.

@DOE_PROVENANCE@

@DOE_RUNS_TABLE@

Efeitos por contraste ±1, E_I = (1/4) Σ_k Q_k Π_{j∈I} x_kj:

@DOE_EFFECTS_TABLE@

@DOE_COND_TEXT@

Leitura, com as limitações explícitas:

- **A EOS domina e não interage com a discretização.** No período: e = +5,57 s contra t = +1,26 s e
  h = +0,75 s; todas as interações (≤ 0,07 s) estão abaixo da maior dispersão ciclo a ciclo (0,16 s) e na
  ordem da resolução temporal dos eventos (0,06 s). O efeito da EOS é o mesmo nos quatro esquemas
  (5,50–5,66 s). Os efeitos são aditivos **dentro dessa resolução**; não se deve somar 5,5 s a outros
  resultados fora deste desenho (outra malha, outro Δt) sem verificar.
- **Sem significância estatística.** O desenho é saturado e determinístico: não há réplica nem estimativa
  independente de erro. A "dispersão entre ciclos" é a diferença máx. − mín. da resposta entre os ciclos
  estabelecidos de uma mesma corrida (ciclos sucessivos não são réplicas independentes). Um efeito menor que
  ela ou que um passo de tempo é tratado como não resolvido, não como nulo.
- **Sentidos.** Menos dissipação (BDF2, MUSCL) aumenta período, excursão de pressão, comprimento alagado, α e
  Fr máximos; a EOS de Burr aumenta o período e o inventário médio de gás (0,175 → 0,245 kg, +40 %, a razão das densidades) e reduz excursão, comprimento
  alagado, α e Fr máximos e o pico de líquido. O MUSCL custa +29 % de CPU; o BDF2 não custa nada; a EOS de
  Burr é 13 % mais barata (menos ciclos e blowdown mais fraco).
- **Recuos do BDF2 para Euler** (história não positiva): @FALLBACK_TEXT@

### 4.2 Limitadores (P2.2)

@LIMITER_TEXT@

### 4.3 Refinamento temporal (P2.3)

@TEMPORAL_TEXT@

### 4.4 Refinamento espacial (P2.4)

@SPATIAL_TEXT@

### 4.5 Convergência conjunta e incerteza numérica (P2.5)

@JOINT_TEXT@

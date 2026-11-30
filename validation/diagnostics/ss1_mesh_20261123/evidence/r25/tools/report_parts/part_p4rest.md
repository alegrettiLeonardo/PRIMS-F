### 6.3 Casos Wordsworth/BBN (P4.3) — reprodução do modelo PASS; validação preditiva FAIL (sem corrida nova)

Casos da R24 identificados (`R24_SS1_BASELINE.json`, grupo 7): **BBN 2010 Tabela 4, caso 8** (P_s 2,69 bar, 17,8 °C,
j_g 0,07, j_l 0,29 m/s) e **caso 11**; mais o SS1 = Tabela 3, caso 2. Separação pedida:

| Nível | Caso 8 | Caso 11 | SS1 |
|---|---|---|---|
| reprodução do modelo BBN | 142,2 s / 0,202 bar contra 137 s / 0,19 (4 %) | 146,3 / 0,291 contra 143 / 0,28 | 77,2 s (Burr) contra 80,4 s |
| verificação numérica | Euler N51 (R24), 4–5 ciclos | idem | T∞ ≈ 78,8 ± 0,1 s (§ 5.6) |
| reprodução condicionada a sinais impostos | — | — | R23: P_s e Q_g impostos aprofundam o blowdown (P_b mín. 2,59–2,61) mas pulam ciclo |
| validação experimental preditiva | **FAIL**: 109 s / 0,68 bar medidos | **FAIL**: 126 s / 0,71 bar | **FAIL** (§ 4.6) |

Reproduzir o modelo BBN (inclusive seus desvios do experimento) não é validação física.

### 6.4 Montgomery Lazy-S (P4.4) — NOT_IMPLEMENTED (limitação arquitetural demonstrada)

Caso representativo selecionado: **Caso A** (SS1, 2 bar(a); Tab. 6.1 p. 163: U_GS 0,99 m/s, U_LS 0,2 m/s, ciclo 195,9 s
[184,2–207,5], blowdown 12,8 s, golfada 85,3 L; modelo do Ap. F: perfil de 31 pontos, D 52,5018 mm, rugosidade 0,1 mm,
2,064 bar(a)). Fonte com inconsistência: a vazão de gás do Ap. F (7,423·10⁻⁴ kg/s) dá j_g ≈ 0,14 m/s a 2,064 bar(a),
≈ 7× menor que a Tab. 6.1 — precisa ser resolvida antes de qualquer comparação. O PRIMS-F não suporta a geometria:
(i) o riser é descrito só por `module_catenary` (parâmetros X, Z); um perfil por pontos exige um módulo de geometria
novo (ângulo por célula a partir da polilinha); (ii) a Lazy-S tem um **segundo ponto baixo** (base da curva em S,
(4,621; 2,624) m), onde o líquido acumula e sela (oscilação e "falta de recuperação de pressão" no S, p. 62); a
arquitetura SUBCELL rastreia uma frente no oleoduto (`front_cell`) e uma cabeça no riser (`head_cell`), não frentes
múltiplas; (iii) há trecho descendente no riser (downcomer, θ < 0) com escoamento descendente e contracorrente, fora
dos fechamentos qualificados (§ 6.1). Impor uma frente única artificial ou transportar o modelo de catenária violaria
as restrições. Necessário: geometria por polilinha + rastreamento de várias frentes + fechamento descendente
qualificado.

### 6.5 Mapas de estabilidade (P4.5) — NOT_IMPLEMENTED

O mapa-piloto exige dezenas de corridas longas (campanha pesada) — bloqueado pelo critério de disco (§ 1.2). Para
equipamentos dinâmicos, a definição das vazões médias seria a vazão de alimentação imposta (oleoduto) e os parâmetros
externos os do § 4.5; uma falha do solver seria classificada como falha numérica, nunca como estabilidade.

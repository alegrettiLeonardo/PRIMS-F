### 6.1 Chexal / contracorrente inclinada (P4.1) — BLOCKED com bloqueio constitutivo específico e evidência nova

Guarda 1071, `NEMOTO_PRINTED`, `NEMOTO_JF0` e `CHEXAL_PUBLISHED` preservados (nenhum código de fechamento foi
alterado). Estado crítico (fixture 1071, R24): ar–água, D = 52,54 mm, 16,85° da vertical, α = 0,4296, j = 0,445 m/s,
ρ_l = 997,10, ρ_g = 1,883 kg/m³.

**1. Natureza do estado (nova).** No estado crítico a mistura sobe (j = 0,445 m/s > 0) e **apenas o líquido inverte**
(j_l → 0⁻); não é contracorrente desenvolvida, é a fronteira do domínio cocorrente ascendente. Isso muda a pergunta:
não se procura uma correlação de contracorrente plena, mas uma lei definida e contínua através de j_l = 0 com j > 0.

**2. Bhagwat & Ghajar (2014, IJMF 59)** (PDF local, SHA256 `db5c3c98…`, lido; 8255 pontos, inclinações de −90° a +90°,
Re_tp 10–4,5·10⁶) — a correlação independente de padrão mais abrangente acessível. Eqs. (10), (11), (13)–(19)
implementadas fora do solver (`r25_bg_recovery.py`, `evidence/r25/analysis/bg_recovery.json`):

| j_l (m/s) | j_g (α = 0,4296) | C0 | U_gm (m/s) | x | dU3/dj_l |
|---|---|---|---|---|---|
| 0,1 | 0,3166 | 1,1639 | 0,2521 | 0,0059 | 999,0 |
| 10⁻² | 0,2273 | 1,1670 | 0,2521 | 0,041 | 999,0 |
| 10⁻³ | 0,2183 | 1,1675 | 0,2521 | 0,29 | 999,0 |
| 10⁻⁶ | 0,2172 | 1,1671 | 0,2521 | 0,9976 | 999,0 |
| 0⁺ | 0,2172 | 1,1671 | 0,2521 | → 1 | — |
| < 0 | — | — | — | > 1 | **indefinida** |

- Do lado cocorrente a recuperação é função (U3 estritamente monótona, dU3/dj_l ≈ ρ_l) e hiperbólica
  (c_k = ∂j_g/∂α|_j = 0,439 m/s em j_l = 10⁻²), e o limite j_l → 0⁺ é regular (C0 → 1,1671, termo (1 − x)^1,5 → 0 com
  derivada nula).
- **Para j_l < 0 a forma publicada não é real:** a Eq. (11) contém (1 − x)^1,5 com x = ṁ_g/(ṁ_g + ṁ_l) > 1 quando o
  líquido desce e o gás sobe. Qualquer continuação (|1 − x|^1,5, congelar x = 1, ramo analítico) é uma escolha sem
  dado. O Chexal (1992) troca de ramo (C3 2 → 1, R15) no mesmo ponto. **Duas correlações independentes e de bases de
  dados diferentes terminam exatamente na reversão do líquido**: a fronteira é do domínio experimental, não de um
  fechamento específico.
- Discrepância entre fechamentos no estado: a α = 0,4296 o B&G dá j_g = 0,217 m/s (j_l → 0⁺), metade do j_g do estado
  Chexal (0,445); no j_g do estado o B&G daria α = 0,609. A escolha do fechamento perto da reversão não é marginal.

**3. Escalas físicas (nova).** Eo = gΔρD²/σ = 374 (52,5 mm) e 49 (19 mm); La = √(σ/(gΔρ))/D = 0,052 e 0,143. Pelo
critério do próprio B&G (Eq. 18, Kataoka & Ishii 1987), a velocidade de deriva só recebe correção de diâmetro para
La < 0,025 (D* > 40): **os dois diâmetros estão no mesmo regime de escala de Froude** (C3 = 1). Logo, a R24 estava
errada ao dizer que os dados de 19 mm (Ghiaasiaan et al., 1995, contracorrente inclinada 0–60°) não são
transportáveis "pelo diâmetro": pelo critério de B&G eles seriam transportáveis por escala de Froude, com a ressalva de
que Eo = 49 está perto do limite em que a tensão superficial reduz o número de Froude da bolha de Taylor (Zukoski,
1966, Eo ≈ 40–60). O bloqueio passa a ser **o acesso aos dados** (só o resumo de Ghiaasiaan et al. é acessível) e a
verificação do efeito de Eo, não o diâmetro em si.

**4. CCFL.** Margem de Wallis no estado 0,164 (R24), muito abaixo da inundação: o estado é admissível e o CCFL não
determina o deslizamento.

**Bloqueio constitutivo específico (atualizado):** nenhuma correlação publicada e acessível define C0/V_gj para
j_l < 0 com j > 0 em tubo inclinado; as duas formas mais gerais (Chexal 1992, B&G 2014) terminam em j_l = 0 por
construção (troca de ramo; potência fracionária de 1 − x). A continuação exigiria dados de fração de vazio com
reversão do filme em ≈ 50 mm (ou 19 mm com verificação de Eo), não acessíveis. **Nenhum candidato opt-in foi
implementado** (sustentação matemática existe só do lado cocorrente). Próximo passo concreto: obter os dados de
Ghiaasiaan et al. (1995) e testar a escala de Froude com correção de Eo contra o lado cocorrente do B&G em j_l → 0⁺.

### 6.2 DOE contorno × fechamento (P4.2) — BLOCKED

Sem fechamento alternativo qualificado, F3/F4 não existem. F1 (Bendiksen, contorno constante) e F2 (Bendiksen, contorno
dinâmico acoplado) são E1 e E6/E7 do § 4.5.

# PRIMS-F Catenary V1 — Domínio de validade e manual de limitações

Data: 28/11/2026 (rodada 26). Código: branch `implementation/ss1-mesh-muscl-countercurrent-20261123`, commit
`7c8cba28`, binário `prims_f_r26_final` (SHA-256 `15c9ad62…`, idêntico ao de campanha `prims_f_r26a`). Relatório:
[PRIMSF_R26_CATENARY_CONSTITUTIVE_NUMERICAL_STABILITY_QUALIFICATION.md](PRIMSF_R26_CATENARY_CONSTITUTIVE_NUMERICAL_STABILITY_QUALIFICATION.md).
Matriz: [PRIMSF_CATENARY_V1_QUALIFICATION_MATRIX.md](PRIMSF_CATENARY_V1_QUALIFICATION_MATRIX.md).

**Prontidão: `RESEARCH_ONLY` (candidato a `CATENARY_V1_RC_RESTRICTED` definido; § 8).** Este documento delimita **onde** os resultados do PRIMS-F para oleoduto–riser em
catenária estão demonstrados, **com que incerteza** e **o que o solver recusa**. Fora daqui, todo resultado é
exploratório.

## 1. Modelo coberto

- Formulação de Burr preservada: domínio conservativo único oleoduto–riser; massas líquida e gasosa e momento da mistura
  com inércia; drift-flux; regimes estratificado/não estratificado; volumes finitos; Roe/MUSCL; Euler/BDF2; SUBCELL/ALE
  da frente com Rankine–Hugoniot completo e GCL; restart determinístico.
- Ar–água; EOS isotérmica de Burr (referência das campanhas) ou barotrópica histórica da dissertação
  (C_g = 343 m/s, padrão do código).
- Geometria da instalação de Wordsworth et al. (1998):
  - oleoduto de 57,4 m a −2°;
  - riser em catenária com s_t = 12,5463 m (Z = 9,886 m, X = 6,435 m);
  - D = 52,54 mm e ε = 4,6·10⁻⁵ m.
  Nenhuma outra geometria foi verificada.
- Contornos: vazões mássicas constantes na entrada e P_s constante no separador. Os contornos tabulados (R23), o
  separador/alimentação concentrados (R24) e o modelo `CRANFIELD` (R25) são extensões opt-in preservadas, **fora** do
  domínio qualificado (parâmetros sintéticos).

## 2. Domínio constitutivo

| Fechamento | Domínio demonstrado | Fora do domínio (comportamento do solver) |
|---|---|---|
| Riser: Bendiksen (BBN 2010, eqs. 32–36), `closure_riser=2` | \|Fr_j\| < 3,495 e α < α_c = ρ_l/((ρ_l − ρ_g)C₀) (0,835–0,954); cocorrente e contracorrente de líquido (recuperação única) | Fr_j = 3,5 (forma impressa STEP): sem raiz, **recusa** da célula (1014/3004) → parada 6000. Com `bendiksen_transition='LINEAR'` (opt-in, código original) a raiz é única em toda a faixa 3,495–3,505, mas o cruzamento **sustentado** (várias células na faixa) não converge (Newton alterna entre as quinas). α → 1 não é representável (α_c < 1). |
| Riser: Chexal (1992) publicado, `closure_riser=5` | cocorrente (j_l ≥ 0) | contracorrente inclinada: até 3 raízes (faixa de 12–14 % de U₃ acima da reversão; C3 Hölder de ordem 0,001) → **recusa 1071**. No SS1 de referência pára em 108,8 s (fim da produção). |
| Riser: Bhagwat–Ghajar, `closure_riser=3` | j_l ≥ 0, j_g ≥ 0 (domínio publicado) | j_l < 0: (1 − x)^1,5 com x > 1, indefinido (R25); sem uso em reversão. |
| Oleoduto | fechamento estratificado padrão do código (inalterado) | — |
| Contracorrente inclinada com dados | **nenhum fechamento qualificado**: Ghiaasiaan et al. (1995/1997) indisponíveis por fontes legítimas | a região de α alto e vazão baixa em reversão não tem fechamento validado |

**Efeito do fechamento no ciclo (caso 2):** Bendiksen → Bhagwat altera T em +4,94 s (+6,5 %). Essa variação é duas
ordens de grandeza maior que a incerteza numérica convergida (§ 4): **a incerteza constitutiva domina a previsão do
período**.

## 3. Positividade e fase evanescente

- O limite padrão `gas_flux_bound_speed='WAVE'` é a **referência**. Ele atua em ≤ 1 face evanescente por passo, com
  erro da ordem da escala gasosa (10⁻¹¹–10⁻²⁰ kg).
- `GAS` (opt-in, R24) evita a drenagem acústica que leva a 1625/9625. Em compensação, atua em ≈ 1/3 das faces,
  inclusive em regiões bifásicas, com erro O(Δs) e +1,7 % no período em Euler/Roe N51. É **opção de robustez**, e
  todo resultado obtido com ela precisa de verificação de malha própria. O desvio é de primeira ordem em Δs: GAS − WAVE = +1,28 s (N51), +0,69 s (N101) e +0,48 ± 0,23 s (N201), a um custo de CPU 2–3× maior.
- Euler implícito preserva a positividade para qualquer cota β ≥ 0. O BDF2 exige histórico U₂ⁿ⁻¹ ≤ [(1+ω)/ω]² U₂ⁿ,
  garantido pelas opções `bdf2_admissibility='HISTORY'` e `bdf2_remap_history='RESTART'`.

## 4. Domínio numérico verificado (caso 2, BBN 2010; Burr isotérmica; contornos constantes)

| Item | Resultado |
|---|---|
| Período convergido | **T_∞ = 78,88 ± 0,07 s** (BDF2/MUSCL + RESTART, N51–N201, Δt 0,0625–0,015625) |
| Amplitude, pressão, frente | A_∞ = 0,2128 ± 0,0005 bar; P_b,mín = 2,849 ± 0,001 bar; x_máx = 2,90 ± 0,01 m; perda do riser 0,198 ± 0,001 |
| Configuração recomendada | BDF2 + MUSCL (VanLeer) + `bdf2_remap_history='RESTART'`, N ≥ 51 por trecho, Δt ≤ 0,03125 s (erro temporal do período ≤ 0,06 s) |
| Euler | 1ª ordem; Δt 0,0625 dá −0,88 s; converge para o mesmo limite |
| Roe 1ª ordem | ainda −0,26 s em N201 (Δt 0,0625); exige N ≫ 201 |
| Quantização do período | com Δt fixo o ciclo discreto trava num número inteiro de passos: resolução ±Δt/2 |
| N401 | **não verificado** (custo ≈ 37 h para 650 s) |
| Jacobianos | exatos até o arredondamento quádruplo no MUSCL (306 colunas); coluna U₃ da célula 64 não verificada |

## 5. Domínio de aplicação

### 5.1 Estabilidade linear do estacionário (equilíbrio discreto + espectro do Jacobiano exato)

- **Demonstrado** em P_s = 1,7–2,8 bar a, j_g0 = 0,02–3 m/s e j_l0 = 0,05–2 m/s (condição padrão), na geometria de §1.
- Concordância com o tipo experimental, estável × instável: **40/41**. A discordância (T4C15) e o caso T3C20 são
  marginais (|Re λ| < 2·10⁻⁴ s⁻¹).
- Fronteira Re λ = 0 em j_l0 ≈ 0,7–1,0 m/s para j_g0 ≤ 1 m/s; todos os pontos estáveis em j_g0 = 3 m/s.
  A fronteira ficou estável sob N51 → N101 (6 pares de pontos mantêm o sinal; Re λ +0,8 a +2·10⁻³ s⁻¹). Banda de incerteza: |Re λ| ≲ 2·10⁻³ s⁻¹ em N51.
- O período do modo linear **não** prevê o período do ciclo-limite: fica em 0,35–0,65 de T_exp.

### 5.2 Transitório não linear (ciclo-limite)

- **Ciclos-limite reproduzidos no nível do modelo:** 12 ciclos estabelecidos, 6 SS1 (T3C02, T3C19, T3C21, T4C07,
  T4C10, T4C12) e 6 SS2 (T3C15, T3C18, T4C03, T4C16, T4C18, T4C19). Mais 7 STABLE, coerentes com a análise linear.
- **Região observada em que todos os casos executados completaram (post hoc):** j_l0 ≥ 0,3 m/s e j_g0 ≤ 0,7 m/s, a
  1,9–2,8 bar a: 15 de 15, e 1 interrompido por custo. Essa caixa **não** é um domínio pré-registrado nem qualificado
  por refinamento.
- **Configuração dos casos do mapa:** Euler/Roe N51 com Δt 0,0625. No caso de referência ela subestima o período em
  ≈ 1,7 s (2,1 %) e a amplitude em ≈ 4 %, em relação ao convergido.
- **Fora (o solver para, nunca devolve um regime):**
  - **A**, transição Fr_j = 3,5 do Bendiksen no blowdown (j_g0 0,13–1,16 m/s, j_l0 0,10–0,55 m/s): 13 casos e todo o
    SS3;
  - **B**, formação do selo com o líquido do riser descendo (j_l0 0,10–0,26 m/s, j_g0 0,06–0,21 m/s): 6 casos, o SS1
    e o SS2 de período longo.

### 5.3 Concordância com o experimento e com o modelo BBN

- Caso 2: T_∞ = 78,88 s contra 85,6 s no experimento (−7,9 %) e 80,4 s no BBN. ΔP_b = 0,21 contra 0,51 bar (FAIL
  quantitativo). O déficit de amplitude é de **inventário**: o riser perde 20 % da coluna por ciclo contra ≈ 50 %
  necessário. Isso está no transporte do blowdown (fechamento do riser), não no atrito, na inércia nem nos
  equipamentos (R25/R26).
- Contra o modelo BBN 2010 (mesma formulação): período a −3,9 … +3,4 % (média 2,0 %) e ΔP_b a −7 … +8 % nos 12 ciclos; contra o experimento, período de −32 a +42 % (o BBN tem −29 a +43 % nos mesmos casos) e ΔP_b 19–86 % abaixo.

## 6. Recusas e paradas explícitas (o que protege o domínio)

| Código | Situação | Significado |
|---|---|---|
| 1071 | Chexal, contracorrente inclinada | raízes múltiplas/ausentes da recuperação; recusa por projeto |
| 1014 / 3004 | recuperação de célula ou contorno sem raiz | Bendiksen STEP em Fr_j = 3,5 ou fora do domínio do fechamento |
| `CLOSURE_DERIVATIVE` | Bendiksen LINEAR exatamente numa quina | derivada indefinida; recusa |
| 1623 → 9623 | junção T1 sem passo amortecido admissível | formação do selo em vazões baixas (T3C04, T4C09, …): **limitação aberta** |
| 1621 → 3621 | configuração de onda da junção violada | refluxo pela junção com `RESERVOIR` (λ₂(U_L1) > s): **BLOCKED** |
| 31 → 1625 → 9625 | curva cinemática num estado com gás não representável | drenagem acústica do gás (WAVE); evitável com GAS (custo § 3) |
| 6000 | globalização do Newton esgotada | parada genérica; a causa está em `rejected_proposals.csv` |

Uma parada **nunca** é um resultado físico: o classificador da R26 a registra como NUMERICAL_FAILURE ou
CONSTITUTIVE_LIMIT. **Não há guarda prévia de domínio**: um deck fora do domínio roda até a recusa. Uma verificação do
deck contra este documento antes da execução é condição para uma versão restrita (§ 8).

## 7. Fora do escopo da V1

Lazy-S e outras geometrias; separadores e controladores reais (CRANFIELD só com parâmetros sintéticos); óleo–gás,
transferência de calor e multicomponente; mapas não lineares fora dos pontos publicados; validação de contracorrente
com dados.

## 8. Condições para promover a prontidão

Para `CATENARY_V1_RC_RESTRICTED`, nesta ordem:

1. guarda prévia de domínio no deck, com recusa explícita fora de § 5;
2. correção, ou recusa prévia, da formação do selo com refluxo (família B);
3. estudo de convergência em um caso SS2 e num caso a 2,7 bar;
4. cota de positividade evanescente sem o erro O(Δs) do GAS.

Para `CATENARY_V1_RC_QUALIFIED`: um fechamento de deslizamento do riser sustentado por dados para o blowdown e para a
transição de regime (Fr_j), e a validação quantitativa da amplitude.

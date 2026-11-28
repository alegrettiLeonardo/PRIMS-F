# PRIMS-F Catenary V1 — Matriz de qualificação

Data: 28/11/2026 (rodada 26). Commit de código `7c8cba28`; binário final `prims_f_r26_final` (SHA-256 `15c9ad62…`,
recompilado do HEAD limpo, idêntico ao binário de campanha). Relatório:
[PRIMSF_R26_CATENARY_CONSTITUTIVE_NUMERICAL_STABILITY_QUALIFICATION.md](PRIMSF_R26_CATENARY_CONSTITUTIVE_NUMERICAL_STABILITY_QUALIFICATION.md).
Domínio: [PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md](PRIMSF_CATENARY_V1_DOMAIN_OF_VALIDITY.md). Evidências:
`validation/diagnostics/ss1_mesh_20261123/evidence/r26/` (`SHA256SUMS`).

Estados: PASS / FAIL / BLOCKED / EXPLORATORY / NOT_IMPLEMENTED / NOT_VERIFIED. "Parcial" indica que o requisito foi
cumprido só numa parte do domínio, com a parte restante explicitada.

## 1. Capacidades exigidas (P6)

| Componente | Resultado exigido | Situação | Evidência principal |
|---|---|---|---|
| Formulação Burr | Preservada | **PASS** | domínio único, massas + momento da mistura com inércia, drift-flux, VF, Roe/MUSCL, Euler/BDF2, SUBCELL/ALE, RH/GCL inalterados. Única alteração de código da R26 = transição opt-in `bendiksen_transition='LINEAR'`; padrão byte-idêntico (§ 9 do relatório) |
| Equilíbrio | Qualificado | **PASS** | testes hidrostáticos; 112 de 113 estacionários discretos convergidos (Newton Δt = ∞; 104 em N51 + 8 em N101), resíduo ≤ 2,3·10⁻⁹ escalado; 1 ponto da grade sem estacionário registrado |
| Conservação | Verificada | **PASS** | massas: mediana 4·10⁻¹² kg (líquido) e 5·10⁻¹⁴ kg (gás), pior caso 2·10⁻⁹ relativo ao escoado; momento total ≤ 3·10⁻⁷ Pa; observação sobre a atribuição por segmento nos eventos de frente |
| Positividade | Domínio demonstrado | **PASS** (derivação) / **FAIL** (precisão do `GAS`) | Euler positivo para qualquer β; condição de histórico do BDF2; cadeia 1625 isolada (representabilidade após drenagem acústica); `GAS` com erro O(Δs) em faces bifásicas (+1,7 % em T) → `WAVE` referência, `GAS` só robustez |
| Contracorrente | Qualificada ou delimitada | **DELIMITADA** | Chexal: raízes múltiplas (Hölder 0,001), recusa 1071 mantida; Bendiksen: \|Fr_j\| < 3,495, α < α_c; LINEAR implementado mas o cruzamento sustentado não é qualificado; dados de contracorrente inclinada BLOCKED (Ghiaasiaan indisponível) |
| Euler/BDF2 | Verificados | **PASS** | caso 2: os dois convergem para o mesmo T_∞ (Euler ordem 1; BDF2 ordem aparente 1,42 pelos reinícios de histórico nos eventos de frente) |
| Roe/MUSCL | Verificados | **PASS** | MUSCL convergido em N51 dentro da resolução; Roe 1ª ordem (−0,26 s em N201); Jacobiano MUSCL em quádrupla exato |
| SUBCELL/ALE | Qualificado | **Parcial** | ciclos estabelecidos com formação, cruzamento, recessão e saída da frente; restart bit a bit. **Falha** na formação do selo em vazões baixas com refluxo de líquido no riser (família B, 1623) |
| Restart | Determinístico | **PASS** | guarda → parada → retomada bit a bit; 4 corridas mortas pela emergência retomadas; STEP/LINEAR bit a bit; regressão de restart Euler/BDF2 |
| Convergência | Incerteza fundamentada | **PASS** (caso 2) | T_∞ = 78,88 ± 0,07 s; A_∞ = 0,2128 ± 0,0005 bar; travamento de fase ±Δt/2; N401 INDETERMINATE (custo); demais casos sem estudo de convergência |
| SS1/SS2/SS3 | Avaliados | **Avaliados**: SS1/SS2 PASS modelo–modelo, FAIL experimental; SS3 NOT_VERIFIED | 12 ciclos estabelecidos (6 SS1, 6 SS2), período a ±4 % e ΔP_b a ±8 % do BBN; 7 STABLE coerentes com o linear; 19 paradas atribuídas às famílias A (transição Fr_j = 3,5 do Bendiksen) e B (formação do selo com refluxo de líquido) |
| Mapas de estabilidade | Calculados | **PASS** (linear) / **Parcial** (não linear) | linear: 63 pontos de grade + 41 casos + 8 em N101, concordância 40/41 (N51) e 41/41 com N101 nos marginais; não linear: 38 casos nos pontos publicados (19 válidos, 19 paradas atribuídas), sem interpolação |
| Limitações | Documentadas | **PASS** | domínio de validade; recusas e paradas explícitas; incidentes |

## 2. Gates por fase

| Fase | Gate | Estado | Evidência / motivo |
|---|---|---|---|
| P−1.1/1.2 | backup e integridade | **PASS** | 114 MB fora do VHDX; restauração de 16 refs e 22 HEADs verificada |
| P−1.3/1.4 | orçamento seguro por atividade | **PASS** | `guard26.sh`: orçamento da atividade separado do risco externo; emergência real às 12:52 tratada sem perda (§ 11) |
| P−1.5 | saída compacta | **PASS** | gzip verificado por SHA-256, razão 3,6–4,1, leitor `r26_io.py` |
| P−1.6 | guarda/checkpoint/restart | **PASS** | parada preventiva + retomada bit a bit (teste) e 4 retomadas reais após a emergência |
| P0 | baseline reproduzível | **PASS** | `R25_CATENARY_BASELINE.json`; auditoria dos critérios de ciclo |
| P1.1 | base experimental de contracorrente | **BLOCKED** | Ghiaasiaan 1995/1997 sem texto completo por fontes legítimas (registro OSTI 46152; ScienceDirect 403) |
| P1.2 | mecanismo do 1071 | **PASS** | 3 raízes a 40 dígitos; C3 Hölder 0,001; limitação matemática da correlação, não da implementação |
| P1.3 | domínio de recuperação | **PASS** (delimitado) | faixa múltipla de 12–14 % de U₃ acima da reversão; Bendiksen única para α < α_c fora de Fr = 3,5 |
| P1.4 | transferência adimensional | **PASS** | Eo 49 × 370, D* 7 × 19, La 0,14 × 0,05; mesma categoria não implica equivalência; SS1 de referência sem contracorrente |
| P1.5 | fechamento alternativo | **PASS** (domínio demonstrado) | Bendiksen com transição LINEAR do código original (opt-in, 320 verificações, hiperbólico); cruzamento sustentado de Fr = 3,5 não qualificado; regime-dependente rejeitado |
| P1.6 | influência sobre SS1 | **EXPLORATORY** | Bhagwat +4,94 s (+6,5 %), Chexal 1071 em 108,8 s; nenhum fechamento escolhido pelo experimento |
| P2.1 | positividade GAS/ACOUSTIC | **PASS** (positividade) / **FAIL** (precisão do GAS) | derivação; 1625 isolado; GAS ativo em ≈ 1/3 das faces, +1,7 % em T em N51, erro O(Δs) que cai com a malha |
| P2.2 | RESERVOIR/3621 | **BLOCKED** (mecanismo específico demonstrado) | configuração H7 com λ₂(U_L1) > s em todas as 2285 recusas |
| P2.3 | Jacobianos em alta precisão | **PASS** (MUSCL quádrupla) / **NOT_VERIFIED** (U₃ célula 64) | 306 colunas; Jacobiano exato do limitador confirmado como causa do custo do GAS (−64 % de iterações de Newton) |
| P2.4 | qualificação integrada | **PASS** no domínio / **FAIL** formação do selo em vazões baixas | tabela § 4.4 |
| P3.1 | ordem e erro temporal | **PASS** | escada de Δt; BDF2 p = 1,42 explicado; Euler e BDF2 com o mesmo limite |
| P3.2 | ordem espacial ou comportamento não assintótico | **PASS** (não assintótico demonstrado) / N401 **INDETERMINATE** (custo) | erro espacial do período < quantum de Δt; etapas convergem com p ≈ 1,9 |
| P3.3 | incerteza numérica | **PASS** (caso 2) | T_∞ = 78,88 ± 0,07 s |
| P4.1 | matriz rastreável | **PASS** | 41 casos BBN 2010 (Tab. 3 e 4), fonte por caso; correção 33 → 41 documentada |
| P4.2 | equilíbrio e estabilidade | **PASS** | 104 estacionários em N51 + 8 em N101; espectro exato; 40/41 (N51), 41/41 com N101 nos marginais |
| P4.3 | SS1 preditivo em casos independentes | **PASS** (modelo–modelo) / **FAIL** (preditivo, contra o experimento) | 6 SS1 estabelecidos em casos independentes, período a ±4 % do BBN; ΔP_b 41–86 % abaixo do experimento; auditoria do momento localiza o déficit no inventário expulso |
| P4.4 | SS2/SS3 | **PASS** (SS2) / **NOT_VERIFIED** (SS3, limitação específica identificada) | 6 SS2 estabelecidos (T4C03 = SS2 experimental); os 9 casos SS3 param nas famílias A (transição Fr_j) e B |
| P4.5 | critérios congelados | **PASS** | `CRITERIA_R26.json` antes dos resultados; níveis de evidência separados (§ 6.6) |
| P5 | mapa-piloto | **PASS** (entregável) / **Parcial** (fronteiras não lineares) | linear com sensibilidade de malha; não linear só nos pontos publicados, sem interpolação |
| P6 | prontidão | **RESEARCH_ONLY** | § 8 |
| Regressões | suíte completa no binário final | **PASS** | § 9 |


## 3. Prontidão

**Decisão: `RESEARCH_ONLY`.** Está definido um candidato a `CATENARY_V1_RC_RESTRICTED`, mas a versão restrita **não**
é proposta nesta rodada.

**Demonstrado no domínio declarado:**

- A formulação de Burr está preservada e verificada no código: 41/41 testes, padrão byte-idêntico e restart bit a bit.
- A convergência foi demonstrada no caso de referência, T_∞ = 78,88 ± 0,07 s.
- A análise de **estabilidade linear** concorda com o tipo experimental em todo o mapa publicado (41 casos, 41/41 com
  N101 nos pontos marginais), com sensibilidade de malha medida na fronteira.
- **O PRIMS-F reproduz o modelo publicado de Burr/BBN** em 12 ciclos-limite estabelecidos (SS1 e SS2), com
  período a ±4 % e ΔP_b a ±8 % do BBN.

**Gates essenciais ainda abertos para um transitório preditivo:**

1. **Cobertura.** O transitório não linear completa em 19 dos 38 casos executados. Os demais param
   nas famílias A (transição Fr_j = 3,5 do Bendiksen, limitação constitutiva) e B (formação do selo com refluxo de
   líquido, falha do solver T1). A família B atinge justamente as vazões baixas do SS1/SS2 experimental.
2. **SS3 não avaliado:** nenhum dos 9 casos SS3 completa.
3. **Sem guarda prévia de domínio.** As regiões excluídas terminam em recusas explícitas (nunca num resultado
   silencioso), mas só depois de rodar: nada recusa um deck fora do domínio antes da execução. O pedido exige
   regiões "protegidas por guardas" para uma versão restrita.
4. **Validação experimental quantitativa: FAIL.** ΔP_b fica 19–86 % abaixo do experimento, um déficit do inventário
   expulso no blowdown que vem do modelo. O fechamento constitutivo domina a incerteza do período (+6,5 % entre
   Bendiksen e Bhagwat).

**Candidato `CATENARY_V1_RC_RESTRICTED` (para uma próxima rodada).** Escopo:

- estabilidade linear do estacionário em todo o mapa;
- transitório SS1/SS2 no nível do modelo de Burr na região j_l0 ≳ 0,3 m/s e j_g0 ≲ 0,7 m/s, a 2–2,8 bar a, na
  geometria de Wordsworth, com a configuração numérica da § 4 do domínio.

Condições para propor: (i) guarda prévia de domínio no deck; (ii) correção ou recusa prévia da família B; (iii) estudo
de convergência em pelo menos um caso SS2 e um caso de outra pressão. A versão `CATENARY_V1_RC_QUALIFIED` exige,
além disso, um fechamento de deslizamento do riser com dados para o blowdown e a transição de regime, e validação
quantitativa da amplitude.

# R27 — STATUS (fonte de continuidade)

Atualizado: 2026-11-30 ~13:45 (-03, relógio do WSL). Rodada **finalizada por decisão do usuário** após três paradas
preventivas de disco causadas pela expansão do pagefile do Windows (pressão de memória do sistema, fora do WSL).

## Branch e HEAD

- Branch `feature/r27-catenary-qualification-20261130` a partir de `df7f201` (main após o merge do PR #6).
- Commits: `cad62ce` (P0 restart), `4e2db53` (famílias B e A, opt-in), `a5953ec` (guardas de domínio + testes do
  classificador) e o commit de documentação/evidências desta auditoria.
- Nada enviado ao remoto; nenhum merge.

## Matriz de prioridades

| ID | Atividade | Status | Evidência | Commit | Bloqueio |
|---|---|---|---|---|---|
| P−1.1 | backup R26 | PASS | `artifacts/primsf-r27-20261130/backup`, restauração isolada = binário R26 | — | — |
| P−1.2 | armazenamento | PASS (com 3 incidentes externos) | `evidence/operations/` | — | pagefile do Windows |
| P−1.3 | memória de auxiliares | PASS | `guard27.sh`, testes | — | — |
| P−1.4 | sincronizar com main | PASS | branch de `df7f201` | — | — |
| P−1.5 | restart publicado | PASS | `RESTART_AUDIT.md` | cad62ce | — |
| P0.1 | baseline R26 | PASS | `R26_CATENARY_BASELINE.json` | docs | — |
| P0.2 | restart step0 | PASS | D1–D5 BE/BDF2 | cad62ce | — |
| P0.3 | jacobiano MUSCL | PASS (R26) / U₃ célula 64 NOT_RUN | `MUSCL_JACOBIAN_QUAD_AUDIT.md` | — | ferramenta de restart em quádrupla |
| P0.4 | classificador | PASS | 12 testes | a5953ec | — |
| P1.1 | reproduzir T3C04/T4C09 | PASS | fixtures FB_* | docs | — |
| P1.2 | causa T1 | PASS | despejos, `FAMILY_B_SEAL_REFLUX.md` | — | — |
| P1.3 | curvas de onda | PASS | `JUNCTION_WAVE_CURVES.md`, teste 464 | 4e2db53 | — |
| P1.4 | novas configurações | PARTIAL (H9 analisada, não implementada) | `JUNCTION_WAVE_CURVES.md` § 5 | — | fechamento de bolhas descendentes inexistente |
| P1.5 | qualificar 1623/3623 | PASS | `ACOUSTIC`, fixtures 5/5 | 4e2db53 | — |
| P1.6 | RESERVOIR/3621 | BLOCKED | `FAMILY_B_SEAL_REFLUX.md` § 4 | — | dado do separador (gás, α → 1) |
| P1.7 | campanha B | PARTIAL | `R26_R27_COMPARISON.md` | — | recurso |
| P2.1 | Bendiksen original | PASS (conferido após o fechamento; 3 divergências documentadas, sem mudança de código) | `FAMILY_A_BENDIKSEN.md` § 1, `evidence/bendiksen1984/` | docs | — |
| P2.2 | auditar LINEAR | PASS | 18 despejos | — | — |
| P2.3 | semissuave | PARTIAL (critério do localizador corrigido; Newton semissuave externo não implementado) | `FAMILY_A_BENDIKSEN.md` | 4e2db53 | — |
| P2.4 | hiperbolicidade | PASS (perda acima de α_c) | `HYPERBOLICITY_ANALYSIS.md` | — | — |
| P2.5 | T3C11 | PARTIAL (atravessa +30 s; SS3 não estabelecido) | fixtures | — | recurso |
| P2.6 | 13 casos A | PARTIAL | matriz | — | recurso |
| P3.1 | GAS evanescente | PARTIAL (R26) | | — | — |
| P3.2 | U₃ célula 64 | NOT_RUN | | — | ferramenta |
| P3.3 | travamento temporal | PARTIAL | `SPATIAL_TEMPORAL_CONVERGENCE.md` | — | recurso |
| P3.4 | convergência SS2 | NOT_RUN | | — | recurso |
| P3.5 | outra pressão | NOT_RUN | | — | recurso |
| P3.6 | N401 | PARTIAL (perfil) | `N401_PERFORMANCE.md` | — | otimização exige qualificação |
| P4.1 | regressão global | PARTIAL / INCOMPLETE | `R27_CASE_MATRIX.csv`, `evidence/regression` | — | recurso |
| P4.2 | fronteiras | PARTIAL | `DOMAIN_OF_APPLICABILITY.md` | — | — |
| P4.3 | SS3 independente | NOT_RUN | | — | recurso |
| P4.4 | guarda prévia | PASS | 15 testes | a5953ec | — |
| P4.5 | guarda em execução | PASS | OFF/WARN/STOP | a5953ec | — |
| P4.6 | RC | PASS (decisão emitida: NO_GO) | `CATENARY_V1_RC_READINESS.md` | docs | — |

## Próxima ação (rodada seguinte)

1. Rodar o mapa de 41 casos com o conjunto R27 e `domain_monitor='STOP'` com memória estável (pagefile de tamanho fixo
   ou máquina sem a carga atual). As corridas interrompidas têm restart preservado: `R27_T3C01`, `R27_T3C02`,
   `R27_T3C13`, `R27_T3C18`, `R27_T4C08` (retomar com `resume27.sh`).
2. Convergência de um SS2 da caixa (T4C03) e de um caso a ~2,7 bar.
3. Contorno de topo para refluxo (dado do separador) antes de ampliar o domínio para vazões baixas.
4. Decisão do usuário sobre a forma de Bendiksen (`FAMILY_A_BENDIKSEN.md` § 1.5): manter a forma impressa de BBN 2010
   como referência de reprodução, ou criar uma variante opt-in com a forma do original (sen²θ, transição contínua no
   intervalo medido), qualificada à parte.

## Adendo pós-rodada (2026-11-30)

O usuário forneceu o artigo original de Bendiksen (1984). P2.1 passou de PARTIAL a PASS: a forma de BBN coincide com o
original na relação de deriva, no Fr, no limiar 3,5, no ramo alto e no U_d do ramo baixo; diverge na forma angular de C₀
(original: sen²θ) e na natureza da transição (original: v_B contínuo; troca em Fr ≈ 2,3 para θ ≤ 30°); o ramo alto e a
transição não foram medidos em D ≈ 5 cm. Os dados de escoamento descendente corroboram em ~10 % o limite de
admissibilidade da junção (j* = 0,376 m/s × 0,418 m/s medido em D = 5 cm, θ = −5°). Vereditos inalterados.

## Recursos ao final

C: ~8 GB livres (pagefile do Windows 32 GB após expansões; volta ao tamanho inicial ao reiniciar o Windows); resultados
brutos em `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27`.

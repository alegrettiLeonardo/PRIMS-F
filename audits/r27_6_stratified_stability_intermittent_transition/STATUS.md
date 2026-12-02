# R27.6 — STATUS (memória persistente da rodada)

Branch `feature/r27-6-stratified-stability-intermittent-transition` (de 8c6bccf, R27.5). Worktree WSL
`~/Documentos/PRIMS-F-ss1-mesh-20261123`; resultados em `~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r276`.

## Gates

| gate | estado |
|---|---|
| G0 disco / supervisor / scripts / bundles / identidade binária | PASS (C: ≥ 13 GiB, alvo 20 GiB não atingido — consumo do lado Windows) |
| G0 regressão R27.5 (`prims_f_r275_i`) | PASS 8/8 (GFH_T3C05: referência gerada por binário intermediário; 1adae47 = f6309fa nesse par); baseline R275_STRATIFIED_ACOUSTIC_BASELINE = `r276/runs/QR_i_*` |
| P1 hiperbolicidade | PASS — primeiro estado não hiperbólico = intermediário da curva integral da onda 1 na faixa 2000 < Re_l < 2200 de u_i (PROVEN) |
| P2 estabilidade interfacial / critério | PASS — T3C11: limite físico (IKH, T&D, estrutural) antes da perda matemática; T3C05: artefato da faixa |
| correção | `interfacial_velocity_transition='MONOTONE'` (opt-in): elimina o artefato espectral (candidatos complexos 45 271 → 1 420 em T3C11, 112 232 → 2 em T3C05) mas não muda desfechos; T3C11 completa 130 s também com o padrão (a parada R27.5 em 102,404 s era de corridas interrompidas com binários intermediários); T3C05 para em 41,084 s/44,703 s por necessidade física de fechamento intermitente na junção |
| unitários | 49/49 PASS; Python 150/150 + 22/22 PASS |
| identidade binária final | 485ac47 recompilado = `c9ed6ae0aefb2654` = binário das corridas |
| regressão padrão do binário final | PASS 8/8 (`qreg_k`; T3C02 900 s idêntico) |
| publicação | branch publicada (sem force); PR #7 mergeado pelo dono do repositório (0824aa3, head 756d259); acompanhamento no PR Draft #8, sem merge pelo agente; CI da branch 49/49 PASS desde 7366ee8 (`main` em 0824aa3 ainda falha pelo TIMEOUT corrigido no #8) |
| janela estendida T3C11 (`D_T3C11_330`) | dois ciclos SS1 (intervalo 78,21 s) até 258,570 s (9621, refluxo na junção na reabertura da base); experimento = SS3 → **regime divergente** |

## Commits

5271b27 ferramentas · 485ac47 solver + testes · 38abd24 diagnósticos · 47d07c1 auditoria · 756d259 handoff ·
7366ee8 orçamento de tempo do CI · fechamento da janela estendida (commit seguinte)

## Corridas desta rodada

M_T3C05_IM / M2_T3C05_IM (MONOTONE, 9623 em 41,084 s) · M_T3C11_A2 (MONOTONE, 130 s) · K_T3C05_IM (padrão +
BARNEA1991: 112 032 de 112 232 eventos na faixa de u_i) · qreg_i (8 pares) · qreg_k · QR_d274_GFH_T3C05 ·
K_T3C11_A2 · K_T3C05_H2M_IN · M_T3C05_H2M · R_T3C11_A2_i · D_T3C11_330 (padrão, 258,570 s). `E_T3C11_330` (MONOTONE)
abortada pelo operador para reordenar a fila; `E2_T3C11_330` não lançada (custo 3,8×).

## Próxima sessão

1. Fechamento intermitente na junção (critério físico da seção 1 de `FLOW_REGIME_TRANSITION_CRITERION.md`) — exigido
   por T3C05 e pela reabertura da base do riser após o blowout em T3C11 (258,570 s).
2. Divergência de regime em T3C11 (SS1 simulado × SS3 experimental): verificar desde t = 0, com malha/passo, antes
   de qualquer conclusão constitutiva; sem ajuste de parâmetros.
3. T3C11 e T3C05 desde t = 0 com MONOTONE; convergência de malha/tempo.
4. Decisão do usuário sobre promover `MONOTONE` (mudança constitutiva).

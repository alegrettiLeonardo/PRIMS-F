## 6. Regressões

Binário final `prims_f_r22f`, reconstruído das fontes do commit `6bc0cc8`.

@REGR_TABLE@

O comportamento padrão é idêntico byte a byte: nenhuma das opções novas altera um caminho existente quando
desligada, e nenhuma entra na assinatura do restart (não mudam o estado nem o formato; a continuação só é bit a
bit quando a opção não muda no reinício).

## 7. Figuras

Em `validation/diagnostics/ss1_mesh_20261123/evidence/r22/fig/` (Matplotlib; campos 1D em s–t ou sobre a
geometria real do oleoduto e da catenária; nada é apresentado como CFD 3D):

| Arquivo | Conteúdo |
|---|---|
| `eos_density.png` | ρ_g(p) das duas EOS (e a isentrópica, só como referência) e coeficientes |
| `steady_states.png` | estacionários das duas EOS com os valores do BBN |
| `doe23_effects.png` | efeitos principais e interações do DOE 2³ para dez respostas |
| `doe23_pressure.png` | pressão na base do riser no último ciclo, oito casos, com BBN e experimento |
| `doe23_stages.png` | decomposição das quatro etapas, oito casos e BBN |
| `outlet_flows.png` | j_l e j_g na saída (A, E, H) com os intervalos do BBN |
| `spacetime_E.png`, `spacetime_A.png` | diagramas s–t de α, p, u_g, u_l |
| `fronts_inventories.png` | trajetórias das frentes e inventários de gás e líquido |
| `momentum_balance.png` | termos do balanço de momento do riser |
| `compression.png` | massa de gás do oleoduto × pressão no intervalo selado, com p V_g/K |
| `refinement.png` | período × Δt e × N (EOS de Burr) |
| `limiters.png` | período, excursão e α máx. por limitador |
| `bdf2_fallback.png` | fração de passos em Euler e localização dos recuos do BDF2 |
| `comparison.png` | período, excursão e comprimento alagado: experimento, BBN, PRIMS-F |
| `cycle_E.gif`, `cycle_E_frames.png`, `cycle_E_profiles.png` | um ciclo estabelecido do caso E sobre a geometria (holdup por célula, frentes rastreadas) |

Não gerados: mapas de estabilidade (P3.5 não executado); visualização PyVista (as figuras sobre a geometria
usam Matplotlib, como na rodada 19).

## 8. Pendências, em ordem de impacto

1. **Amplitude de pressão (0,2 contra 0,51 bar).** Testar o que hoje é só hipótese: (a) entrada de gás e
   pressão do separador variáveis no tempo, com as séries da Fig. 10 do BBN (exige contorno de entrada
   dependente do tempo, não existente); (b) fechamento alternativo no blowdown (bloqueado pela contracorrente
   inclinada de Chexal, P3.4).
2. **Derivada do limitador de positividade no Jacobiano** (dψ/dU): é o que impede `gas_residual_scale='FLUX'`
   e o que estaciona o Newton em células com salto de muitas ordens de grandeza no gás.
3. **Selo intermitente com BDF2 e Δt ≤ 0,015625 s** (9621 em 25,3 s: selo → desbloqueio → selo em três passos
   consecutivos; a configuração de ondas da junção é violada no estado aceito). Sem esse nível, o BDF2 tem só
   dois níveis temporais qualificados.
4. **Refluxo pela junção** (3621): o solver T1/H4/H7 exige λ₂, λ₃ > 0 no riser; sem isso o contorno
   `RESERVOIR` não pode ser qualificado de ponta a ponta.
5. **Ordem espacial:** N201 com a EOS de Burr (≈ 4× o custo de N101) para ter três níveis.
6. **Coluna U3 da célula da frente** e **auditoria quádrupla com MUSCL**: exigem leitura de restart no binário
   quádruplo.
7. **Líquido incompressível de Burr**, **P3.4** e **P3.5**: não iniciados.
8. **Disco:** o VHDX do WSL e o arquivo de paginação compartilham o C:; campanhas com mais de 4 corridas
   paralelas ou leitura de dezenas de GB derrubam o WSL. Compactar o VHDX (roteiro em
   `artifacts/disk-cleanup-v2-20261124/procedure/`, exige elevação) antes da próxima campanha longa.

## 9. Reprodução

```bash
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; D=$W/validation/diagnostics/ss1_mesh_20261123
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r22
cd $W && git checkout 6bc0cc8 && make -j3 FC=gfortran LIBS='-llapack -lblas'    # bin/prims_f == prims_f_r22f
FC=gfortran LIBS='-llapack -lblas' python3 scripts/run_unit_tests.py              # 36/36

# linha de base isotérmica (ponto E do DOE) e os demais pontos
export BIN=$W/bin/prims_f RUNS=$Q/runs DECKS=$Q/decks BASE=$D/baselines/fixtures/BEN_N51_dt0.125.nml
$D/baselines/run_baseline.sh BURR_ISOTHERMAL_SS1_BASELINE D8_E_N51 86000 time_dim=800.0 dt_max_s=0.0625 \
  global_balance=.true. "restart_write='LAST'" checkpoint_interval_s=20.0 \
  "initial_u_file='$D/baselines/fixtures/U_ISO_N51_dp250.txt'"
#   F: + "time_scheme='BDF2'" "bdf2_admissibility='HISTORY'"      G: + "spatial_reconstruction='MUSCL'" "muscl_limiter='VANLEER'"
#   A–D: baseline R21_SS1_BASELINE, sem initial_u_file (o deck aponta para o estado barotrópico)
#   conjunto robusto: R22_SS1_ROBUST / BURR_ISOTHERMAL_SS1_ROBUST

# análises, tabelas e figuras
python3 $D/r22_doe23.py $Q/analysis/doe23.json A:$Q/runs/D8_A_N51 ... H:$Q/runs/D8_H_N51
python3 $D/r22_physics.py $Q/runs/D8_E_N51 $Q/analysis/phys_E.json 84162.75      # K = R T (117649.0 para A–D)
python3 $D/r22_eos_audit.py $Q/runs/SS_ISO_N51 $Q/analysis/eos_audit_SS_ISO_N51.json
PRIMS_SGR_DUMP=dump.txt ./test_structured_gas_row && python3 $D/r22_eigen_reference.py dump.txt eigen_reference.json
python3 $D/r22_figures.py $Q/fig $Q/analysis $Q/figruns $RES/r13/runs/SS_BEN_N51 $Q/runs/SS_ISO_N51
```

Fixtures das falhas (restart nativo, segundos de execução): `r21/runs/DOE_B_N101/restart.dat` (3133),
`r21/runs/TR_B_N51_dt0.125/restart.dat` (9623), `r22/runs/XD_N101_FIX/restart_step916.dat` (6204),
decks `r21/decks/TR_{A,B}_N51_dt0.015625*.nml` (6200, desde t = 0).

## 10. Referências consultadas nesta rodada

- Baliño, J. L.; Burr, K. P.; Nemoto, R. H. (2010). *Modeling and simulation of severe slugging in air–water
  pipeline–riser systems*. Int. J. Multiphase Flow 36, 643–660: §2 (Eqs. 1–42: modelo, EOS isotérmica Eq. 19,
  Bendiksen Eqs. 32–36, junção Eqs. 39–41), Tabela 1, Tabela 3 (caso 2), §7 (parâmetros, estacionário, etapas),
  Figs. 9, 10, 17, 19, 20.
- Dissertação (Leonardo): Tabelas 6.1 e 6.2 (p. 106–107).
- Burr, K. P., *Modelagem unidimensional de sistema oleoduto–riser* (auditoria da rodada 21, §2, mantida).
- Flåtten & Munkejord (2006), Evje & Flåtten (2007), Chexal et al. (1992), Malekzadeh et al. (2012),
  Nemoto (2008): não relidos nesta rodada (valem as leituras das rodadas 15–21). Montgomery (2002) e
  Ozaki & Hibiki (2015) não estão na máquina.

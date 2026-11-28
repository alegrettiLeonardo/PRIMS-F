#!/bin/bash
# R26 P3 space-time convergence campaign (Burr isothermal EOS, constant BCs, Bendiksen riser, robust option set of the
# R24 convergence runs, 650 s, metrics = last cycles after 250 s). Each job waits for a guard slot (HEAVY: one at a time).
set -u; exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123; Q=$RES/r26; L=$Q/launch26.sh
ROE=$RES/r24/runs/H2_F_N101_dt0.03125          # BDF2/Roe + RESTART, N101, dt 0.03125 (stopped at 137 s by the R24 guard)
MUS=$RES/r24/runs/S3_H_N201                    # BDF2/MUSCL(VANLEER) + RESTART, N201, dt 0.0625
# heavy (serialized by the guard)
bash $L HEAVY 120 resume $ROE P3T_R101_dt03
bash $L HEAVY 250 rerun $MUS P3T_M101_dt03 nodes=101 n_riser=101 dt_max_s=0.03125
bash $L HEAVY 450 rerun $MUS P3T_M201_dt03 dt_max_s=0.03125
bash $L HEAVY 600 rerun $MUS P3S_M401 nodes=401 n_riser=401
bash $L HEAVY 500 rerun $ROE P3S_R401 nodes=401 n_riser=401 dt_max_s=0.0625
# medium
bash $L MEDIUM 60 rerun $MUS P3T_M51_dt125 nodes=51 n_riser=51 dt_max_s=0.125
bash $L MEDIUM 80 rerun $MUS P3T_M51_dt0625 nodes=51 n_riser=51
bash $L MEDIUM 120 rerun $MUS P3T_M51_dt03 nodes=51 n_riser=51 dt_max_s=0.03125
bash $L MEDIUM 90 rerun $MUS P3T_M101_dt125 nodes=101 n_riser=101 dt_max_s=0.125
bash $L MEDIUM 70 rerun $ROE P3T_R101_dt125 dt_max_s=0.125
sleep 20; ls $Q/jobs/*.sh | wc -l; pgrep -af '^[^ ]*bin/prims_f' | grep -o 'decks/[A-Za-z0-9_.]*' ; tail -1 $Q/guard/samples.tsv

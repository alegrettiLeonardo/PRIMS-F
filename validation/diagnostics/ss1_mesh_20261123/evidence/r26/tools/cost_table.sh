#!/bin/bash
# R26 P-1.3: cost per run class from R24/R25 runs (deck = decks/ID.nml, body only)
exec < /dev/null
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
val() { grep -a -v '^\s*!' "$1" | grep -a -i -m1 -E "^\s*$2\s*=" | sed "s/.*=//;s/[ ,']//g"; }
printf "run\tNr\tNp\tdt\tscheme\trecon\tt_end\twall_s\tMB\tMB_per_100s\twall_per_100s\n" > /tmp/r26_cost.tsv
for d in $RES/r24/runs/* $RES/r25/runs/*; do
  [ -d $d ] && [ -f $d/steps.csv ] || continue; id=$(basename $d); r=$(basename $(dirname $(dirname $d)))
  deck=$RES/$r/decks/$id.nml; [ -f $deck ] || continue
  Nr=$(val $deck N_riser); Np=$(val $deck N_pipe); dt=$(val $deck dt_max); sc=$(val $deck time_scheme); rc=$(val $deck spatial_reconstruction)
  read -r t w < <(tail -1 $d/steps.csv | awk -F, '{print $2+0, $NF+0}')
  mb=$(du -sm $d | cut -f1)
  awk -v r=$id -v a="$Nr" -v b="$Np" -v dt="$dt" -v sc="${sc:-BE}" -v rc="${rc:-ROE}" -v t="$t" -v w="$w" -v mb=$mb 'BEGIN{if(t>50) printf "%s\t%s\t%s\t%s\t%s\t%s\t%.0f\t%.0f\t%d\t%.1f\t%.0f\n", r,a,b,dt,sc,rc,t,w,mb,100*mb/t,100*w/t}' >> /tmp/r26_cost.tsv
done
# one line per class (longest run), plus class means
awk -F'\t' 'NR>1{k=$2"/"$3"|"$4"|"$5"|"$6; n[k]++; mw[k]+=$11; mm[k]+=$10; if($7>best[k]){best[k]=$7; ex[k]=$1}} END{printf "class(Nr/Np|dt|scheme|recon)\truns\tmean_wall_per_100s\tmean_MB_per_100s\texample(longest)\n"; for(k in n) printf "%s\t%d\t%.0f\t%.1f\t%s\n", k, n[k], mw[k]/n[k], mm[k]/n[k], ex[k]}' /tmp/r26_cost.tsv | sort
cp /tmp/r26_cost.tsv ~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r26_cost_r24_r25.tsv 2>/dev/null || true
echo; for f in job.sh rerun.sh resume.sh; do echo "== r25/$f"; cat $RES/r25/$f; done

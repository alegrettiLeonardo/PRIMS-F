#!/bin/bash
G=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25/guard
head -1 $G/samples.tsv; tail -1 $G/samples.tsv
awk -F'\t' 'NR>1{if(min==""||$2<min)min=$2; if($2>max)max=$2} END{print "C: free MB over the round min/max:", min, max}' $G/samples.tsv
df -BG / | tail -1; free -g | head -2
du -sh ~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r25

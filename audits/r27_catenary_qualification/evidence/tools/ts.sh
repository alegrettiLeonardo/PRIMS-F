#!/bin/bash
cd ~/Documentos/PRIMS-F-ss1-mesh-results-20261123
stat -c '%y %n' bin/prims_f_r27a bin/prims_f_r27_initA bin/prims_f_r27_initB bin/prims_f_r27_check_all ~/Documentos/PRIMS-F-ss1-mesh-20261123/scr/main.f90 ~/Documentos/PRIMS-F-ss1-mesh-20261123/scr/module_simulate_pipe_riser.f90 r27/logs/p0rst2.bg.log

#!/bin/bash
#DESC: for helping launch rstudio in 3 less steps on hoffman2

#COPY this into ~/.bashrc

   #runRSTUDIO () {
   #    screen -S s1 ~/runRSTUDIO.sh
   #}

qrsh -l h_rt=23:59:00,h_data=8G -pe shared 8 << 'EOF'
module load apptainer
apptainer run \
    -B "$SCRATCH"/rstudiotmp/var/lib:/var/lib/rstudio-server \
    -B "$SCRATCH"/rstudiotmp/var/run:/var/run/rstudio-server \
    -B "$SCRATCH"/rstudiotmp/tmp:/tmp \
    "$H2_CONTAINER_LOC"/h2-rstudio_4.1.0.sif
EOF


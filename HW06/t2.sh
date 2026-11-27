#!/bin/bash
#SBATCH --job-name=hw06_t2
#SBATCH --partition=instruction
#SBATCH --gres=gpu:1
#SBATCH --time=00:45:00
#SBATCH --output=t2_slurm.log
#SBATCH --error=t2_slurm.err

module load nvidia/cuda
cd ~/repo759/HW06
for p in $(seq 10 29); do
  n=$((2**p))
  for t in 1024 256; do
    res=$(./task2 $n 128 $t)
    echo "n=$n tpb=$t $(echo "$res" | tail -1)" >> t2.out
  done
done
EOF
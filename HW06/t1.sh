#!/bin/bash
#SBATCH --job-name=hw06_t1
#SBATCH --partition=instruction
#SBATCH --gres=gpu:1
#SBATCH --time=00:45:00
#SBATCH --output=t1_slurm.log
#SBATCH --error=t1_slurm.err

module load nvidia/cuda
cd ~/repo759/HW06
for p in 5 6 7 8 9 10 11 12 13 14; do
  n=$((2**p))
  for t in 1024 256; do
    res=$(./task1 $n $t)
    echo "n=$n tpb=$t $(echo "$res" | tail -1)" >> t1.out
  done
done
EOF
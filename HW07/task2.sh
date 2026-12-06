#!/bin/bash
#SBATCH --job-name=hw07_t2
#SBATCH --partition=instruction
#SBATCH --gres=gpu:1
#SBATCH --time=00:45:00
#SBATCH --output=t2_slurm.log
#SBATCH --error=t2_slurm.err

module load nvidia/cuda
cd ~/repo759/HW07
nvidia-smi --query-gpu=name --format=csv,noheader

nvcc task2.cu reduce.cu -Xcompiler -O3 -Xcompiler -Wall -Xptxas -O3 -std=c++17 -o task2

# (b) time vs N for threads_per_block = 1024 and 512
echo "N,tpb1024_ms,tpb512_ms" > task2_times.csv
for p in $(seq 10 30); do
  N=$((2**p))
  r1=$(./task2 $N 1024)
  r2=$(./task2 $N 512)
  echo "N=$N"; echo "$r1"; echo "$r2"
  echo "$N,$(echo "$r1" | tail -1),$(echo "$r2" | tail -1)" >> task2_times.csv
done
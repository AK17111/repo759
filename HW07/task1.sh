#!/bin/bash
#SBATCH --job-name=hw07_t1
#SBATCH --partition=instruction
#SBATCH --gres=gpu:1
#SBATCH --time=00:45:00
#SBATCH --output=t1_slurm.log
#SBATCH --error=t1_slurm.err

module load nvidia/cuda
cd ~/repo759/HW07
nvidia-smi --query-gpu=name --format=csv,noheader

nvcc task1.cu matmul.cu -Xcompiler -O3 -Xcompiler -Wall -Xptxas -O3 -std=c++17 -o task1

# (b) time vs n, block_dim = 16
echo "n,int_ms,float_ms,double_ms" > task1_times.csv
for p in 5 6 7 8 9 10 11 12 13 14; do
  n=$((2**p))
  res=$(./task1 $n 16)
  echo "n=$n"; echo "$res"
  echo "$n,$(echo "$res" | sed -n '3p;6p;9p' | paste -sd, -)" >> task1_times.csv
done

# (c) best block_dim at n = 2^14
echo "block_dim,int_ms,float_ms,double_ms" > task1_blockdim.csv
for bd in 8 16 32; do
  res=$(./task1 16384 $bd)
  echo "block_dim=$bd"; echo "$res"
  echo "$bd,$(echo "$res" | sed -n '3p;6p;9p' | paste -sd, -)" >> task1_blockdim.csv
done
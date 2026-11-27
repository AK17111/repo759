cat > t2.sh << 'EOF'
#!/bin/bash
#SBATCH --job-name=hw06_t2
#SBATCH --gres=gpu:1
#SBATCH --time=02:00:00
#SBATCH --output=t2.out
#SBATCH --error=t2.err

module load nvidia/cuda
for p in $(seq 10 29); do
  n=$((2**p))
  for t in 1024 256; do
    res=$(./task2 $n 128 $t)
    echo "n=$n tpb=$t $(echo "$res" | tail -1)"
  done
done
EOF
cat > t1.sh << 'EOF'
#!/bin/bash
#SBATCH --job-name=hw06_t1
#SBATCH --gres=gpu:1
#SBATCH --time=02:00:00
#SBATCH --output=t1.out
#SBATCH --error=t1.err

module load nvidia/cuda
for p in 5 6 7 8 9 10 11 12 13 14; do
  n=$((2**p))
  for t in 1024 256; do
    res=$(./task1 $n $t)
    echo "n=$n tpb=$t $(echo "$res" | tail -1)"
  done
done
EOF
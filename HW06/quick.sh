cat > quick.sh << 'EOF'
#!/bin/bash
#SBATCH --job-name=hw06_quick
#SBATCH --gres=gpu:1
#SBATCH --time=00:05:00
#SBATCH --output=quick.out
#SBATCH --error=quick.err

module load nvidia/cuda
./task1 64 1024
./task2 1000 3 256
EOF
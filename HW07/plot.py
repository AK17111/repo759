# plot.py -- run locally after copying the CSV files from Euler.
#   pip install matplotlib
#   python plot.py
import csv
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def read_csv(path):
    with open(path) as f:
        rows = list(csv.DictReader(f))
    return {k: [float(r[k]) for r in rows] for k in rows[0]}


# ---- task1.pdf: matmul time vs n (block_dim = 16) ----
d = read_csv("task1_times.csv")
plt.figure(figsize=(7, 5))
plt.plot(d["n"], d["int_ms"], "o-", label="int (matmul_1)")
plt.plot(d["n"], d["float_ms"], "s-", label="float (matmul_2)")
plt.plot(d["n"], d["double_ms"], "^-", label="double (matmul_3)")
plt.xscale("log", base=2)
plt.yscale("log")
plt.xlabel("n (matrix is n x n)")
plt.ylabel("Time (ms)")
plt.title("Tiled matrix multiplication, block_dim = 16")
plt.grid(True, which="both", alpha=0.3)
plt.legend()
plt.tight_layout()
plt.savefig("task1.pdf")
print("wrote task1.pdf")

# ---- task2.pdf: reduction time vs N, two threads_per_block values ----
d = read_csv("task2_times.csv")
plt.figure(figsize=(7, 5))
plt.plot(d["N"], d["tpb1024_ms"], "o-", label="threads_per_block = 1024")
plt.plot(d["N"], d["tpb512_ms"], "s-", label="threads_per_block = 512")
plt.xscale("log", base=2)
plt.yscale("log")
plt.xlabel("N (array length)")
plt.ylabel("Time (ms)")
plt.title("Parallel reduction (first add during load)")
plt.grid(True, which="both", alpha=0.3)
plt.legend()
plt.tight_layout()
plt.savefig("task2.pdf")
print("wrote task2.pdf")
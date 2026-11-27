import matplotlib.pyplot as plt

def load(path):
    series = {}
    with open(path) as f:
        for line in f:
            parts = line.split()
            if len(parts) != 3:
                continue
            n = int(parts[0].split("=")[1])
            tpb = int(parts[1].split("=")[1])
            t = float(parts[2])
            series.setdefault(tpb, []).append((n, t))
    return series

def plot(path, out, title, xlabel):
    series = load(path)
    plt.figure()
    for tpb, pts in sorted(series.items()):
        pts.sort()
        plt.plot([p[0] for p in pts], [p[1] for p in pts], "o-", label=f"threads/block={tpb}")
    plt.xscale("log", base=2)
    plt.yscale("log")
    plt.xlabel(xlabel)
    plt.ylabel("time (ms)")
    plt.title(title)
    plt.legend()
    plt.grid(True, which="both")
    plt.savefig(out, format="pdf")
    plt.close()

plot("t1.out", "task1.pdf", "Matrix multiplication", "n")
plot("t2.out", "task2.pdf", "1D stencil (R=128)", "n")
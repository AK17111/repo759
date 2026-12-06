// task2.cu -- tests reduce() on N random floats in [-1, 1].
// Usage: ./task2 N threads_per_block
// Output: the sum, then the time in ms

#include <cstdio>
#include <cstdlib>
#include <iostream>
#include <random>
#include <vector>

#include <cuda_runtime.h>

#include "reduce.cuh"

static void check(cudaError_t err, const char *what) {
  if (err != cudaSuccess) {
    std::fprintf(stderr, "CUDA error (%s): %s\n", what,
                 cudaGetErrorString(err));
    std::exit(1);
  }
}

int main(int argc, char *argv[]) {
  if (argc < 3) {
    std::fprintf(stderr, "Usage: %s N threads_per_block\n", argv[0]);
    return 1;
  }
  unsigned int N = (unsigned int)std::strtoul(argv[1], nullptr, 10);
  unsigned int tpb = (unsigned int)std::strtoul(argv[2], nullptr, 10);
  if (N == 0 || tpb == 0 || tpb > 1024) {
    std::fprintf(stderr, "N must be > 0 and threads_per_block 1..1024\n");
    return 1;
  }

  // Host array with random values in [-1, 1].
  std::vector<float> h_in(N);
  std::mt19937 gen(759);
  std::uniform_real_distribution<float> dist(-1.0f, 1.0f);
  for (unsigned int i = 0; i < N; ++i)
    h_in[i] = dist(gen);

  // Output array length = number of blocks in the first kernel call.
  unsigned int blocks = (N + 2 * tpb - 1) / (2 * tpb);

  float *d_in, *d_out;
  check(cudaMalloc(&d_in, (size_t)N * sizeof(float)), "cudaMalloc input");
  check(cudaMalloc(&d_out, (size_t)blocks * sizeof(float)),
        "cudaMalloc output");
  check(cudaMemcpy(d_in, h_in.data(), (size_t)N * sizeof(float),
                   cudaMemcpyHostToDevice),
        "cudaMemcpy H2D");

  cudaEvent_t start, stop;
  cudaEventCreate(&start);
  cudaEventCreate(&stop);

  cudaEventRecord(start);
  reduce(&d_in, &d_out, N, tpb);
  cudaEventRecord(stop);
  cudaEventSynchronize(stop);
  check(cudaGetLastError(), "reduce kernel");

  float ms = 0.0f;
  cudaEventElapsedTime(&ms, start, stop);

  // reduce() leaves the result in (*input)[0], i.e. d_in[0].
  float sum = 0.0f;
  check(cudaMemcpy(&sum, d_in, sizeof(float), cudaMemcpyDeviceToHost),
        "cudaMemcpy D2H");

  std::cout << sum << "\n" << ms << "\n";

  cudaEventDestroy(start);
  cudaEventDestroy(stop);
  cudaFree(d_in);
  cudaFree(d_out);
  return 0;
}
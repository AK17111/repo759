// task1.cu -- tests matmul_1 (int), matmul_2 (float), matmul_3 (double).
// Usage: ./task1 n block_dim
// Output (3 lines per type, int then float then double):
//   first element of C, last element of C, time in ms

#include <cstdio>
#include <cstdlib>
#include <iostream>

#include <cuda_runtime.h>

#include "matmul.cuh"

// Exit with a message if a CUDA call fails.
static void check(cudaError_t err, const char *what) {
  if (err != cudaSuccess) {
    std::fprintf(stderr, "CUDA error (%s): %s\n", what,
                 cudaGetErrorString(err));
    std::exit(1);
  }
}

// Small integer hash used as a fast, reproducible "random" generator on the
// GPU, so the matrices are filled directly in device memory.
__device__ __forceinline__ unsigned int hash32(unsigned int x) {
  x ^= x >> 16;
  x *= 0x7feb352dU;
  x ^= x >> 15;
  x *= 0x846ca68bU;
  x ^= x >> 16;
  return x;
}

// float/double: value in [-1, 1]
template <typename T> __device__ T make_val(unsigned int h) {
  return (T)((h & 0xFFFFFFU) / 16777215.0 * 2.0 - 1.0);
}

// int: value in [-10, 10] (small, so sums of 2^14 products cannot overflow)
template <> __device__ int make_val<int>(unsigned int h) {
  return (int)(h % 21U) - 10;
}

template <typename T>
__global__ void fill_kernel(T *a, size_t total, unsigned int seed) {
  size_t stride = (size_t)gridDim.x * blockDim.x;
  for (size_t i = (size_t)blockIdx.x * blockDim.x + threadIdx.x; i < total;
       i += stride) {
    a[i] = make_val<T>(hash32((unsigned int)i ^ (seed * 0x9E3779B9U)));
  }
}

// Allocates A, B, C in managed memory, fills them on the device, times one
// call to the given matmul function, prints first/last element and time,
// then frees everything (so the three types never occupy memory together).
template <typename T>
static void run(void (*mm)(const T *, const T *, T *, unsigned int,
                           unsigned int),
                unsigned int n, unsigned int block_dim) {
  size_t total = (size_t)n * n;
  size_t bytes = total * sizeof(T);

  T *A, *B, *C;
  check(cudaMallocManaged(&A, bytes), "cudaMallocManaged A");
  check(cudaMallocManaged(&B, bytes), "cudaMallocManaged B");
  check(cudaMallocManaged(&C, bytes), "cudaMallocManaged C");

  // Filling on the GPU puts the data in device memory before timing starts.
  fill_kernel<T><<<1024, 256>>>(A, total, 1U);
  fill_kernel<T><<<1024, 256>>>(B, total, 2U);
  check(cudaMemset(C, 0, bytes), "cudaMemset C");
  check(cudaDeviceSynchronize(), "fill");

  cudaEvent_t start, stop;
  cudaEventCreate(&start);
  cudaEventCreate(&stop);

  cudaEventRecord(start);
  mm(A, B, C, n, block_dim);
  cudaEventRecord(stop);
  cudaEventSynchronize(stop);
  check(cudaGetLastError(), "matmul kernel");

  float ms = 0.0f;
  cudaEventElapsedTime(&ms, start, stop);

  std::cout << C[0] << "\n" << C[total - 1] << "\n" << ms << "\n";

  cudaEventDestroy(start);
  cudaEventDestroy(stop);
  cudaFree(A);
  cudaFree(B);
  cudaFree(C);
}

int main(int argc, char *argv[]) {
  if (argc < 3) {
    std::fprintf(stderr, "Usage: %s n block_dim\n", argv[0]);
    return 1;
  }
  unsigned int n = (unsigned int)std::strtoul(argv[1], nullptr, 10);
  unsigned int block_dim = (unsigned int)std::strtoul(argv[2], nullptr, 10);

  if (n == 0 || block_dim == 0 || block_dim * block_dim > 1024) {
    std::fprintf(stderr,
                 "n must be > 0 and block_dim must be 1..32 "
                 "(block_dim^2 <= 1024 threads per block)\n");
    return 1;
  }

  run<int>(matmul_1, n, block_dim);
  run<float>(matmul_2, n, block_dim);
  run<double>(matmul_3, n, block_dim);

  return 0;
}
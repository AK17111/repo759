// matmul.cu -- tiled matrix multiplication (shared-memory tiles), templated
// so that the int, float and double versions share one implementation.

#include <cuda_runtime.h>

#include "matmul.cuh"

// Each block computes one block_dim x block_dim tile of C.
// Each thread computes one element of C.
// Shared memory holds one tile of A and one tile of B (dynamic size).
template <typename T>
__global__ void matmul_kernel(const T *A, const T *B, T *C, unsigned int n) {
  // Raw dynamic shared memory, aligned for the largest type we use (double).
  extern __shared__ __align__(sizeof(double)) unsigned char smem[];

  const unsigned int bd = blockDim.x; // block is bd x bd
  T *As = reinterpret_cast<T *>(smem); // tile of A: bd*bd elements
  T *Bs = As + bd * bd;                // tile of B: bd*bd elements

  const unsigned int tx = threadIdx.x;
  const unsigned int ty = threadIdx.y;
  const unsigned int row = blockIdx.y * bd + ty; // row of C for this thread
  const unsigned int col = blockIdx.x * bd + tx; // column of C for this thread

  T sum = 0;
  const unsigned int num_tiles = (n + bd - 1) / bd; // handles n % bd != 0

  for (unsigned int t = 0; t < num_tiles; ++t) {
    const unsigned int a_col = t * bd + tx; // column of A to load
    const unsigned int b_row = t * bd + ty; // row of B to load

    // Load one element of each tile; pad with 0 outside the matrix so the
    // inner product is unaffected.
    As[ty * bd + tx] =
        (row < n && a_col < n) ? A[(size_t)row * n + a_col] : T(0);
    Bs[ty * bd + tx] =
        (b_row < n && col < n) ? B[(size_t)b_row * n + col] : T(0);

    __syncthreads(); // both tiles fully loaded before anyone reads them

    for (unsigned int k = 0; k < bd; ++k)
      sum += As[ty * bd + k] * Bs[k * bd + tx];

    __syncthreads(); // everyone done reading before the next tile overwrites
  }

  if (row < n && col < n)
    C[(size_t)row * n + col] = sum;
}

// One host-side template that configures and launches the kernel exactly once.
template <typename T>
static void matmul_launch(const T *A, const T *B, T *C, unsigned int n,
                          unsigned int block_dim) {
  dim3 block(block_dim, block_dim);
  dim3 grid((n + block_dim - 1) / block_dim, (n + block_dim - 1) / block_dim);
  size_t shared_bytes = 2 * (size_t)block_dim * block_dim * sizeof(T);

  matmul_kernel<T><<<grid, block, shared_bytes>>>(A, B, C, n);
  cudaDeviceSynchronize();
}

__host__ void matmul_1(const int *A, const int *B, int *C, unsigned int n,
                       unsigned int block_dim) {
  matmul_launch<int>(A, B, C, n, block_dim);
}

__host__ void matmul_2(const float *A, const float *B, float *C, unsigned int n,
                       unsigned int block_dim) {
  matmul_launch<float>(A, B, C, n, block_dim);
}

__host__ void matmul_3(const double *A, const double *B, double *C,
                       unsigned int n, unsigned int block_dim) {
  matmul_launch<double>(A, B, C, n, block_dim);
}
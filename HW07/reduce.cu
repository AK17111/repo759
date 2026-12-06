// reduce.cu -- parallel sum reduction, Kernel 4 ("first add during global
// load") with sequential addressing in shared memory.

#include <cuda_runtime.h>

#include "reduce.cuh"

// Each block reduces 2 * blockDim.x input elements to one partial sum.
__global__ void reduce_kernel(float *g_idata, float *g_odata, unsigned int n) {
  extern __shared__ float sdata[]; // blockDim.x floats (dynamic)

  unsigned int tid = threadIdx.x;
  unsigned int i = blockIdx.x * (blockDim.x * 2) + tid;

  // First add during load: each thread adds two elements that are
  // blockDim.x apart while reading from global memory.
  float sum = 0.0f;
  if (i < n)
    sum = g_idata[i];
  if (i + blockDim.x < n)
    sum += g_idata[i + blockDim.x];
  sdata[tid] = sum;
  __syncthreads();

  // Tree reduction in shared memory with sequential addressing (active
  // threads are contiguous, so no divergence inside full warps and no bank
  // conflicts). Written so it also works if blockDim.x is not a power of 2.
  for (unsigned int s = blockDim.x; s > 1;) {
    unsigned int half = (s + 1) / 2;
    if (tid < s - half)
      sdata[tid] += sdata[tid + half];
    __syncthreads();
    s = half;
  }

  if (tid == 0)
    g_odata[blockIdx.x] = sdata[0];
}

// Calls reduce_kernel repeatedly, ping-ponging between the two device arrays,
// until one value remains. Then the pointers are swapped back to the caller
// so that (*input)[0] holds the final sum. Nothing is summed on the host.
__host__ void reduce(float **input, float **output, unsigned int N,
                     unsigned int threads_per_block) {
  float *in = *input;
  float *out = *output;
  unsigned int n = N;
  size_t shared_bytes = threads_per_block * sizeof(float);

  while (n > 1) {
    unsigned int blocks =
        (n + 2 * threads_per_block - 1) / (2 * threads_per_block);
    reduce_kernel<<<blocks, threads_per_block, shared_bytes>>>(in, out, n);

    // The partial sums become the input of the next pass.
    float *tmp = in;
    in = out;
    out = tmp;
    n = blocks;
  }

  // 'in' now points to the array whose element 0 is the total sum.
  *input = in;
  *output = out;

  cudaDeviceSynchronize();
}
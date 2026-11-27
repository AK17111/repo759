#include "stencil.cuh"

__global__ void stencil_kernel(const float* image, const float* mask, float* output,
                               unsigned int n, unsigned int R) {
    extern __shared__ float smem[];
    float* s_mask = smem;
    float* s_img = smem + (2 * R + 1);
    float* s_out = s_img + blockDim.x + 2 * R;

    unsigned int tid = threadIdx.x;
    unsigned int gid = blockIdx.x * blockDim.x + tid;
    unsigned int mask_len = 2 * R + 1;

    for (unsigned int j = tid; j < mask_len; j += blockDim.x) {
        s_mask[j] = mask[j];
    }

    unsigned int block_start = blockIdx.x * blockDim.x;
    for (unsigned int k = tid; k < blockDim.x + 2 * R; k += blockDim.x) {
        long long g = static_cast<long long>(block_start) + k - R;
        float v = (g < 0 || g >= static_cast<long long>(n)) ? 1.0f : image[g];
        s_img[k] = v;
    }
    __syncthreads();

    if (gid < n) {
        float sum = 0.0f;
        for (unsigned int j = 0; j < mask_len; ++j) {
            sum += s_img[tid + j] * s_mask[j];
        }
        s_out[tid] = sum;
    }
    __syncthreads();

    if (gid < n) {
        output[gid] = s_out[tid];
    }
}

__host__ void stencil(const float* image, const float* mask, float* output,
                      unsigned int n, unsigned int R, unsigned int threads_per_block) {
    unsigned int blocks = (n + threads_per_block - 1) / threads_per_block;
    size_t smem_bytes = (2 * R + 1 + threads_per_block + 2 * R + threads_per_block) * sizeof(float);
    stencil_kernel<<<blocks, threads_per_block, smem_bytes>>>(image, mask, output, n, R);
}
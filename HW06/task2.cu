#include <cstdio>
#include <cstdlib>
#include <random>
#include <vector>

#include <cuda_runtime.h>

#include "stencil.cuh"

int main(int argc, char** argv) {
    if (argc != 4) {
        fprintf(stderr, "Usage: %s n R threads_per_block\n", argv[0]);
        return 1;
    }
    unsigned int n = static_cast<unsigned int>(strtoul(argv[1], nullptr, 10));
    unsigned int R = static_cast<unsigned int>(strtoul(argv[2], nullptr, 10));
    unsigned int threads_per_block = static_cast<unsigned int>(strtoul(argv[3], nullptr, 10));

    unsigned int mask_len = 2 * R + 1;
    std::vector<float> hImage(n), hOutput(n), hMask(mask_len);

    std::mt19937 gen(12345);
    std::uniform_real_distribution<float> dist(-1.0f, 1.0f);
    for (auto& x : hImage) x = dist(gen);
    for (auto& x : hMask) x = dist(gen);

    float *dImage, *dMask, *dOutput;
    cudaMalloc(&dImage, n * sizeof(float));
    cudaMalloc(&dMask, mask_len * sizeof(float));
    cudaMalloc(&dOutput, n * sizeof(float));
    cudaMemcpy(dImage, hImage.data(), n * sizeof(float), cudaMemcpyHostToDevice);
    cudaMemcpy(dMask, hMask.data(), mask_len * sizeof(float), cudaMemcpyHostToDevice);

    cudaEvent_t start, stop;
    cudaEventCreate(&start);
    cudaEventCreate(&stop);

    cudaEventRecord(start);
    stencil(dImage, dMask, dOutput, n, R, threads_per_block);
    cudaEventRecord(stop);
    cudaEventSynchronize(stop);

    float ms = 0.0f;
    cudaEventElapsedTime(&ms, start, stop);

    cudaMemcpy(hOutput.data(), dOutput, n * sizeof(float), cudaMemcpyDeviceToHost);

    printf("%.2f\n", hOutput[n - 1]);
    printf("%.4f\n", ms);

    cudaEventDestroy(start);
    cudaEventDestroy(stop);
    cudaFree(dImage);
    cudaFree(dMask);
    cudaFree(dOutput);
    return 0;
}
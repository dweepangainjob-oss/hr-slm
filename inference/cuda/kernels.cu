#include <cuda_runtime.h>

__global__ void hrslm_scale_kernel(const float* input, float* output, int count, float scale) {
  const int index = blockIdx.x * blockDim.x + threadIdx.x;
  if (index < count) output[index] = input[index] * scale;
}

extern "C" cudaError_t hrslm_scale(const float* input, float* output, int count, float scale) {
  if (count < 0) return cudaErrorInvalidValue;
  const int threads = 256;
  hrslm_scale_kernel<<<(count + threads - 1) / threads, threads>>>(input, output, count, scale);
  return cudaGetLastError();
}

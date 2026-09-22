module {
  func.func @scale(%input: memref<4xf32>, %output: memref<4xf32>) {
    %c0 = arith.constant 0 : index
    %c4 = arith.constant 4 : index
    %c1 = arith.constant 1 : index
    scf.for %i = %c0 to %c4 step %c1 {
      %value = memref.load %input[%i] : memref<4xf32>
      %scale = arith.constant 2.0 : f32
      %result = arith.mulf %value, %scale : f32
      memref.store %result, %output[%i] : memref<4xf32>
    }
    return
  }
}

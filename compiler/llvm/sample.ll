; Minimal LLVM IR boundary for the HR-SLM compiler pipeline.
source_filename = "hrslm_sample"

define i32 @add_one(i32 %value) {
entry:
  %result = add i32 %value, 1
  ret i32 %result
}

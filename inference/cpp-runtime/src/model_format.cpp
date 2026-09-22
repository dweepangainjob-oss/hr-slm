#include "hrslm/model_format.hpp"
#include <cstring>

namespace hrslm {
bool validate_header(const ModelHeader& header, std::string& error) {
  if (std::strncmp(header.magic, "HRSLM\0\0", 8) != 0) { error = "invalid HR-SLM model magic"; return false; }
  if (header.version != 1) { error = "unsupported HR-SLM model version"; return false; }
  if (header.vocab_size == 0 || header.hidden_size == 0 || header.layers == 0) { error = "model dimensions must be non-zero"; return false; }
  return true;
}
}

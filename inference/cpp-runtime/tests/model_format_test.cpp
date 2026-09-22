#include "hrslm/model_format.hpp"
#include <cassert>
#include <cstring>

int main() {
  hrslm::ModelHeader valid{};
  std::memcpy(valid.magic, "HRSLM\0\0", 8);
  valid.version = 1;
  valid.vocab_size = 512;
  valid.hidden_size = 128;
  valid.layers = 2;
  std::string error;
  assert(hrslm::validate_header(valid, error));

  valid.magic[0] = 'X';
  assert(!hrslm::validate_header(valid, error));
  return 0;
}
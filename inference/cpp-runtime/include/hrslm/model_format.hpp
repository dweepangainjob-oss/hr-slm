#pragma once

#include <cstdint>
#include <string>

namespace hrslm {
struct ModelHeader {
  char magic[8];
  std::uint32_t version;
  std::uint32_t vocab_size;
  std::uint32_t hidden_size;
  std::uint32_t layers;
};

bool validate_header(const ModelHeader& header, std::string& error);
}

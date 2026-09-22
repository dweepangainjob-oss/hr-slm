#include "hrslm/model_format.hpp"
#include <iostream>
#include <string>

int main(int argc, char** argv) {
  if (argc > 1 && std::string(argv[1]) == "--help") {
    std::cout << "hrslm-runtime --help\n";
    std::cout << "Model execution requires a versioned HRSLM model artifact and a selected backend.\n";
    return 0;
  }
  std::cerr << "No model supplied. Runtime execution is intentionally fail-closed.\n";
  return 2;
}

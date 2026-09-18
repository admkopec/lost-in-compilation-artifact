#include "poison.h"
#include "randomshake/randomshake.hpp"
#include "toolchain_randombytes.h"

#if defined(ML_DSA_44)
#include "ml_dsa/ml_dsa_44.hpp"
namespace md = ml_dsa_44;
#elif defined(ML_DSA_65)
#include "ml_dsa/ml_dsa_65.hpp"
namespace md = ml_dsa_65;
#elif defined(ML_DSA_87)
#include "ml_dsa/ml_dsa_87.hpp"
namespace md = ml_dsa_87;
#else
#error "ML-DSA security level not defined"
#endif

#include <array>

int
main(void)
{
  // Generate a keypair
  std::array<uint8_t, md::KeygenSeedByteLen> seed{};
  std::array<uint8_t, md::PubKeyByteLen> pubkey{};
  std::array<uint8_t, md::SecKeyByteLen> seckey{};
  randomshake::randomshake_t csprng;
  csprng.generate(seed);
  poison(seed.data(), md::KeygenSeedByteLen);

  int result = 0;
  md::keygen(seed, pubkey, seckey);
  return result;
}

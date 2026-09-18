#include "poison.h"
#include "toolchain_randombytes.h"
#include "randomshake/randomshake.hpp"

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

#include <vector>
#include <array>

#define TIMECOP_NUMBER_OF_EXECUTION 1
#define max_message_length 3300

int main(void) {
  // Generate a keypair
  std::array<uint8_t, md::KeygenSeedByteLen> seed{};
  std::array<uint8_t, md::PubKeyByteLen> pubkey{};
  std::array<uint8_t, md::SecKeyByteLen> seckey{};
  randomshake::randomshake_t csprng;

  unsigned long long mlen = 0;
  int result = 2 ;
  for (int i = 0; i < TIMECOP_NUMBER_OF_EXECUTION; i++) {
    mlen = 33*(static_cast<unsigned long long>(i)+1);
    std::vector<uint8_t> msg(mlen);
    // Sign a message (hedged mode)
    std::array<uint8_t, md::SigningSeedByteLen> rnd{};
    std::array<uint8_t, md::SigByteLen> sig{};
    csprng.generate(rnd);
    poison(rnd.data(), md::SigningSeedByteLen);
    ct_randombytes(msg.data(), mlen);

    csprng.generate(seed);
    md::keygen(seed, pubkey, seckey);

    poison(seckey.data(), md::SecKeyByteLen);
    const bool ok = md::sign(rnd, seckey, msg, {}, sig);
    unpoison(seckey.data(), md::SecKeyByteLen);

    result = ok ? 0 : 1;
  }
  return result;
}

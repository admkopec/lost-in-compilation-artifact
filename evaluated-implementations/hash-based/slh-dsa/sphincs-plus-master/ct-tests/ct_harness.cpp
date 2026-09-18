#include <array>
#include <cstddef>
#include <cstdint>

#include "ct_annotations.h"
#include "ct_random.hpp"

#ifndef SLH_CT_PARAM_HEADER
#define SLH_CT_PARAM_HEADER "sphincs+_128f_simple.hpp"
#endif
#ifndef SLH_CT_NAMESPACE
#define SLH_CT_NAMESPACE sphincs_plus_128f_simple
#endif

#include SLH_CT_PARAM_HEADER

namespace ct_param = SLH_CT_NAMESPACE;

#if defined(SLH_CT_SIGN)
static void fixture_bytes(std::uint8_t *out, std::size_t out_len,
                          std::uint8_t domain) {
  for (std::size_t i = 0; i < out_len; i++) {
    out[i] = static_cast<std::uint8_t>(0xa5u ^ domain ^ i);
  }
}
#endif

int main() {
  std::array<std::uint8_t, ct_param::n> sk_seed{};
  std::array<std::uint8_t, ct_param::n> sk_prf{};
  std::array<std::uint8_t, ct_param::n> pk_seed{};
  std::array<std::uint8_t, ct_param::SecKeyLen> skey{};
  std::array<std::uint8_t, ct_param::PubKeyLen> pkey{};

#if defined(SLH_CT_KEYGEN)
  slh_ct_randombytes(sk_seed.data(), sk_seed.size());
  slh_ct_randombytes(sk_prf.data(), sk_prf.size());
  slh_ct_randombytes(pk_seed.data(), pk_seed.size());
  ct_param::keygen(sk_seed, sk_prf, pk_seed, skey, pkey);
  SLH_CT_PUBLIC(pkey.data(), pkey.size());
  return 0;
#elif defined(SLH_CT_SIGN)
  static constexpr std::array<std::uint8_t, 27> message{
    'c', 't', 'g', 'r', 'i', 'n', 'd', ' ', 'S', 'P', 'H', 'I', 'N', 'C',
    'S', '+', ' ', 'f', 'i', 'x', 't', 'u', 'r', 'e', ' ', 'v', '1'
  };
  std::array<std::uint8_t, ct_param::n> addrnd{};
  std::array<std::uint8_t, ct_param::SigLen> sig{};

  fixture_bytes(sk_seed.data(), sk_seed.size(), 0u);
  fixture_bytes(sk_prf.data(), sk_prf.size(), 1u);
  fixture_bytes(pk_seed.data(), pk_seed.size(), 2u);
  ct_param::keygen(sk_seed, sk_prf, pk_seed, skey, pkey);

  slh_ct_randombytes(addrnd.data(), addrnd.size());
  SLH_CT_SECRET(skey.data(), skey.size());
  ct_param::sign<true>(message, skey, addrnd, sig);
  SLH_CT_PUBLIC(sig.data(), sig.size());
  return 0;
#else
#error "define SLH_CT_KEYGEN or SLH_CT_SIGN"
#endif
}

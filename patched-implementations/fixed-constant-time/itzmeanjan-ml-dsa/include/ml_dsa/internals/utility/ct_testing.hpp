#pragma once
#include "ml_dsa/internals/utility/force_inline.hpp"
#include <array>
#include <cstddef>
#include <span>
#include <type_traits>

#if defined(ML_DSA_CTGRIND_DECLASSIFY)
#include "poison.h"
#endif

namespace ml_dsa_ct {

template<typename T, size_t Extent>
forceinline constexpr void
mark_public(std::span<T, Extent> data)
{
#if defined(ML_DSA_CTGRIND_DECLASSIFY)
  if (!std::is_constant_evaluated() && !data.empty()) {
    unpoison(const_cast<std::remove_const_t<T>*>(data.data()), data.size_bytes());
  }
#else
  (void)data;
#endif
}

template<typename T, size_t N>
forceinline constexpr void
mark_public(std::array<T, N>& data)
{
  mark_public(std::span<T, N>(data));
}

template<typename T, size_t N>
forceinline constexpr void
mark_public(const std::array<T, N>& data)
{
  mark_public(std::span<const T, N>(data));
}

template<typename T>
[[nodiscard]] forceinline constexpr T
mark_public_value(T value)
{
#if defined(ML_DSA_CTGRIND_DECLASSIFY)
  if (!std::is_constant_evaluated()) {
    unpoison(&value, sizeof(T));
  }
#endif
  return value;
}

template<typename T, size_t Extent>
forceinline constexpr void
mark_secret(std::span<T, Extent> data)
{
#if defined(ML_DSA_CTGRIND_DECLASSIFY)
  if (!std::is_constant_evaluated() && !data.empty()) {
    poison(const_cast<std::remove_const_t<T>*>(data.data()), data.size_bytes());
  }
#else
  (void)data;
#endif
}

template<typename T, size_t N>
forceinline constexpr void
mark_secret(std::array<T, N>& data)
{
  mark_secret(std::span<T, N>(data));
}

}

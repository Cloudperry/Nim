#ifndef TRESETLOC_IMPORTCPP_H
#define TRESETLOC_IMPORTCPP_H

#include <cstddef>

struct CppHandle {
  void* ptr = nullptr;
};

struct CppNonZero {
  int val = 123;
};

struct CppNonAssignable {
  int tag = 99;
  CppNonAssignable() = default;
  CppNonAssignable(const CppNonAssignable&) = delete;
  CppNonAssignable& operator=(const CppNonAssignable&) = delete;
  CppNonAssignable(CppNonAssignable&&) = delete;
  CppNonAssignable& operator=(CppNonAssignable&&) = delete;
};

struct CppCustomNew {
  int v = 77;
  static void* operator new(std::size_t) = delete;
};

#endif

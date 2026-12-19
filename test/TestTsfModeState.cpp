// Standalone regression test for the TSF conversion-mode guards.
// Build (from this directory, MinGW or MSVC):
//   g++ -std=c++17 -I../WeaselTSF TestTsfModeState.cpp -o TestTsfModeState.exe

#include <windows.h>
#include <msctf.h>

// MinGW's msctf.h omits these SDK enum constants.
#ifndef TF_CONVERSIONMODE_NATIVE
#define TF_CONVERSIONMODE_NATIVE 0x0001
#endif
#ifndef TF_CONVERSIONMODE_FULLSHAPE
#define TF_CONVERSIONMODE_FULLSHAPE 0x0008
#endif
#ifndef TF_CONVERSIONMODE_KATAKANA
#define TF_CONVERSIONMODE_KATAKANA 0x0002
#endif

#define WEASEL_TSF_MODE_STATE_ONLY
#include "WeaselTSF.h"

#include <cassert>
#include <iostream>

int main() {
  using namespace weasel::tsf_mode;

  // An already-open compartment is the reopen echo, never a toggle.
  assert(!ShouldToggleOnOpenClose(TRUE));
  assert(ShouldToggleOnOpenClose(FALSE));

  // A conversion notification is ignored while our own write is in flight.
  assert(!ShouldHandleConversionChange(TRUE, TRUE));
  assert(ShouldHandleConversionChange(TRUE, FALSE));
  assert(!ShouldHandleConversionChange(FALSE, FALSE));

  // Only the two managed bits change; unrelated conversion flags survive.
  const DWORD base = TF_CONVERSIONMODE_NATIVE | TF_CONVERSIONMODE_FULLSHAPE |
                     TF_CONVERSIONMODE_KATAKANA;
  DWORD flags = MergeConversionFlags(base, true, false);
  assert((flags & TF_CONVERSIONMODE_NATIVE) == 0);
  assert((flags & TF_CONVERSIONMODE_FULLSHAPE) == 0);
  assert((flags & TF_CONVERSIONMODE_KATAKANA) != 0);

  const DWORD unchanged = MergeConversionFlags(flags, true, false);
  assert(!ConversionFlagsChanged(flags, unchanged));
  assert(ConversionFlagsChanged(
      flags, MergeConversionFlags(flags, false, false)));
  assert(ConversionFlagsChanged(flags, MergeConversionFlags(flags, true, true)));

  // A failed/empty read starts from zero without leaving flags uninitialized.
  assert(MergeConversionFlags(0, false, false) == TF_CONVERSIONMODE_NATIVE);

  std::cout << "TestTsfModeState: PASS\n";
  return 0;
}

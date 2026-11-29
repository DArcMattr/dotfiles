#!/usr/bin/env sh
# Register the LLVM/clang version in $LLVM with update-alternatives.
#
# Usage: LLVM=22 sh debianish-update-alternatives.sh
#
# LLVM is the major version number and must match the installed -${LLVM}
# packages (see the apt install in the README).  To upgrade later: set the new
# number, install the new packages, and rerun this script.
#
# Each priority is a base number plus the version, so a newer version always
# wins automatically.  Older versions stay registered; switch back with
# `sudo update-alternatives --config clang`.
set -eu

# Fail loudly on a missing or non-numeric version instead of linking nothing.
case "${LLVM:-}" in
  '' | *[!0-9]*)
    echo "LLVM must be a version number, for example: LLVM=22 sh $0" >&2
    exit 1
    ;;
esac

sudo update-alternatives \
  --install /usr/bin/llvm-config       llvm-config      /usr/bin/llvm-config-${LLVM} $((200 + LLVM)) \
  --slave   /usr/bin/llvm-ar           llvm-ar          /usr/bin/llvm-ar-${LLVM} \
  --slave   /usr/bin/llvm-as           llvm-as          /usr/bin/llvm-as-${LLVM} \
  --slave   /usr/bin/llvm-bcanalyzer   llvm-bcanalyzer  /usr/bin/llvm-bcanalyzer-${LLVM} \
  --slave   /usr/bin/llvm-cov          llvm-cov         /usr/bin/llvm-cov-${LLVM} \
  --slave   /usr/bin/llvm-diff         llvm-diff        /usr/bin/llvm-diff-${LLVM} \
  --slave   /usr/bin/llvm-dis          llvm-dis         /usr/bin/llvm-dis-${LLVM} \
  --slave   /usr/bin/llvm-dwarfdump    llvm-dwarfdump   /usr/bin/llvm-dwarfdump-${LLVM} \
  --slave   /usr/bin/llvm-extract      llvm-extract     /usr/bin/llvm-extract-${LLVM} \
  --slave   /usr/bin/llvm-link         llvm-link        /usr/bin/llvm-link-${LLVM} \
  --slave   /usr/bin/llvm-mc           llvm-mc          /usr/bin/llvm-mc-${LLVM} \
  --slave   /usr/bin/llvm-nm           llvm-nm          /usr/bin/llvm-nm-${LLVM} \
  --slave   /usr/bin/llvm-objdump      llvm-objdump     /usr/bin/llvm-objdump-${LLVM} \
  --slave   /usr/bin/llvm-ranlib       llvm-ranlib      /usr/bin/llvm-ranlib-${LLVM} \
  --slave   /usr/bin/llvm-readobj      llvm-readobj     /usr/bin/llvm-readobj-${LLVM} \
  --slave   /usr/bin/llvm-rtdyld       llvm-rtdyld      /usr/bin/llvm-rtdyld-${LLVM} \
  --slave   /usr/bin/llvm-size         llvm-size        /usr/bin/llvm-size-${LLVM} \
  --slave   /usr/bin/llvm-stress       llvm-stress      /usr/bin/llvm-stress-${LLVM} \
  --slave   /usr/bin/llvm-symbolizer   llvm-symbolizer  /usr/bin/llvm-symbolizer-${LLVM} \
  --slave   /usr/bin/llvm-tblgen       llvm-tblgen      /usr/bin/llvm-tblgen-${LLVM}

sudo update-alternatives \
  --install /usr/bin/clang                    clang                    /usr/bin/clang-${LLVM} $((50 + LLVM)) \
  --slave   /usr/bin/clang++                  clang++                  /usr/bin/clang++-${LLVM} \
  --slave   /usr/bin/clangd                   clangd                   /usr/bin/clangd-${LLVM} \
  --slave   /usr/bin/clang-cl                 clang-cl                 /usr/bin/clang-cl-${LLVM} \
  --slave   /usr/bin/clang-query              clang-query              /usr/bin/clang-query-${LLVM} \
  --slave   /usr/bin/clang-check              clang-check              /usr/bin/clang-check-${LLVM} \
  --slave   /usr/bin/clang-include-fixer      clang-include-fixer      /usr/bin/clang-include-fixer-${LLVM} \
  --slave   /usr/bin/clang-offload-bundler    clang-offload-bundler    /usr/bin/clang-offload-bundler-${LLVM} \
  --slave   /usr/bin/clang-refactor           clang-refactor           /usr/bin/clang-refactor-${LLVM} \
  --slave   /usr/bin/clang-apply-replacements clang-apply-replacements /usr/bin/clang-apply-replacements-${LLVM} \
  --slave   /usr/bin/clang-change-namespace   clang-change-namespace   /usr/bin/clang-change-namespace-${LLVM} \
  --slave   /usr/bin/clang-format             clang-format             /usr/bin/clang-format-${LLVM} \
  --slave   /usr/bin/clang-format-diff        clang-format-diff        /usr/bin/clang-format-diff-${LLVM} \
  --slave   /usr/bin/lldb                     lldb                     /usr/bin/lldb-${LLVM} \
  --slave   /usr/bin/lldb-server              lldb-server              /usr/bin/lldb-server-${LLVM}

sudo update-alternatives \
  --install  /usr/bin/cc                      cc                       /usr/bin/clang-${LLVM} $((50 + LLVM))

# cpp is the C preprocessor, so it maps to clang-cpp, not to the C++ compiler.
sudo update-alternatives \
  --install  /usr/bin/cpp                     cpp                      /usr/bin/clang-cpp-${LLVM} $((50 + LLVM))

# c++ is the C++ compiler link; clang's priority beats g++, so clang++ wins.
sudo update-alternatives \
  --install  /usr/bin/c++                     c++                      /usr/bin/clang++-${LLVM} $((50 + LLVM))

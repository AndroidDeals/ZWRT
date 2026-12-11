# SPDX-License-Identifier: GPL-2.0-only
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR aarch64)
set(CMAKE_C_COMPILER "$ENV{CC_aarch64_unknown_linux_musl}")
set(CMAKE_CXX_COMPILER "$ENV{CXX_aarch64_unknown_linux_musl}")
set(CMAKE_ASM_COMPILER "$ENV{CC_aarch64_unknown_linux_musl}")
set(BUILD_TESTING OFF CACHE BOOL "Build BoringSSL libraries only" FORCE)

# SPDX-License-Identifier: MIT
set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR riscv32)
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
list(APPEND CMAKE_TRY_COMPILE_PLATFORM_VARIABLES RISCV_TOOLCHAIN_DIR)

set(_wch_hints)
foreach(_root IN ITEMS "${RISCV_TOOLCHAIN_DIR}" "$ENV{RISCV_TOOLCHAIN_DIR}")
    if(_root)
        file(TO_CMAKE_PATH "${_root}" _root)
        list(APPEND _wch_hints "${_root}/bin" "${_root}")
    endif()
endforeach()

find_program(CMAKE_C_COMPILER NAMES riscv-none-embed-gcc riscv-wch-elf-gcc
    NAMES_PER_DIR HINTS ${_wch_hints} NO_CMAKE_FIND_ROOT_PATH)
if(NOT CMAKE_C_COMPILER)
    message(FATAL_ERROR "Set RISCV_TOOLCHAIN_DIR or add riscv-none-embed-gcc / riscv-wch-elf-gcc to PATH")
endif()
set(CMAKE_ASM_COMPILER "${CMAKE_C_COMPILER}")
get_filename_component(_wch_bin "${CMAKE_C_COMPILER}" DIRECTORY)
get_filename_component(_wch_cc "${CMAKE_C_COMPILER}" NAME_WE)
string(REGEX REPLACE "gcc$" "" _wch_prefix "${_wch_cc}")
foreach(_tool IN ITEMS objcopy objdump size)
    string(TOUPPER "${_tool}" _upper)
    find_program(CMAKE_${_upper} NAMES "${_wch_prefix}${_tool}"
        PATHS "${_wch_bin}" NO_DEFAULT_PATH REQUIRED)
endforeach()

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

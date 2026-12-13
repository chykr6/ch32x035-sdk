# SPDX-License-Identifier: MIT
cmake_minimum_required(VERSION 3.21)
project(ch32x035_sdk LANGUAGES C ASM)

option(CH32X035_KEEP_MACHINE_MODE "Keep Machine Mode (mstatus=0x1888) for IAP/CSR access" OFF)

add_library(ch32x035_sdk STATIC EXCLUDE_FROM_ALL
    src/Core/core_riscv.c
    src/Platform/system_ch32x035.c
    src/Peripheral/src/ch32x035_adc.c
    src/Peripheral/src/ch32x035_awu.c
    src/Peripheral/src/ch32x035_dbgmcu.c
    src/Peripheral/src/ch32x035_dma.c
    src/Peripheral/src/ch32x035_exti.c
    src/Peripheral/src/ch32x035_flash.c
    src/Peripheral/src/ch32x035_gpio.c
    src/Peripheral/src/ch32x035_i2c.c
    src/Peripheral/src/ch32x035_iwdg.c
    src/Peripheral/src/ch32x035_misc.c
    src/Peripheral/src/ch32x035_opa.c
    src/Peripheral/src/ch32x035_pwr.c
    src/Peripheral/src/ch32x035_rcc.c
    src/Peripheral/src/ch32x035_spi.c
    src/Peripheral/src/ch32x035_tim.c
    src/Peripheral/src/ch32x035_usart.c
    src/Peripheral/src/ch32x035_wwdg.c
)
add_library(ch32x035::sdk ALIAS ch32x035_sdk)
target_include_directories(ch32x035_sdk PUBLIC src/Core src/Peripheral/inc src/Platform)
target_compile_features(ch32x035_sdk PUBLIC c_std_99)
target_compile_definitions(ch32x035_sdk INTERFACE
    $<$<BOOL:${CH32X035_KEEP_MACHINE_MODE}>:CH32X035_KEEP_MACHINE_MODE=1>)
set(cpu_flags -march=rv32imacxw -mabi=ilp32 -msmall-data-limit=8 -msave-restore)
target_compile_options(ch32x035_sdk PUBLIC ${cpu_flags}
    -ffunction-sections -fdata-sections -fsigned-char)
target_compile_options(ch32x035_sdk PRIVATE -Wall -Wextra -fstack-usage)
target_link_options(ch32x035_sdk INTERFACE ${cpu_flags}
    -nostartfiles --specs=nano.specs --specs=nosys.specs -Wl,--gc-sections)

# Link startup directly so archive extraction cannot discard the entry point.
target_sources(ch32x035_sdk INTERFACE "${CMAKE_CURRENT_SOURCE_DIR}/src/Startup/startup_ch32x035.S")
add_library(ch32x035_handlers INTERFACE)
add_library(ch32x035::handlers ALIAS ch32x035_handlers)
target_sources(ch32x035_handlers INTERFACE "${CMAKE_CURRENT_SOURCE_DIR}/src/Platform/ch32x035_it.c")

add_library(ch32x035_syscalls INTERFACE)
add_library(ch32x035::syscalls ALIAS ch32x035_syscalls)
target_sources(ch32x035_syscalls INTERFACE "${CMAKE_CURRENT_SOURCE_DIR}/runtime/syscalls.c")

foreach(layout IN ITEMS 20k 16k_pioc)
    set(script "${CMAKE_CURRENT_SOURCE_DIR}/ld/ch32x035_${layout}.ld")
    add_library(ch32x035_${layout} INTERFACE)
    add_library(ch32x035::${layout} ALIAS ch32x035_${layout})
    target_link_libraries(ch32x035_${layout} INTERFACE ch32x035::sdk ch32x035::syscalls)
    target_link_options(ch32x035_${layout} INTERFACE "-T${script}")
    set_property(TARGET ch32x035_${layout} PROPERTY INTERFACE_LINK_DEPENDS "${script}")
endforeach()

if(PROJECT_IS_TOP_LEVEL)
    foreach(layout IN ITEMS 20k 16k_pioc)
        set(app minimal_${layout})
        add_executable(${app} examples/minimal/main.c)
        set_target_properties(${app} PROPERTIES SUFFIX ".elf")
        target_link_libraries(${app} PRIVATE ch32x035::${layout} ch32x035::handlers)
        target_compile_options(${app} PRIVATE -Wall -Wextra -fstack-usage)
        target_link_options(${app} PRIVATE "-Wl,-Map,${app}.map" -Wl,--print-memory-usage)
        add_custom_command(TARGET ${app} POST_BUILD
            BYPRODUCTS "${app}.bin" "${app}.hex" "${app}.map"
            COMMAND "${CMAKE_OBJCOPY}" -O binary "$<TARGET_FILE:${app}>" "${app}.bin"
            COMMAND "${CMAKE_OBJCOPY}" -O ihex "$<TARGET_FILE:${app}>" "${app}.hex"
            VERBATIM)
    endforeach()
    target_compile_definitions(minimal_16k_pioc PRIVATE EXAMPLE_PIOC)
endif()

# CH32X035 SDK

给 WCH CH32X035 系列 C 固件用的启动代码、系统时钟、标准外设库和 CMake 目标。基线取自 WCH `CH32X035EVT.ZIP`，`ch32x035.h` 文件头为 **V1.0.5，2026/11/05**。不包含板级驱动、串口打印或 USB 协议栈。

## 编译冒烟例程

需要 CMake 3.21+、Ninja 和 WCH RISC-V GCC。若 `riscv-none-embed-gcc` 或 `riscv-wch-elf-gcc` 已在 PATH 上，直接在仓库根目录运行。

```powershell
cmake --preset smoke
cmake --build --preset smoke
```

也可以在配置前把 `$env:RISCV_TOOLCHAIN_DIR` 指向工具链根目录或其 `bin`。切换编译器时使用新构建目录，例如 `cmake --preset smoke -B build/other`，再运行 `cmake --build build/other`。

`build/smoke/` 下生成 `minimal_20k` 和 `minimal_16k_pioc` 两套 ELF、BIN、HEX、MAP。[例程](examples/minimal/main.c)由启动代码调用一次 `SystemInit()`，进入 `main()` 后更新时钟变量、读取 VDD、在 RAM 函数里保存结果，再把 PA0 配成浮空输入。分区版先开启 IO2W 时钟，再把结果写入 PIOC SRAM 首字。只验证编译和链接，烧写前需核对板卡用途。

## 接入外部工程

假设 SDK 在应用的 `third_party/ch32x035-sdk/` 下。父工程使用以下配置。

```cmake
cmake_minimum_required(VERSION 3.21)
project(my_app LANGUAGES C ASM)
add_subdirectory(third_party/ch32x035-sdk)
add_executable(my_app main.c)
target_link_libraries(my_app PRIVATE ch32x035::16k_pioc)
```

在应用根目录指定交叉工具链。子目录不会创建冒烟目标。

```powershell
cmake -S . -B build -G Ninja --toolchain third_party/ch32x035-sdk/cmake/ch32x035-toolchain.cmake -DCMAKE_BUILD_TYPE=MinSizeRel
cmake --build build
```

| 每个固件选一个目标 | 内存布局 |
| --- | --- |
| `ch32x035::20k` | 62 KiB Flash，20 KiB 主 RAM。链接时拒绝 PIOC 段。 |
| `ch32x035::16k_pioc` | 62 KiB Flash，16 KiB 主 RAM，4 KiB PIOC SRAM 从 `0x20004000` 开始。 |
| `ch32x035::sdk` | 含启动文件和外设库。应用自行提供链接脚本。 |

两个内置布局都预留 2 KiB 栈，启动时随 `.data` 复制 `.ramfunc`。分区版用 `__attribute__((section(".pixel_pioc")))` 放置 PIOC 缓冲区，启动时不复制、不清零。构建使用 [ld/](ld/) 下的脚本。查看原厂脚本可运行 `git show upstream/evt-20261105:src/Ld/Link.ld`。

默认使用启动汇编中的弱中断入口。可额外链接 `ch32x035::handlers` 启用原厂 NMI 死循环和 HardFault 复位处理。应用已有这两个处理函数时省略该目标。

## 堆边界

两个内置布局都自动链接 `ch32x035::syscalls`。当 newlib-nano 间接调用 `_sbrk` 时，[runtime/syscalls.c](runtime/syscalls.c) 将堆顶限制在 `_end`（BSS 末尾）与 `_heap_end`（预留栈起点）之间，允许恰好到达两端。越界时返回 `(void *)-1`，设置 `errno = ENOMEM`，堆顶保持不变。未使用的 `_sbrk` 会被 `--gc-sections` 裁剪。

单独链接 `ch32x035::sdk` 不会启用本仓的堆边界检查。使用自定义链接脚本时，可单独链接 `ch32x035::syscalls` 或直接编译 `runtime/syscalls.c`，并在脚本中定义上述两个符号。每个固件只保留一份 `_sbrk` 实现。

## 启动模式和时钟

`CH32X035_KEEP_MACHINE_MODE` 默认关闭，沿用原厂 `mstatus=0x88`。需要在进入应用后保留机器模式以进行 IAP 或 CSR 访问时，启用该选项。启动代码会写入 `0x1888`。可在独立构建目录验证。

```powershell
cmake --preset smoke -B build/smoke-machine -DCH32X035_KEEP_MACHINE_MODE=ON
cmake --build build/smoke-machine
```

HSI 默认 48 MHz。可在父工程的 `add_subdirectory` 之后给 SDK 指定一个频率宏，支持 8、12、16、24、48 MHz。宏值用 Hz 表示。

```cmake
target_compile_definitions(ch32x035_sdk PRIVATE SYSCLK_FREQ_24MHz_HSI=24000000)
```

`PWR_VDD_SupplyVoltage()` 使用私有函数按 `SystemCoreClock` 忙等至少 10 µs，不依赖 Debug 模块或 SysTick。切换时钟后先调用 `SystemCoreClockUpdate()`。循环开销和中断会延长等待时间。

## 来源和许可

[PATCHES.md](PATCHES.md) 列出 `upstream/evt-20261105` 基线、压缩包校验值和五处补丁。`src/` 中的 WCH 原厂代码、修改版及其二进制仅限用于 WCH 制造的 MCU。`runtime/syscalls.c` 及本仓配置、脚本、示例和文档采用 [MIT](LICENSE) 许可，详见 [NOTICE](NOTICE)。

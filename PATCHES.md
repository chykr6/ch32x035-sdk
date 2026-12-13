# 相对 upstream/evt-20261105 的改动

## 基线复现

标签 `upstream/evt-20261105` 仅包含下表 47 个原厂文件和 `.gitattributes`。在仓库根目录查看补丁和旧链接脚本。

```powershell
git diff upstream/evt-20261105..HEAD -- src/
git show upstream/evt-20261105:src/Ld/Link.ld
```

- 文件名为 `CH32X035EVT.ZIP`，SHA-256 为 `1f784866ddda0e36625d9a2755bb6e05aa6f8ca25a42e5eebcff5ec055cdad03`。
- 日期和 V1.0.5 取自 `EVT/EXAM/SRC/Peripheral/inc/ch32x035.h` 文件头。该文件另定义标准外设库宏 `__STDPERIPH_VERSION` 为 `0x0203`，保留原值。
- 从压缩包的 `EVT/EXAM/` 取下表 47 个文件，统一为 UTF-8 和 LF，保留原厂声明。

| 原包相对路径 | 基线路径 | 数量 |
| --- | --- | ---: |
| `SRC/Core/` | `src/Core/` | 2 |
| `SRC/Peripheral/` | `src/Peripheral/` | 38 |
| `SRC/Startup/startup_ch32x035.S` | `src/Startup/startup_ch32x035.S` | 1 |
| `SRC/Ld/Link.ld` | `src/Ld/Link.ld`，仅保留在基线标签中 | 1 |
| `GPIO/GPIO_Toggle/User/` 下的 `ch32x035_conf.h`、`ch32x035_it.c`、`ch32x035_it.h`、`system_ch32x035.c`、`system_ch32x035.h` | `src/Platform/` 下同名文件 | 5 |

原包的 `SRC/Debug/` 和例程 `main.c` 未纳入基线，以免引入串口、打印重定向、SysTick 初始化及板级行为。

## 原厂文件补丁

五个修改过的原厂文件都在版权头后用 `Modified by ch32x035-sdk` 标明改动。另从当前版本删除 `src/Ld/Link.ld`，避免与 `ld/` 下的两种布局混用。

| 文件 | 改动和原因 |
| --- | --- |
| `src/Platform/ch32x035_it.h` | 把 `debug.h` 换成 `ch32x035.h`，为异常处理提供芯片声明，解除对 Debug 模块的依赖。 |
| `src/Peripheral/src/ch32x035_pwr.c` | 去掉 `Delay_Init()` 和 `Delay_Us(10)`，改用文件内的 `pwr_pvd_settle_delay()`。按 `SystemCoreClock` 向上取整计算 10 µs 的周期数，执行 NOP 忙等，避免改写 SysTick 或依赖外部延时符号。 |
| `src/Peripheral/inc/ch32x035_rcc.h` | 补上 IO2W 的 AHB 时钟掩码 `RCC_AHBPeriph_IO2W`（`0x00002000`），供 PIOC 例程使用。 |
| `src/Startup/startup_ch32x035.S` | 默认保留 `mstatus=0x88`。启用 `CH32X035_KEEP_MACHINE_MODE` 后写入 `0x1888`，让应用在 `mret` 后保留机器模式。 |
| `src/Platform/system_ch32x035.c` | 仅在未指定任一 HSI 频率宏时默认选用 48 MHz，允许通过编译定义选择时钟。 |

## 新增文件

| 文件 | 用途 |
| --- | --- |
| `ld/ch32x035_20k.ld` | 20 KiB 主 RAM，拒绝 PIOC 输入段。支持 RAM 函数、NOLOAD 栈及 Flash 和栈边界检查。 |
| `ld/ch32x035_16k_pioc.ld` | 16 KiB 主 RAM，另保留 4 KiB NOLOAD PIOC 区。检查地址、容量、栈和 Flash 边界，支持 RAM 函数。 |
| `runtime/syscalls.c` | 本仓新增的 [MIT](LICENSE) 许可代码。为 newlib-nano 实现 `_sbrk`，按链接脚本的 `_end` 和 `_heap_end` 检查堆顶上下界。 |
| `cmake/ch32x035-toolchain.cmake` | 从配置变量、环境变量或 PATH 发现两种前缀的 WCH GCC 及配套工具。 |
| `CMakeLists.txt` | 暴露 SDK、异常处理、系统调用和布局目标，两个内置布局自动链接 `ch32x035::syscalls`。传递机器模式开关，仅在顶层构建时编译例程。 |
| `CMakePresets.json` | 提供 Ninja 交叉编译预设 `smoke`。 |
| `examples/minimal/main.c` | 验证启动、VDD 检测、GPIO 和 RAM 段链接。分区版额外开启 IO2W 时钟。 |
| `.gitignore` | 排除本机配置和构建产物。 |
| `LICENSE` | 本仓新增内容的 MIT 许可。 |
| `NOTICE` | 说明 WCH 原厂声明和硬件使用限制。 |
| `README.md` | 记录构建、接入方式和许可范围。 |
| `PATCHES.md` | 记录基线和差异，供更新 EVT 时核对。 |

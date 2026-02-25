# AGENTS.md

## Project Overview

DJYOS (都江堰操作系统) SDK V1.2.0 — an embedded real-time operating system (RTOS) for ARM Cortex-M/A, PowerPC, and DSP microcontrollers. Pure C codebase with vendored dependencies; no package managers.

## Cursor Cloud specific instructions

### Toolchain

- **Required**: `arm-none-eabi-gcc` (install via `sudo apt-get install -y gcc-arm-none-eabi libnewlib-arm-none-eabi make`)
- Toolchain prefix: `arm-none-eabi-`
- All example projects target ARM Cortex-M4 (STM32F407) or similar; see `djysdk/examples/arm/` for board-specific projects

### Windows-to-Linux compatibility

This project was developed on Windows with Eclipse CDT. Building on Linux requires:

1. **Backslash includes**: Source files use `#include "..\..\file.h"` (Windows path separators). Fix with:
   ```
   find djysdk -name "*.c" -o -name "*.h" | xargs perl -pi -e 's{(#include\s+"[^"]*?)\\([^"]*")}{$1/$2}g while /#include\s+"[^"]*\\/'
   ```
2. **Case sensitivity**: Some `#include` directives reference headers with different case than the actual file on disk (e.g., `io_config.h` vs `IO_config.h`, `Exp_Record.h` vs `exp_record.h`). Create symlinks as needed.
3. **CMSIS include path**: The CMSIS headers directory is `third/firmware/CMSIS/Include` (capital I), but project files may reference `include` (lowercase).

### Build system

There is no standard Makefile. The project uses Eclipse CDT managed builds (`.cproject`/`.project` files). For headless building on Linux, use the build script at `/workspace/build-explorer-stm32f4.sh` which compiles the Explorer-STM32F4 example.

Key compiler flags for STM32F407 (Cortex-M4):
```
-mcpu=cortex-m4 -mthumb -mfloat-abi=hard -mfpu=fpv4-sp-d16
-std=gnu99 -fsigned-char -ffunction-sections -fdata-sections
-ffreestanding -fno-builtin -nostdinc
-DSTM32F407xx -D__ARM_ARCH_7EM__=1
```

### Source structure

| Directory | Contents |
|-----------|----------|
| `djysdk/djysrc/djyos/` | RTOS kernel (scheduler, heap, locks, timers, messaging) |
| `djysdk/djysrc/bsp/` | Board/CPU support packages |
| `djysdk/djysrc/component/` | OS components (filesystem, TCP/IP, GUI, shell, drivers) |
| `djysdk/djysrc/libc/` | Custom libc/libm |
| `djysdk/djysrc/third/` | Vendored third-party libraries (Lua, SQLite, mbedTLS, CMSIS, STM32 HAL) |
| `djysdk/examples/arm/` | Example projects for various ARM boards |

### Running / Testing

This is firmware for embedded hardware — there is no "run" command in the traditional sense. Validate changes by cross-compiling. The `build-explorer-stm32f4.sh` script compiles 150+ source files for the Explorer-STM32F4 board and produces a static library + object files.

### Lint

No dedicated linter is configured. Use `arm-none-eabi-gcc -Wall` warnings during compilation as the lint equivalent.

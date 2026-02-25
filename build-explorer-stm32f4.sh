#!/bin/bash
set -e

DJYSRC=/workspace/djysdk/djysrc
PROJ=/workspace/djysdk/examples/arm/Explorer-STM32F4
BUILD=/tmp/djyos-build/explorer-stm32f4
mkdir -p "$BUILD/kernel" "$BUILD/bsp" "$BUILD/component" "$BUILD/libc" "$BUILD/user" "$BUILD/startup" "$BUILD/firmware"

CC=arm-none-eabi-gcc
AR=arm-none-eabi-ar
SIZE=arm-none-eabi-size

CFLAGS="-mcpu=cortex-m4 -mthumb -mfloat-abi=hard -mfpu=fpv4-sp-d16 \
  -std=gnu99 -Wall -Wno-implicit-function-declaration -Wno-int-conversion \
  -Wno-unused-variable -Wno-address -Wno-deprecated \
  -Wno-misleading-indentation \
  -fsigned-char -ffunction-sections -fdata-sections \
  -ffreestanding -fno-builtin -nostdinc -O0 -g \
  -DDEBUG=1 -DSTM32F407xx -D__ARM_ARCH_7EM__=1"

INCLUDES="-I$DJYSRC/libc/libc/include \
  -I$DJYSRC/libc/libm/common \
  -I$DJYSRC/libc/libc/include/sys \
  -I$DJYSRC/bsp/chipdrv/include \
  -I$DJYSRC/djyos/include \
  -I$DJYSRC/djyos/heap \
  -I$DJYSRC/component \
  -I$DJYSRC/component/include \
  -I$DJYSRC/component/include/net \
  -I$PROJ/src/OS_prjcfg/include \
  -I$DJYSRC/bsp/arch/arm/cortex-m/armv7e-m/cortex-m4/include \
  -I$DJYSRC/bsp/cpudrv/stm32f4xx/include \
  -I$DJYSRC/third/firmware/CMSIS/Include \
  -I$DJYSRC/third/firmware/stm32f4 \
  -I$DJYSRC/third/firmware/stm32f4/inc \
  -I$DJYSRC/bsp/startup/stm32f407 \
  -I$DJYSRC/bsp/startup/stm32f407/EXPLORER \
  -I$DJYSRC/bsp/boarddrv/EXPLORER-stm32f4/include"

ASFLAGS="-mcpu=cortex-m4 -mthumb -mfloat-abi=hard -mfpu=fpv4-sp-d16 -g \
  -D__ARM_ARCH_7EM__=1 -DSTM32F407xx -DDEBUG=1"

ASINCLUDES="-I$DJYSRC/bsp/arch/arm/cortex-m/armv7e-m/cortex-m4/include \
  -I$DJYSRC/bsp/startup/stm32f407/EXPLORER \
  -I$DJYSRC/third/firmware/stm32f4"

compile_c() {
    local src="$1"
    local out="$2"
    echo "  CC  $(basename "$src")"
    $CC -c $CFLAGS $INCLUDES "$src" -o "$out" 2>&1 || true
}

compile_asm() {
    local src="$1"
    local out="$2"
    echo "  AS  $(basename "$src")"
    $CC -c $ASFLAGS $ASINCLUDES "$src" -o "$out" 2>&1 || true
}

TOTAL=0
ERRORS=0

echo "================================================================"
echo "  DJYOS Explorer-STM32F4 Build"
echo "  Toolchain: $($CC --version | head -1)"
echo "================================================================"
echo ""

echo "--- DJYOS Kernel ---"
for f in "$DJYSRC"/djyos/core/*.c "$DJYSRC"/djyos/int/*.c \
         "$DJYSRC"/djyos/lock/*.c "$DJYSRC"/djyos/heap/*.c \
         "$DJYSRC"/djyos/msg/*.c "$DJYSRC"/djyos/msgqueue/*.c \
         "$DJYSRC"/djyos/object/*.c "$DJYSRC"/djyos/pool/*.c \
         "$DJYSRC"/djyos/time/*.c; do
    [ -f "$f" ] || continue
    out="$BUILD/kernel/$(basename "$f" .c).o"
    compile_c "$f" "$out"
    [ -f "$out" ] && TOTAL=$((TOTAL+1)) || ERRORS=$((ERRORS+1))
done

echo ""
echo "--- Cortex-M4 BSP (C) ---"
for f in "$DJYSRC"/bsp/arch/arm/cortex-m/armv7e-m/cortex-m4/core/*.c; do
    [ -f "$f" ] || continue
    out="$BUILD/bsp/$(basename "$f" .c).o"
    compile_c "$f" "$out"
    [ -f "$out" ] && TOTAL=$((TOTAL+1)) || ERRORS=$((ERRORS+1))
done

echo ""
echo "--- Cortex-M4 BSP (ASM) ---"
for f in "$DJYSRC"/bsp/arch/arm/cortex-m/armv7e-m/cortex-m4/core/*.S; do
    [ -f "$f" ] || continue
    out="$BUILD/bsp/$(basename "$f" .S).o"
    compile_asm "$f" "$out"
    [ -f "$out" ] && TOTAL=$((TOTAL+1)) || ERRORS=$((ERRORS+1))
done

echo ""
echo "--- STM32F4 CPU Drivers ---"
for f in "$DJYSRC"/bsp/cpudrv/stm32f4xx/src/*.c; do
    [ -f "$f" ] || continue
    out="$BUILD/bsp/cpudrv_$(basename "$f" .c).o"
    compile_c "$f" "$out"
    [ -f "$out" ] && TOTAL=$((TOTAL+1)) || ERRORS=$((ERRORS+1))
done

echo ""
echo "--- Startup Code ---"
for f in "$DJYSRC"/bsp/startup/stm32f407/EXPLORER/*.c; do
    [ -f "$f" ] || continue
    out="$BUILD/startup/$(basename "$f" .c).o"
    compile_c "$f" "$out"
    [ -f "$out" ] && TOTAL=$((TOTAL+1)) || ERRORS=$((ERRORS+1))
done

echo ""
echo "--- Board Driver ---"
compile_c "$DJYSRC/bsp/boarddrv/EXPLORER-stm32f4/board.c" "$BUILD/startup/board.o"
[ -f "$BUILD/startup/board.o" ] && TOTAL=$((TOTAL+1)) || ERRORS=$((ERRORS+1))

echo ""
echo "--- OS Components ---"
for f in "$DJYSRC"/component/pipe/*.c \
         "$DJYSRC"/component/charset/*.c \
         "$DJYSRC"/component/font/font.c \
         "$DJYSRC"/component/font/ascii8x16.c \
         "$DJYSRC"/component/djybus/*.c \
         "$DJYSRC"/component/multiplex/*.c \
         "$DJYSRC"/component/timer/*.c \
         "$DJYSRC"/component/buffer/*.c \
         "$DJYSRC"/component/exp/*.c \
         "$DJYSRC"/component/hmi-input/*.c \
         "$DJYSRC"/component/shell/*.c \
         "$DJYSRC"/component/djyfs/*.c \
         "$DJYSRC"/component/driver/*.c \
         "$DJYSRC"/component/stddev/*.c; do
    [ -f "$f" ] || continue
    out="$BUILD/component/$(basename "$f" .c).o"
    compile_c "$f" "$out"
    [ -f "$out" ] && TOTAL=$((TOTAL+1)) || ERRORS=$((ERRORS+1))
done

echo ""
echo "--- libc ---"
for f in "$DJYSRC"/libc/libc/src/*.c; do
    [ -f "$f" ] || continue
    out="$BUILD/libc/$(basename "$f" .c).o"
    compile_c "$f" "$out"
    [ -f "$out" ] && TOTAL=$((TOTAL+1)) || ERRORS=$((ERRORS+1))
done

echo ""
echo "--- User Application ---"
for f in "$PROJ"/src/*.c "$PROJ"/src/critical/*.c \
         "$PROJ"/src/OS_prjcfg/*.c; do
    [ -f "$f" ] || continue
    out="$BUILD/user/$(basename "$f" .c).o"
    compile_c "$f" "$out"
    [ -f "$out" ] && TOTAL=$((TOTAL+1)) || ERRORS=$((ERRORS+1))
done

echo ""
echo "--- STM32F4 Firmware Library ---"
for f in "$DJYSRC"/third/firmware/stm32f4/src/*.c; do
    [ -f "$f" ] || continue
    out="$BUILD/firmware/$(basename "$f" .c).o"
    compile_c "$f" "$out"
    [ -f "$out" ] && TOTAL=$((TOTAL+1)) || ERRORS=$((ERRORS+1))
done

echo ""
echo "================================================================"
echo "  Build Summary"
echo "================================================================"
OBJ_COUNT=$(find "$BUILD" -name "*.o" | wc -l)
echo "  Total source files processed: $TOTAL"
echo "  Object files generated: $OBJ_COUNT"
echo ""

echo "--- Creating static library libOS ---"
find "$BUILD" -name "*.o" -not -path "*/user/*" | sort | xargs $AR rcs "$BUILD/libOS_explorerstm32f4_o0.a"
echo "  Library: $BUILD/libOS_explorerstm32f4_o0.a"
$AR t "$BUILD/libOS_explorerstm32f4_o0.a" | wc -l
echo "  object files in library"

echo ""
echo "--- Section sizes (top 10 by text) ---"
$SIZE "$BUILD"/user/*.o "$BUILD/libOS_explorerstm32f4_o0.a" 2>/dev/null | sort -k1 -n -r | head -10

echo ""
echo "Build complete!"

#!/bin/bash
# Build OP-TEE client, TA, and host

set -e

# source environment.sh

# -----------------------
# Build OP-TEE OS and TA devkit
# -----------------------
cd $OPTEE_OS_DIR
if [ ! -d "out/arm/export-ta_arm64" ]; then
    echo "[+] Building OP-TEE OS..."
    make CFG_ARM64_core=y \
         CFG_TEE_CORE_LOG_LEVEL=3 \
         CROSS_COMPILE=$CROSS_COMPILE \
         CROSS_COMPILE_core=$CROSS_COMPILE_core \
         CROSS_COMPILE_ta_arm32=$CROSS_COMPILE_ta_arm32 \
         CROSS_COMPILE_ta_arm64=$CROSS_COMPILE_ta_arm64 \
         DEBUG=1 \
         O=out/arm \
         PLATFORM=vexpress-qemu_armv8a \
         export-ta_arm64
else
    echo "[+] OP-TEE OS already built."
fi

# -----------------------
# Build optee_client
# -----------------------
cd $OPTEE_CLIENT_DIR
mkdir -p build && cd build
cmake -DCMAKE_C_COMPILER=aarch64-linux-gnu-gcc ..
make -j$(nproc)
sudo make install

# -----------------------
# Build TA
# -----------------------
cd $MINER_ATTESTOR_ROOT/ta
make CROSS_COMPILE=$CROSS_COMPILE_TA PLATFORM=jetson

# Install TA
sudo cp target/aarch64-unknown-linux-gnu/release/*.ta /lib/optee_armtz/

# -----------------------
# Build Host
# -----------------------
cd $MINER_ATTESTOR_ROOT/host
make CROSS_COMPILE=$CROSS_COMPILE_HOST TEEC_EXPORT=/usr --no-builtin-variables

# -----------------------
# Execute Host
# -----------------------
HOST_BIN=./target/aarch64-unknown-linux-gnu/release/host
if [ -f "$HOST_BIN" ]; then
    echo "[🚀] Running host binary..."
    LD_LIBRARY_PATH=/usr/lib/aarch64-linux-gnu "$HOST_BIN"
else
    echo "[✗] Host binary not found at $HOST_BIN"
fi

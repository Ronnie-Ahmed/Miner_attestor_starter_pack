#!/bin/bash

##########################################
# OP-TEE Development Environment for miner_attestor
##########################################

# ✅ Safety check: ensure script is sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  echo "[!] Please run this script using: source environment.sh"
  exit 1
fi





# Root of the project
export MINER_ATTESTOR_ROOT=$(pwd)
export OPTEE_DIR=~/optee
export OPTEE_OS_DIR=$OPTEE_DIR/optee_os
export OPTEE_CLIENT_DIR=$OPTEE_DIR/optee_client






###############
# Host build setup
###############
export TARGET_HOST=aarch64-unknown-linux-gnu
export CROSS_COMPILE_HOST=aarch64-linux-gnu-
export OPTEE_CLIENT_EXPORT="$MINER_ATTESTOR_ROOT/third_party/teaclave-sdk/optee/optee_client/export_arm64"
export OPTEE_SDK_PATH="$MINER_ATTESTOR_ROOT/third_party/teaclave-sdk/optee_os/export-arm32"

echo "[✓] Host environment configured."

###############
# TA build setup
###############
cd "$MINER_ATTESTOR_ROOT/ta" || {
    echo "[!] Error: TA directory not found"
    return 1
}
echo "[+] Switched to TA directory: $(pwd)"

export TARGET_TA=aarch64-unknown-linux-gnu
export CROSS_COMPILE_TA=aarch64-linux-gnu-
export TA_DEV_KIT_DIR="$MINER_ATTESTOR_ROOT/third_party/teaclave-sdk/optee/optee_os/out/arm-plat-vexpress/export-ta_arm64"

echo "[✓] TA environment configured."

# Return to project root
cd "$MINER_ATTESTOR_ROOT"
echo "[+] Returned to project root: $(pwd)"

# Add cargo to path
export PATH=$PATH:$HOME/.cargo/bin



echo "[🎉] Environment is ready. You can now build host and TA."

echo "[+] Checking for libteec.so.2..."

if [ -e /lib/libteec.so.2 ]; then
    echo "[✓] /lib/libteec.so.2 already exists."
elif [ -e /lib/libteec.so.1 ]; then
    echo "[!] /lib/libteec.so.2 not found, but /lib/libteec.so.1 exists."
    echo "[+] Creating symlink..."
    sudo ln -sf /lib/libteec.so.1 /lib/libteec.so.2
    echo "[✓] Symlink created: /lib/libteec.so.2 → /lib/libteec.so.1"
else
    echo "[✗] Neither /lib/libteec.so.2 nor /lib/libteec.so.1 exist. Please install libteec."
fi

echo "[-] Cleaning the build file"
make clean 
echo "[+] Running make to build the project..."
make

echo "[✓] Build complete. Now executing the host binary..."
HOST_BIN=./target/aarch64-unknown-linux-gnu/release/host
if [ -f "$HOST_BIN" ]; then
    echo "[✓] Host binary found. Making it executable..."
    chmod +x "$HOST_BIN"

    echo "[🚀] Executing the host binary..."
    LD_LIBRARY_PATH=/lib "$HOST_BIN"
else
    echo "[✗] Host binary not found at $HOST_BIN"
    return 1
fi




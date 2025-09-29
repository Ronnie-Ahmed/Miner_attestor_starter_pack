#!/bin/bash

##########################################
# OP-TEE Development Environment for miner_attestor
##########################################

# ✅ Safety check: ensure script is sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  echo "[!] Please run this script using: source environment.sh"
  exit 1
fi

📦 Install required packages
echo "[+] Updating system and installing required packages..."
sudo apt update && sudo apt upgrade -y
sudo apt install -y \
    android-tools-adb \
    android-tools-fastboot \
    autoconf \
    automake \
    bc \
    bison \
    build-essential \
    ccache \
    cpio \
    cscope \
    curl \
    device-tree-compiler \
    expect \
    flex \
    ftp-upload \
    gdisk \
    git \
    iasl \
    libattr1-dev \
    libcap-ng-dev \
    libfdt-dev \
    libftdi-dev \
    libglib2.0-dev \
    libgmp3-dev \
    libhidapi-dev \
    libmpc-dev \
    libncurses5-dev \
    libpixman-1-dev \
    libslirp-dev \
    libssl-dev \
    libtool \
    make \
    mtools \
    netcat \
    ninja-build \
    python-is-python3 \
    python3-crypto \
    python3-cryptography \
    python3-pip \
    python3-pyelftools \
    python3-serial \
    rsync \
    unzip \
    uuid-dev \
    wget \
    xdg-utils \
    xsltproc \
    xterm \
    xz-utils \
    zlib1g-dev
echo "[✓] Package installation complete."






# Root of the project
export MINER_ATTESTOR_ROOT=$(pwd)
export OPTEE_DIR=~/optee
export OPTEE_OS_DIR=$OPTEE_DIR/optee_os
export OPTEE_CLIENT_DIR=$OPTEE_DIR/optee_client

# ------------------------------
# 3️⃣ Toolchains for OP-TEE build
# ------------------------------
export CROSS_COMPILE=aarch64-linux-gnu-
export CROSS_COMPILE_core=aarch64-linux-gnu-
export CROSS_COMPILE_ta_arm64=aarch64-linux-gnu-
export CROSS_COMPILE_ta_arm32=arm-linux-gnueabihf-


# ------------------------------
# 4️⃣ Create base folder
# ------------------------------
mkdir -p $OPTEE_DIR
cd $OPTEE_DIR

# ------------------------------
# 5️⃣ Clone repositories if missing
# ------------------------------
if [ ! -d "$OPTEE_OS_DIR" ]; then
    echo "Cloning optee_os..."
    git clone https://github.com/OP-TEE/optee_os.git
else
    echo "optee_os already exists, skipping clone."
fi

if [ ! -d "$OPTEE_CLIENT_DIR" ]; then
    echo "Cloning optee_client..."
    git clone https://github.com/OP-TEE/optee_client.git
else
    echo "optee_client already exists, skipping clone."
fi

# ------------------------------
# 6️⃣ Build OP-TEE OS core + TA dev kit (only if not built yet)
# ------------------------------
cd $OPTEE_OS_DIR
if [ ! -d "out/arm/export-ta_arm64" ]; then
    echo "Building full OP-TEE OS core + TA dev kit..."
    make CFG_ARM64_core=y \
         CFG_TEE_CORE_LOG_LEVEL=3 \
         CROSS_COMPILE=aarch64-linux-gnu- \
         CROSS_COMPILE_core=aarch64-linux-gnu- \
         CROSS_COMPILE_ta_arm32=arm-linux-gnueabihf- \
         CROSS_COMPILE_ta_arm64=aarch64-linux-gnu- \
         DEBUG=1 \
         O=out/arm \
         PLATFORM=vexpress-qemu_armv8a \
         export-ta_arm64
else
    echo "OP-TEE OS already built, skipping rebuild."
fi

# ------------------------------
# 7️⃣ Build optee_client (only if not built yet)
# ------------------------------
cd $OPTEE_CLIENT_DIR
if [ ! -d "build" ]; then
    echo "Building optee_client..."
    mkdir build && cd build
    cmake -DCMAKE_C_COMPILER=aarch64-linux-gnu-gcc ..
    make
    make install
else
    echo "optee_client already built, skipping rebuild."
fi



###############
# Host build setup
###############
export TARGET_HOST=aarch64-unknown-linux-gnu
export CROSS_COMPILE_HOST=aarch64-linux-gnu-
export OPTEE_CLIENT_EXPORT=$OPTEE_CLIENT_DIR/optee_os/export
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
export TA_DEV_KIT_DIR=$OPTEE_OS_DIR/out/arm/export-ta_arm64
echo "[✓] TA environment configured."

# Return to project root
cd "$MINER_ATTESTOR_ROOT"
echo "[+] Returned to project root: $(pwd)"

# Add cargo to path
export PATH=$PATH:$HOME/.cargo/bin



echo "[🎉] Environment is ready. You can now build host and TA."

echo "[+] Checking for libteec.so.2..."

# if [ -e /lib/libteec.so.2 ]; then
#     echo "[✓] /lib/libteec.so.2 already exists."
# elif [ -e /lib/libteec.so.1 ]; then
#     echo "[!] /lib/libteec.so.2 not found, but /lib/libteec.so.1 exists."
#     echo "[+] Creating symlink..."
#     sudo ln -sf /lib/libteec.so.1 /lib/libteec.so.2
#     echo "[✓] Symlink created: /lib/libteec.so.2 → /lib/libteec.so.1"
# else
#     echo "[✗] Neither /lib/libteec.so.2 nor /lib/libteec.so.1 exist. Please install libteec."
# fi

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




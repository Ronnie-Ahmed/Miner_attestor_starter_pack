#!/bin/bash
# Simple script to clean, build, and run host binary

HOST_BIN="./target/aarch64-unknown-linux-gnu/release/host"

echo "[+] Cleaning previous builds..."
make clean

echo "[+] Building project..."
make

if [ -f "$HOST_BIN" ]; then
    echo "[+] Making host executable..."
    chmod +x "$HOST_BIN"
    
    echo "[+] Running host binary..."
    LD_LIBRARY_PATH=/lib "$HOST_BIN"
else
    echo "[✗] Host binary not found at $HOST_BIN"
fi

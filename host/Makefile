NAME := host

TARGET ?= aarch64-unknown-linux-gnu
CROSS_COMPILE ?= aarch64-linux-gnu-
OBJCOPY := $(CROSS_COMPILE)objcopy
LINKER_CFG := target.$(TARGET).linker=\"$(CROSS_COMPILE)gcc\"

# OUT_DIR := $(CURDIR)/target/$(TARGET)/release

WORKSPACE_ROOT := $(realpath $(CURDIR)/..)
TARGET_DIR := $(WORKSPACE_ROOT)/target
OUT_DIR := $(TARGET_DIR)/$(TARGET)/release

.PHONY: all host strip clean emulate

all: host strip

host:
	@cargo build --target $(TARGET) --release --config $(LINKER_CFG)

strip: host
	@$(OBJCOPY) --strip-unneeded $(OUT_DIR)/$(NAME) $(OUT_DIR)/$(NAME)

emulate: all
	@sync_to_emulator --host $(OUT_DIR)/$(NAME)

clean:
	@cargo clean

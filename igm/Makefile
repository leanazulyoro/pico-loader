# SPDX-License-Identifier: CC0-1.0
#
# Build for the in-game menu (IGM) ARM9 binary. Output: igm9.bin at the
# repo root, copied to /_pico/igm9.bin by the parent Makefile.

export BLOCKSDS         ?= /opt/blocksds/core
export WONDERFUL_TOOLCHAIN ?= /opt/wonderful
ARM_NONE_EABI_PATH      ?= $(WONDERFUL_TOOLCHAIN)/toolchain/gcc-arm-none-eabi/bin/

# Source / build layout
# ---------------------

SOURCEDIRS  := igm/source
INCLUDEDIRS := igm/source

NAME        := igm9
BUILDDIR    := build/$(NAME)
BIN         := $(NAME).bin
ELF         := build/$(NAME).elf
MAP         := build/$(NAME).map
LDSCRIPT    := igm/igm.ld

# Tools
# -----

PREFIX      := $(ARM_NONE_EABI_PATH)arm-none-eabi-
CC          := $(PREFIX)gcc
LD          := $(PREFIX)gcc
OBJCOPY     := $(PREFIX)objcopy
MKDIR       := mkdir
RM          := rm -rf

ifeq ($(VERBOSE),1)
V :=
else
V := @
endif

# Sources
# -------

SOURCES_S   := $(shell find -L $(SOURCEDIRS) -name "*.s")
SOURCES_C   := $(shell find -L $(SOURCEDIRS) -name "*.c")

OBJS        := $(addsuffix .o,$(addprefix $(BUILDDIR)/,$(SOURCES_S))) \
               $(addsuffix .o,$(addprefix $(BUILDDIR)/,$(SOURCES_C)))

DEPS        := $(OBJS:.o=.d)

# Compiler / linker flags
# -----------------------

ARCH        := -mthumb -mthumb-interwork -mcpu=arm946e-s+nofp
WARNFLAGS   := -Wall

INCLUDEFLAGS := $(foreach path,$(INCLUDEDIRS),-I$(path))

ASFLAGS     += -x assembler-with-cpp $(INCLUDEFLAGS) $(ARCH) \
               -ffunction-sections -fdata-sections

CFLAGS      += -std=gnu17 $(WARNFLAGS) $(INCLUDEFLAGS) $(ARCH) -O2 \
               -ffunction-sections -fdata-sections \
               -ffreestanding -fno-builtin

# -nostdlib: no libc; this is a freestanding binary
# --gc-sections: drop unused code
# --no-warn-rwx-segments: silence the cosmetic warning about our single rwx PHDR
LDFLAGS     := $(ARCH) -nostartfiles -nostdlib \
               -Wl,-Map,$(MAP),--gc-sections,--no-warn-rwx-segments,--entry=_start \
               -T $(LDSCRIPT)

# Targets
# -------

.PHONY: all clean

all: $(BIN)

$(BIN): $(ELF)
	@echo "  OBJCOPY.IGM $@"
	$(V)$(OBJCOPY) -O binary $< $@

$(ELF): $(OBJS) $(LDSCRIPT)
	@echo "  LD.IGM      $@"
	$(V)$(LD) -o $@ $(OBJS) $(LDFLAGS)

clean:
	@echo "  CLEAN.IGM"
	$(V)$(RM) $(BIN) $(ELF) $(MAP) $(BUILDDIR)

# Rules
# -----

$(BUILDDIR)/%.s.o : %.s
	@echo "  AS.IGM      $<"
	@$(MKDIR) -p $(@D)
	$(V)$(CC) $(ASFLAGS) -MMD -MP -c -o $@ $<

$(BUILDDIR)/%.c.o : %.c
	@echo "  CC.IGM      $<"
	@$(MKDIR) -p $(@D)
	$(V)$(CC) $(CFLAGS) -MMD -MP -c -o $@ $<

-include $(DEPS)

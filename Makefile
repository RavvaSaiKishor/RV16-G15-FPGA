
IVERILOG = iverilog
VVP = vvp

BUILD_DIR = build
INCLUDE = -Iinclude

.PHONY: all test test_bus test_dmem clean

all: test

test: test_bus test_dmem

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

test_bus: | $(BUILD_DIR)
	$(IVERILOG) -g2005 -Wall $(INCLUDE) -s tb_bus -o $(BUILD_DIR)/tb_bus.vvp rtl/bus.v rtl/bus_checker.v tb/tb_bus.v
	$(VVP) $(BUILD_DIR)/tb_bus.vvp

test_dmem: | $(BUILD_DIR)
	$(IVERILOG) -g2005 -Wall $(INCLUDE) -s tb_dmem -o $(BUILD_DIR)/tb_dmem.vvp rtl/dmem.v rtl/bus_checker.v tb/tb_dmem.v
	$(VVP) $(BUILD_DIR)/tb_dmem.vvp

clean:
	rm -rf $(BUILD_DIR)

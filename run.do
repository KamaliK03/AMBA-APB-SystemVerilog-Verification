# ============================================================================
# Script      : run.do
# Description : QuestaSim / ModelSim Compilation, Simulation, and Coverage
#               Automation Script for AMBA-APB SystemVerilog Verification
# ============================================================================

# 0. Unload any currently active simulation to release file locks
quit -sim

# 1. Clean and recreate the work library
if {[file exists work]} {
    vdel -lib work -all
}
vlib work

# 2. Compile SystemVerilog design and verification files with coverage enabled
vlog -sv +acc +cover=bcestf top.sv

# 3. Launch simulation with coverage and debug database support
vsim -coverage -debugDB -voptargs="+acc" work.tb

# 4. Open schematic and populate waveform viewer
add schematic -full tb
add wave -position insertpoint sim:/tb/vif/*

# 5. Run full verification sequence
run -all

# 6. Zoom waveform to fit full simulation window
wave zoom full

# 7. Print detailed functional and SVA coverage reports to transcript
coverage report -details
coverage report -assert -details


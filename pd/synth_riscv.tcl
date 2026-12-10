set PDK_DIR /home/ed25519/project/pdk/nangate45/OpenROAD-flow-scripts/flow/platforms/nangate45

set_db init_lib_search_path "$PDK_DIR/lib $PDK_DIR/lef"
set_db library NangateOpenCellLibrary_typical.lib
set_db lef_library {NangateOpenCellLibrary.tech.lef NangateOpenCellLibrary.macro.lef}

set_db hdl_verilog_defines SYNTHESIS
read_hdl [glob ../rtl/*.v]
elaborate FullyPipelinedCore
set_db delete_unloaded_insts false
check_design -unresolved

read_sdc riscv.sdc

syn_generic
syn_map
syn_opt

write_hdl > riscv_netlist.v
write_sdc > riscv_mapped.sdc
report_area > report_area.txt
report_timing > report_timing.txt
report_power > report_power.txt

exit
set PDK_DIR /home/ed25519/project/pdk/nangate45/OpenROAD-flow-scripts/flow/platforms/nangate45

set init_verilog riscv_netlist.v
set init_top_cell FullyPipelinedCore
set init_lef_file [list $PDK_DIR/lef/NangateOpenCellLibrary.tech.lef $PDK_DIR/lef/NangateOpenCellLibrary.macro.lef]
set init_pwr_net VDD
set init_gnd_net VSS
set init_mmmc_file mmmc.view

init_design

# 1. Floorplan
floorPlan -site FreePDK45_38x28_10R_NP_162NW_34O -r 1.0 0.5 6.0 6.0 6.0 6.0

# 2. Power Planning
globalNetConnect VDD -type pgpin -pin VDD -inst *
globalNetConnect VSS -type pgpin -pin VSS -inst *
addRing -nets {VDD VSS} -type core_rings -layer {top metal5 bottom metal5 left metal6 right metal6} -width 0.8 -spacing 0.5 -offset 1.0
sroute -connect {corePin} -nets {VDD VSS}

# 3. Placement
place_opt_design

# 4. Clock Tree Synthesis
create_ccopt_clock_tree_spec -file ccopt.spec
source ccopt.spec
ccopt_design

# 5. Routing & Post-Route Optimization (with OCV enabled for SI/timing checks)
routeDesign
setAnalysisMode -analysisType onChipVariation -cppr both
optDesign -postRoute

# 6. Fillers & Verification
addFiller -cell {FILLCELL_X1 FILLCELL_X2 FILLCELL_X4 FILLCELL_X8} -prefix FILL
verifyConnectivity -type all -noAntenna
verify_drc

# 7. Reports & GDS Export
report_timing > pnr_timing.txt
report_area > pnr_area.txt
saveNetlist riscv_post_pnr.v
streamOut riscv.gds -merge [list $PDK_DIR/gds/NangateOpenCellLibrary.gds] -units 1000 -mode ALL

exit
set root [file dirname [file normalize [info script]]]

create_project star_swarm [file join $root vivado] -part xc7a100tcsg324-1 -force
catch { set_property board_part digilentinc.com:nexys-a7-100t:part0:1.3 [current_project] }

add_files -norecurse [glob [file join $root src *.sv]]
set_property file_type SystemVerilog [get_files *.sv]
add_files -fileset constrs_1 -norecurse [file join $root constraints star_swarm.xdc]

set tbs [glob -nocomplain [file join $root sim *.sv]]
if {[llength $tbs]} {
    add_files -fileset sim_1 -norecurse $tbs
    set_property file_type SystemVerilog [get_files -of_objects [get_filesets sim_1] *.sv]
    set_property top tb_game [get_filesets sim_1]
    set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]
}

set_property top star_swarm [get_filesets sources_1]
update_compile_order -fileset sources_1
puts "Project ready: click Generate Bitstream in the Flow Navigator."

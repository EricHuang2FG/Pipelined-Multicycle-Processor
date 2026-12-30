onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate /pipeline_tb/reset
add wave -noupdate /pipeline_tb/clock
add wave -noupdate -divider {Hex Display}
add wave -noupdate -radix hexadecimal /pipeline_tb/DUT/HEX_display/in0
add wave -noupdate -radix hexadecimal /pipeline_tb/DUT/HEX_display/in1
add wave -noupdate -radix hexadecimal /pipeline_tb/DUT/HEX_display/in2
add wave -noupdate -radix hexadecimal /pipeline_tb/DUT/HEX_display/in3
add wave -noupdate -radix hexadecimal /pipeline_tb/DUT/performance_counter
add wave -noupdate -radix hexadecimal /pipeline_tb/DUT/IR1_out
add wave -noupdate -radix hexadecimal /pipeline_tb/DUT/IR2_out
add wave -noupdate -radix hexadecimal /pipeline_tb/DUT/IR3_out
add wave -noupdate -radix hexadecimal /pipeline_tb/DUT/IR4_out
add wave -noupdate -radix hexadecimal /pipeline_tb/DUT/VRF_block/v

add wave -noupdate -divider {pipeline.v inputs}
add wave -noupdate /pipeline_tb/KEY
add wave -noupdate /pipeline_tb/SW
add wave -noupdate -divider {pipeline.v outputs}
add wave -noupdate /pipeline_tb/LEDG
add wave -noupdate /pipeline_tb/LEDR
add wave -noupdate /pipeline_tb/HEX0
add wave -noupdate /pipeline_tb/HEX1
add wave -noupdate /pipeline_tb/HEX2
add wave -noupdate /pipeline_tb/HEX3
add wave -noupdate /pipeline_tb/HEX4
add wave -noupdate /pipeline_tb/HEX5
add wave -noupdate /pipeline_tb/HEX6
add wave -noupdate /pipeline_tb/HEX7
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {2500 ns} 0}
configure wave -namecolwidth 227
configure wave -valuecolwidth 57
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1000
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {2500 ns}

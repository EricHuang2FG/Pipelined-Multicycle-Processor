# this runs all vector test programs and prints PASS/FAIL for each one.
# how to use (from the sim folder, in da ModelSim console):
#   do run_vector_tests.do                 (runs all tests)
#   do run_vector_tests.do vtest1_basic    (runs one test)
# must assemble the tests first (in test_programs/vector_tests).

# initialize the processor
# creates a folder called work to store compiled design (same as compile.do but w tests now)
vlib work
vlog -vlog01compat -work work ../rtl/multicycle.v
vlog -vlog01compat -work work ../rtl/mux2to1_8bit.v
vlog -vlog01compat -work work ../rtl/mux2to1_2bit.v
vlog -vlog01compat -work work ../rtl/mux5to1_8bit.v
vlog -vlog01compat -work work ../rtl/memory.v
vlog -vlog01compat -work work ../ip/DualMem.v
vlog -vlog01compat -work work ../ip/DataMemory.v
vlog -vlog01compat -work work ../rtl/register_8bit.v
vlog -vlog01compat -work work ../rtl/register_32bit.v
vlog -vlog01compat -work work ../rtl/ALU.v
vlog -vlog01compat -work work ../rtl/RF.v
vlog -vlog01compat -work work ../rtl/extend.v
vlog -vlog01compat -work work ../rtl/HEX.v
vlog -vlog01compat -work work ../rtl/FSM.v
vlog -vlog01compat -work work ../rtl/VRF.v
vlog -vlog01compat -work work ../tb/vector_tb.v


# figures out which tests to run
set test_dir ../test_programs/vector_tests
if {$argc >= 1} {
	set tests [list $1]
} else {
	set tests {vtest0_scalar vtest1_basic vtest2_overflow vtest3_regs vtest4_wrap vtest5_loop}
}

# loops through the tests
foreach t $tests {
	echo "=== $t ==="
	vsim -quiet -onfinish stop -L altera_mf_ver -L lpm_ver +EXP=$test_dir/$t.exp vector_tb
	mem load -i $test_dir/$t.mif.mem -format mti /vector_tb/DUT/DataMem/b2v_inst/altsyncram_component/m_default/altsyncram_inst/mem_data
	run -all
	quit -sim
}

vsim -L altera_mf_ver -L lpm_ver pipeline_tb
mem load -i $1 -format mti /pipeline_tb/DUT/InstructionDataMem/b2v_inst/altsyncram_component/m_default/altsyncram_inst/mem_data

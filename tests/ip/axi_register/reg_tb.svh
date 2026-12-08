// A manager, through one register to its own memory: the ram_tb scenarios,
// with WRAP (the memory model wraps).
class reg_tb extends ip_axi_tb #(P);
    function new(string name, fw_component parent);
        super.new(name, parent);
        use_wrap = 1;
    endfunction

    virtual task tests();
        single_write_read(16'h0100);
        random_bursts(16'h1000, 30);
        concurrent_ids(16'h4000, 4, 10);
    endtask
endclass

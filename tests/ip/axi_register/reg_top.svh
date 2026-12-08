class reg_top extends fw_component;
    reg_api          dut;
    reg_tb           tb0, tb1, tb2;
    ip_axi_mem #(P)  mem0, mem1, mem2;

    function new(string name, fw_component parent);
        super.new(name, parent);
    endfunction

    function void build();
        dut  = reg_api_reg::create("dut", this);
        tb0  = new("tb0", this);
        tb1  = new("tb1", this);
        tb2  = new("tb2", this);
        mem0 = new("mem0", this);
        mem1 = new("mem1", this);
        mem2 = new("mem2", this);
    endfunction

    function void connect();
        tb0.m.connect(dut.s0);
        tb1.m.connect(dut.s1);
        tb2.m.connect(dut.s2);
        dut.m0.connect(mem0.s);
        dut.m1.connect(mem1.s);
        dut.m2.connect(mem2.s);
        // Random response delays, so R and B queue up behind the registers.
        mem0.sub.max_delay = 100;
        mem1.sub.max_delay = 100;
        mem2.sub.max_delay = 100;
    endfunction
endclass

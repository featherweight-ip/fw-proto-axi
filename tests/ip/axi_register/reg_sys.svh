class reg_sys extends fw_rtl_structural;
    axi4_sub_sp #(P) s0, s1, s2;
    axi4_mgr_sp #(P) m0, m1, m2;
    reg_rtl          r0, r1, r2;

    function new(string name, fw_component parent);
        super.new(name, parent);
    endfunction

    virtual function string module_name(); return "reg_sys"; endfunction

    function void build();
        s0 = new("s0", this);
        s1 = new("s1", this);
        s2 = new("s2", this);
        m0 = new("m0", this);
        m1 = new("m1", this);
        m2 = new("m2", this);
        r0 = new("r0", this);
        r1 = new("r1", this);
        r2 = new("r2", this);
        r0.reg_type = 0;
        r1.reg_type = 1;
        r2.reg_type = 2;
    endfunction

    function void connect();
        s0.bind_inner(r0.s);
        s1.bind_inner(r1.s);
        s2.bind_inner(r2.s);
        m0.bind_inner(r0.m);
        m1.bind_inner(r1.m);
        m2.bind_inner(r2.m);
    endfunction
endclass

class reg_rtl extends fw_extern_component;
    axi4_sub_sp #(P) s;
    axi4_mgr_sp #(P) m;
    // Every channel's register type: 0 bypass, 1 simple buffer, 2 skid buffer.
    longint unsigned reg_type = 1;

    function new(string name, fw_component parent);
        super.new(name, parent);
    endfunction

    virtual function string extern_module(); return "axi_register"; endfunction

    function void build();
        s = new("s", this);
        m = new("m", this);
    endfunction

    virtual function void extern_map(fw_extern_map x);
        x.param("DATA_WIDTH", P.DATA_W);
        x.param("ADDR_WIDTH", P.ADDR_W);
        x.param("ID_WIDTH", P.ID_W);
        x.param("AW_REG_TYPE", reg_type);
        x.param("W_REG_TYPE", reg_type);
        x.param("B_REG_TYPE", reg_type);
        x.param("AR_REG_TYPE", reg_type);
        x.param("R_REG_TYPE", reg_type);
        x.clock("clk");
        x.reset("rst");
        x.prefix(s, "s_axi_");
        x.prefix(m, "m_axi_");
        // USER is off (*USER_ENABLE = 0); its pins are still there.
        x.tie("s_axi_awuser", 0);
        x.tie("s_axi_wuser", 0);
        x.tie("s_axi_aruser", 0);
        x.tie("m_axi_buser", 0);
        x.tie("m_axi_ruser", 0);
        x.open("s_axi_buser");
        x.open("s_axi_ruser");
        x.open("m_axi_awuser");
        x.open("m_axi_wuser");
        x.open("m_axi_aruser");
    endfunction
endclass

// The kit's pin checker (src/checker/axi4_checker.sv) on one AXI4 port of a
// wrapped IP, connected by hierarchical name to the emitted top's wires
// (PFX: e.g. u_sim.dut_core_s_). Both sides' rules are asserted, in
// COUNT_ONLY mode: the bench adds INST.n_err_m + INST.n_err_s to its errors.
// QOS and REGION are passed in (an IP without them gives 4'd0); USER is
// absent on every wrapped IP. The bench declares `clock`, `reset` and
// `plant_chk` (+plant_chk: RLAST is hidden from the checker, which must
// then count failures).
`ifndef IP_AXI_PIN_CHK_SVH
`define IP_AXI_PIN_CHK_SVH
`define IP_AXI_PIN_CHK(INST, PP, PFX, AWQOS, ARQOS, AWREGION, ARREGION) \
    axi4_checker #(.P(PP), .MAX_OUT(32), .COUNT_ONLY(1'b1)) INST ( \
        .aclk(clock), .aresetn(!reset), \
        .awvalid(PFX``awvalid), .awready(PFX``awready), .awid(PFX``awid), \
        .awaddr(PFX``awaddr), .awlen(PFX``awlen), .awsize(PFX``awsize), \
        .awburst(PFX``awburst), .awlock(PFX``awlock), .awcache(PFX``awcache), \
        .awprot(PFX``awprot), .awqos(AWQOS), .awregion(AWREGION), .awuser(1'b0), \
        .wvalid(PFX``wvalid), .wready(PFX``wready), .wdata(PFX``wdata), \
        .wstrb(PFX``wstrb), .wlast(PFX``wlast), .wuser(1'b0), \
        .bvalid(PFX``bvalid), .bready(PFX``bready), .bid(PFX``bid), \
        .bresp(PFX``bresp), .buser(1'b0), \
        .arvalid(PFX``arvalid), .arready(PFX``arready), .arid(PFX``arid), \
        .araddr(PFX``araddr), .arlen(PFX``arlen), .arsize(PFX``arsize), \
        .arburst(PFX``arburst), .arlock(PFX``arlock), .arcache(PFX``arcache), \
        .arprot(PFX``arprot), .arqos(ARQOS), .arregion(ARREGION), .aruser(1'b0), \
        .rvalid(PFX``rvalid), .rready(PFX``rready), .rid(PFX``rid), \
        .rdata(PFX``rdata), .rresp(PFX``rresp), .rlast(PFX``rlast && !plant_chk), \
        .ruser(1'b0))
`endif

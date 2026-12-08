// Formal check of verilog-axi's axi_register (the reference register slice)
// against the AXI4 pin checker. Run by tests/formal/fv_reg.sh.
//
// The s-side pins are driven by a free manager and the m-side pins by a free
// subordinate; a checker on each port assumes the free side's rules and
// asserts the register's: on s_axi the register is the subordinate, on m_axi
// the manager. One reset at the start (rst = !aresetn; see FV_RERESET).
// The register type of each channel is a parameter (fv_reg.sh sets all five
// to 0, 1 or 2 with chparam).
module axi_register_fv
    import fw_proto_axi4_defs_pkg::*;
#(
    parameter int AW_REG_TYPE = 2,
    parameter int W_REG_TYPE  = 2,
    parameter int B_REG_TYPE  = 2,
    parameter int AR_REG_TYPE = 2,
    parameter int R_REG_TYPE  = 2
) (
    input logic        aclk,
    input logic        aresetn,
    // s_axi: from the free manager
    input logic        s_awvalid, s_awlock, s_wvalid, s_wlast, s_bready,
    input logic        s_arvalid, s_arlock, s_rready,
    input logic [0:0]  s_awid, s_arid,
    input logic [15:0] s_awaddr, s_araddr,
    input logic [7:0]  s_awlen, s_arlen,
    input logic [2:0]  s_awsize, s_arsize, s_awprot, s_arprot,
    input logic [1:0]  s_awburst, s_arburst,
    input logic [3:0]  s_awcache, s_arcache, s_awqos, s_arqos, s_awregion, s_arregion,
    input logic [3:0]  s_wstrb,
    input logic [31:0] s_wdata,
    // m_axi: from the free subordinate
    input logic        m_awready, m_wready, m_bvalid, m_arready, m_rvalid, m_rlast,
    input logic [0:0]  m_bid, m_rid,
    input logic [1:0]  m_bresp, m_rresp,
    input logic [31:0] m_rdata
);
    localparam axi4_param_t P = '{ADDR_W: 16, DATA_W: 32, ID_W: 1,
        AWUSER_W: 0, WUSER_W: 0, BUSER_W: 0, ARUSER_W: 0, RUSER_W: 0,
        HAS_QOS: 1, HAS_REGION: 1};

    logic        s_awready, s_wready, s_bvalid, s_arready, s_rvalid, s_rlast;
    logic [0:0]  s_bid, s_rid, s_buser, s_ruser;
    logic [1:0]  s_bresp, s_rresp;
    logic [31:0] s_rdata;

    logic        m_awvalid, m_awlock, m_wvalid, m_wlast, m_bready;
    logic        m_arvalid, m_arlock, m_rready;
    logic [0:0]  m_awid, m_arid, m_awuser, m_wuser, m_aruser;
    logic [15:0] m_awaddr, m_araddr;
    logic [7:0]  m_awlen, m_arlen;
    logic [2:0]  m_awsize, m_arsize, m_awprot, m_arprot;
    logic [1:0]  m_awburst, m_arburst;
    logic [3:0]  m_awcache, m_arcache, m_awqos, m_arqos, m_awregion, m_arregion;
    logic [3:0]  m_wstrb;
    logic [31:0] m_wdata;

    axi_register #(
        .DATA_WIDTH(32), .ADDR_WIDTH(16), .ID_WIDTH(1),
        .AW_REG_TYPE(AW_REG_TYPE), .W_REG_TYPE(W_REG_TYPE), .B_REG_TYPE(B_REG_TYPE),
        .AR_REG_TYPE(AR_REG_TYPE), .R_REG_TYPE(R_REG_TYPE)
    ) u_dut (
        .clk(aclk), .rst(!aresetn),
        .s_axi_awid(s_awid), .s_axi_awaddr(s_awaddr), .s_axi_awlen(s_awlen),
        .s_axi_awsize(s_awsize), .s_axi_awburst(s_awburst), .s_axi_awlock(s_awlock),
        .s_axi_awcache(s_awcache), .s_axi_awprot(s_awprot), .s_axi_awqos(s_awqos),
        .s_axi_awregion(s_awregion), .s_axi_awuser(1'b0),
        .s_axi_awvalid(s_awvalid), .s_axi_awready(s_awready),
        .s_axi_wdata(s_wdata), .s_axi_wstrb(s_wstrb), .s_axi_wlast(s_wlast),
        .s_axi_wuser(1'b0), .s_axi_wvalid(s_wvalid), .s_axi_wready(s_wready),
        .s_axi_bid(s_bid), .s_axi_bresp(s_bresp), .s_axi_buser(s_buser),
        .s_axi_bvalid(s_bvalid), .s_axi_bready(s_bready),
        .s_axi_arid(s_arid), .s_axi_araddr(s_araddr), .s_axi_arlen(s_arlen),
        .s_axi_arsize(s_arsize), .s_axi_arburst(s_arburst), .s_axi_arlock(s_arlock),
        .s_axi_arcache(s_arcache), .s_axi_arprot(s_arprot), .s_axi_arqos(s_arqos),
        .s_axi_arregion(s_arregion), .s_axi_aruser(1'b0),
        .s_axi_arvalid(s_arvalid), .s_axi_arready(s_arready),
        .s_axi_rid(s_rid), .s_axi_rdata(s_rdata), .s_axi_rresp(s_rresp),
        .s_axi_rlast(s_rlast), .s_axi_ruser(s_ruser),
        .s_axi_rvalid(s_rvalid), .s_axi_rready(s_rready),
        .m_axi_awid(m_awid), .m_axi_awaddr(m_awaddr), .m_axi_awlen(m_awlen),
        .m_axi_awsize(m_awsize), .m_axi_awburst(m_awburst), .m_axi_awlock(m_awlock),
        .m_axi_awcache(m_awcache), .m_axi_awprot(m_awprot), .m_axi_awqos(m_awqos),
        .m_axi_awregion(m_awregion), .m_axi_awuser(m_awuser),
        .m_axi_awvalid(m_awvalid), .m_axi_awready(m_awready),
        .m_axi_wdata(m_wdata), .m_axi_wstrb(m_wstrb), .m_axi_wlast(m_wlast),
        .m_axi_wuser(m_wuser), .m_axi_wvalid(m_wvalid), .m_axi_wready(m_wready),
        .m_axi_bid(m_bid), .m_axi_bresp(m_bresp), .m_axi_buser(1'b0),
        .m_axi_bvalid(m_bvalid), .m_axi_bready(m_bready),
        .m_axi_arid(m_arid), .m_axi_araddr(m_araddr), .m_axi_arlen(m_arlen),
        .m_axi_arsize(m_arsize), .m_axi_arburst(m_arburst), .m_axi_arlock(m_arlock),
        .m_axi_arcache(m_arcache), .m_axi_arprot(m_arprot), .m_axi_arqos(m_arqos),
        .m_axi_arregion(m_arregion), .m_axi_aruser(m_aruser),
        .m_axi_arvalid(m_arvalid), .m_axi_arready(m_arready),
        .m_axi_rid(m_rid), .m_axi_rdata(m_rdata), .m_axi_rresp(m_rresp),
        .m_axi_rlast(m_rlast), .m_axi_ruser(1'b0),
        .m_axi_rvalid(m_rvalid), .m_axi_rready(m_rready)
    );

    // s_axi: the free manager's rules assumed, the register's asserted.
    axi4_checker #(.P(P), .MAX_OUT(2), .ASSUME_MGR(1'b1)) u_chk_s (
        .aclk, .aresetn,
        .awvalid(s_awvalid), .awready(s_awready), .awid(s_awid), .awaddr(s_awaddr),
        .awlen(s_awlen), .awsize(s_awsize), .awburst(s_awburst), .awlock(s_awlock),
        .awcache(s_awcache), .awprot(s_awprot), .awqos(s_awqos), .awregion(s_awregion),
        .awuser(1'b0),
        .wvalid(s_wvalid), .wready(s_wready), .wdata(s_wdata), .wstrb(s_wstrb),
        .wlast(s_wlast), .wuser(1'b0),
        .bvalid(s_bvalid), .bready(s_bready), .bid(s_bid), .bresp(s_bresp), .buser(1'b0),
        .arvalid(s_arvalid), .arready(s_arready), .arid(s_arid), .araddr(s_araddr),
        .arlen(s_arlen), .arsize(s_arsize), .arburst(s_arburst), .arlock(s_arlock),
        .arcache(s_arcache), .arprot(s_arprot), .arqos(s_arqos), .arregion(s_arregion),
        .aruser(1'b0),
        .rvalid(s_rvalid), .rready(s_rready), .rid(s_rid), .rdata(s_rdata),
        .rresp(s_rresp), .rlast(s_rlast), .ruser(1'b0)
    );

    // m_axi: the free subordinate's rules assumed, the register's asserted.
    // Room for two more write-data bursts ahead of their AW than on s_axi:
    // the AW register may hold back up to two AWs the s side has counted.
    axi4_checker #(.P(P), .MAX_OUT(4), .ASSUME_SUB(1'b1)) u_chk_m (
        .aclk, .aresetn,
        .awvalid(m_awvalid), .awready(m_awready), .awid(m_awid), .awaddr(m_awaddr),
        .awlen(m_awlen), .awsize(m_awsize), .awburst(m_awburst), .awlock(m_awlock),
        .awcache(m_awcache), .awprot(m_awprot), .awqos(m_awqos), .awregion(m_awregion),
        .awuser(1'b0),
        .wvalid(m_wvalid), .wready(m_wready), .wdata(m_wdata), .wstrb(m_wstrb),
        .wlast(m_wlast), .wuser(1'b0),
        .bvalid(m_bvalid), .bready(m_bready), .bid(m_bid), .bresp(m_bresp), .buser(1'b0),
        .arvalid(m_arvalid), .arready(m_arready), .arid(m_arid), .araddr(m_araddr),
        .arlen(m_arlen), .arsize(m_arsize), .arburst(m_arburst), .arlock(m_arlock),
        .arcache(m_arcache), .arprot(m_arprot), .arqos(m_arqos), .arregion(m_arregion),
        .aruser(1'b0),
        .rvalid(m_rvalid), .rready(m_rready), .rid(m_rid), .rdata(m_rdata),
        .rresp(m_rresp), .rlast(m_rlast), .ruser(1'b0)
    );

    logic init = 1'b1;
    always_ff @(posedge aclk) init <= 1'b0;
    always_comb if (init) assume (!aresetn);
    // Full-width aligned writes, so any WSTRB is legal. The checker can only
    // check a beat's strobes against its AW once it has seen that AW: on
    // s_axi a W beat may run ahead of its AW (strobes unchecked, so free),
    // and the register may then put the AW first on m_axi, where the same
    // strobes are checked. Without this the free manager's strobes break
    // the m-side w_lanes rule, through no fault of the register.
    always_comb begin
        assume (s_awsize == 3'd2);
        assume (s_awaddr[1:0] == 2'b00);
    end
`ifndef FV_RERESET
    // One reset, at the start. verilog-axi resets synchronously, so on a
    // later reset its VALIDs stay high for the first cycle of it, which the
    // checker's A3.1.2 rule rejects (FV_RERESET shows it; axi-plan §9 K7d).
    always_comb if (!init) assume (aresetn);
`endif

`ifdef FV_COVER
    // Not vacuous: a write burst and a read burst complete through the register.
    always_ff @(posedge aclk) if (aresetn) begin
        cover (s_bvalid && s_bready);
        cover (s_rvalid && s_rready && s_rlast && m_arlen == 8'd1);
    end
`endif
endmodule

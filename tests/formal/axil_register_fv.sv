// Formal check of verilog-axi's axil_register against the AXI4-Lite pin
// checker. Run by tests/formal/fv_reg.sh. The same arrangement as
// axi_register_fv.sv: a free manager on s_axil, a free subordinate on
// m_axil, a checker on each port asserting the register's rules. One reset
// at the start (FV_RERESET allows later ones; see axi_register_fv.sv).
module axil_register_fv
    import fw_proto_axi4l_defs_pkg::*;
#(
    parameter int AW_REG_TYPE = 2,
    parameter int W_REG_TYPE  = 2,
    parameter int B_REG_TYPE  = 2,
    parameter int AR_REG_TYPE = 2,
    parameter int R_REG_TYPE  = 2
) (
    input logic        aclk,
    input logic        aresetn,
    // s_axil: from the free manager
    input logic        s_awvalid, s_wvalid, s_bready, s_arvalid, s_rready,
    input logic [15:0] s_awaddr, s_araddr,
    input logic [2:0]  s_awprot, s_arprot,
    input logic [3:0]  s_wstrb,
    input logic [31:0] s_wdata,
    // m_axil: from the free subordinate
    input logic        m_awready, m_wready, m_bvalid, m_arready, m_rvalid,
    input logic [1:0]  m_bresp, m_rresp,
    input logic [31:0] m_rdata
);
    localparam axi4l_param_t P = '{ADDR_W: 16, DATA_W: 32};

    logic        s_awready, s_wready, s_bvalid, s_arready, s_rvalid;
    logic [1:0]  s_bresp, s_rresp;
    logic [31:0] s_rdata;

    logic        m_awvalid, m_wvalid, m_bready, m_arvalid, m_rready;
    logic [15:0] m_awaddr, m_araddr;
    logic [2:0]  m_awprot, m_arprot;
    logic [3:0]  m_wstrb;
    logic [31:0] m_wdata;

    axil_register #(
        .DATA_WIDTH(32), .ADDR_WIDTH(16),
        .AW_REG_TYPE(AW_REG_TYPE), .W_REG_TYPE(W_REG_TYPE), .B_REG_TYPE(B_REG_TYPE),
        .AR_REG_TYPE(AR_REG_TYPE), .R_REG_TYPE(R_REG_TYPE)
    ) u_dut (
        .clk(aclk), .rst(!aresetn),
        .s_axil_awaddr(s_awaddr), .s_axil_awprot(s_awprot),
        .s_axil_awvalid(s_awvalid), .s_axil_awready(s_awready),
        .s_axil_wdata(s_wdata), .s_axil_wstrb(s_wstrb),
        .s_axil_wvalid(s_wvalid), .s_axil_wready(s_wready),
        .s_axil_bresp(s_bresp), .s_axil_bvalid(s_bvalid), .s_axil_bready(s_bready),
        .s_axil_araddr(s_araddr), .s_axil_arprot(s_arprot),
        .s_axil_arvalid(s_arvalid), .s_axil_arready(s_arready),
        .s_axil_rdata(s_rdata), .s_axil_rresp(s_rresp),
        .s_axil_rvalid(s_rvalid), .s_axil_rready(s_rready),
        .m_axil_awaddr(m_awaddr), .m_axil_awprot(m_awprot),
        .m_axil_awvalid(m_awvalid), .m_axil_awready(m_awready),
        .m_axil_wdata(m_wdata), .m_axil_wstrb(m_wstrb),
        .m_axil_wvalid(m_wvalid), .m_axil_wready(m_wready),
        .m_axil_bresp(m_bresp), .m_axil_bvalid(m_bvalid), .m_axil_bready(m_bready),
        .m_axil_araddr(m_araddr), .m_axil_arprot(m_arprot),
        .m_axil_arvalid(m_arvalid), .m_axil_arready(m_arready),
        .m_axil_rdata(m_rdata), .m_axil_rresp(m_rresp),
        .m_axil_rvalid(m_rvalid), .m_axil_rready(m_rready)
    );

    // s_axil: the free manager's rules assumed, the register's asserted.
    axi4l_checker #(.P(P), .MAX_OUT(2), .ASSUME_MGR(1'b1)) u_chk_s (
        .aclk, .aresetn,
        .awvalid(s_awvalid), .awready(s_awready), .awaddr(s_awaddr), .awprot(s_awprot),
        .wvalid(s_wvalid), .wready(s_wready), .wdata(s_wdata), .wstrb(s_wstrb),
        .bvalid(s_bvalid), .bready(s_bready), .bresp(s_bresp),
        .arvalid(s_arvalid), .arready(s_arready), .araddr(s_araddr), .arprot(s_arprot),
        .rvalid(s_rvalid), .rready(s_rready), .rdata(s_rdata), .rresp(s_rresp)
    );

    // m_axil: the free subordinate's rules assumed, the register's asserted.
    // (Every count on m_axil is at most the same count on s_axil.)
    axi4l_checker #(.P(P), .MAX_OUT(2), .ASSUME_SUB(1'b1)) u_chk_m (
        .aclk, .aresetn,
        .awvalid(m_awvalid), .awready(m_awready), .awaddr(m_awaddr), .awprot(m_awprot),
        .wvalid(m_wvalid), .wready(m_wready), .wdata(m_wdata), .wstrb(m_wstrb),
        .bvalid(m_bvalid), .bready(m_bready), .bresp(m_bresp),
        .arvalid(m_arvalid), .arready(m_arready), .araddr(m_araddr), .arprot(m_arprot),
        .rvalid(m_rvalid), .rready(m_rready), .rdata(m_rdata), .rresp(m_rresp)
    );

    logic init = 1'b1;
    always_ff @(posedge aclk) init <= 1'b0;
    always_comb if (init) assume (!aresetn);
`ifndef FV_RERESET
    always_comb if (!init) assume (aresetn);
`endif

`ifdef FV_COVER
    // Not vacuous: a write and a read complete through the register.
    always_ff @(posedge aclk) if (aresetn) begin
        cover (s_bvalid && s_bready);
        cover (s_rvalid && s_rready);
    end
`endif
endmodule

// Passive AXI4-Lite interface checker, pins only. IHI0022H A3.1.2, A3.2.1,
// A3.3.1, B1.1. The same structure as axi4_checker: synthesizable immediate
// assertions on registered history, for sim and formal (through sv2v).
//
// Each rule binds one side of the interface. ASSUME_MGR / ASSUME_SUB turn
// that side's rules into assumptions, for a formal harness whose inputs on
// that side are free.
//
// Every transaction is one transfer, so the bookkeeping is three counts:
// writes with AW accepted and no B yet, write-data beats with no B yet, and
// reads with AR accepted and no R yet. Each is bounded by MAX_OUT; going
// past that is a checker-capacity failure, reported on the manager side.
module axi4l_checker
    import fw_proto_axi4l_defs_pkg::*;
#(
    parameter axi4l_param_t P         = AXI4L_PARAM_DEFAULT,
    parameter int unsigned MAX_OUT    = 8,
    parameter bit          ASSUME_MGR = 1'b0,
    parameter bit          ASSUME_SUB = 1'b0,
    // Simulation only: a failed rule counts in n_err_m / n_err_s (read by
    // hierarchical name) instead of asserting. For tests that plant faults.
    parameter bit          COUNT_ONLY = 1'b0,
    localparam int unsigned AW_ = P.ADDR_W,
    localparam int unsigned DW_ = P.DATA_W
) (
    input logic             aclk,
    input logic             aresetn,
    // AW
    input logic             awvalid,
    input logic             awready,
    input logic [AW_-1:0]   awaddr,
    input logic [2:0]       awprot,
    // W
    input logic             wvalid,
    input logic             wready,
    input logic [DW_-1:0]   wdata,
    input logic [DW_/8-1:0] wstrb,
    // B
    input logic             bvalid,
    input logic             bready,
    input logic [1:0]       bresp,
    // AR
    input logic             arvalid,
    input logic             arready,
    input logic [AW_-1:0]   araddr,
    input logic [2:0]       arprot,
    // R
    input logic             rvalid,
    input logic             rready,
    input logic [DW_-1:0]   rdata,
    input logic [1:0]       rresp
);
    localparam int unsigned N  = MAX_OUT;
    localparam int unsigned CW = $clog2(N + 1);  // counts 0..N

    // A manager-side and a subordinate-side rule, as in axi4_checker.
`ifdef FORMAL
`define AXI4L_CHK_M(c) begin if (ASSUME_MGR) begin assume (c); end else begin assert (c); end end
`define AXI4L_CHK_S(c) begin if (ASSUME_SUB) begin assume (c); end else begin assert (c); end end
`else
    // Failed rules seen with COUNT_ONLY (at most one count per side per cycle).
    /* verilator lint_off UNUSEDSIGNAL */
    int unsigned n_err_m, n_err_s;  // 2-state: 0 at start
    /* verilator lint_on UNUSEDSIGNAL */
`define AXI4L_CHK_M(c) begin if (ASSUME_MGR) begin assume (c); end \
    else if (COUNT_ONLY) begin if (!(c)) n_err_m <= n_err_m + 1; end \
    else begin assert (c); end end
`define AXI4L_CHK_S(c) begin if (ASSUME_SUB) begin assume (c); end \
    else if (COUNT_ONLY) begin if (!(c)) n_err_s <= n_err_s + 1; end \
    else begin assert (c); end end
`endif

    // ------------------------------------------------------------------
    // Payloads, for the stability rules
    // ------------------------------------------------------------------
    wire [AW_+3-1:0]       aw_pl = {awaddr, awprot};
    wire [DW_+DW_/8-1:0]   w_pl  = {wdata, wstrb};
    wire [1:0]             b_pl  = bresp;
    wire [AW_+3-1:0]       ar_pl = {araddr, arprot};
    wire [DW_+2-1:0]       r_pl  = {rdata, rresp};

    logic past_aresetn;
    logic past_awvalid, past_awready, past_wvalid, past_wready;
    logic past_bvalid, past_bready, past_arvalid, past_arready;
    logic past_rvalid, past_rready;
    logic [$bits(aw_pl)-1:0] past_aw_pl;
    logic [$bits(w_pl)-1:0]  past_w_pl;
    logic [$bits(b_pl)-1:0]  past_b_pl;
    logic [$bits(ar_pl)-1:0] past_ar_pl;
    logic [$bits(r_pl)-1:0]  past_r_pl;

    always_ff @(posedge aclk) begin
        past_aresetn <= aresetn;
        past_awvalid <= awvalid;  past_awready <= awready;  past_aw_pl <= aw_pl;
        past_wvalid  <= wvalid;   past_wready  <= wready;   past_w_pl  <= w_pl;
        past_bvalid  <= bvalid;   past_bready  <= bready;   past_b_pl  <= b_pl;
        past_arvalid <= arvalid;  past_arready <= arready;  past_ar_pl <= ar_pl;
        past_rvalid  <= rvalid;   past_rready  <= rready;   past_r_pl  <= r_pl;
    end

    wire aw_hs = awvalid && awready;
    wire w_hs  = wvalid  && wready;
    wire b_hs  = bvalid  && bready;
    wire ar_hs = arvalid && arready;
    wire r_hs  = rvalid  && rready;

    // ------------------------------------------------------------------
    // Outstanding counts. A B retires one AW and one W beat; an R retires
    // one AR. A count never goes below 0, even past a failed rule.
    // ------------------------------------------------------------------
    logic [CW-1:0] aw_n, w_n, ar_n;

    always_ff @(posedge aclk) begin
        if (!aresetn) begin
            aw_n <= '0;  w_n <= '0;  ar_n <= '0;
        end else begin
            aw_n <= aw_n + CW'(aw_hs && aw_n < CW'(N)) - CW'(b_hs && aw_n != '0);
            w_n  <= w_n  + CW'(w_hs  && w_n  < CW'(N)) - CW'(b_hs && w_n  != '0);
            ar_n <= ar_n + CW'(ar_hs && ar_n < CW'(N)) - CW'(r_hs && ar_n != '0);
        end
    end

    // ------------------------------------------------------------------
    // Rules
    // ------------------------------------------------------------------
    // In reset, or in the first cycle after it.
    wire run = past_aresetn && aresetn;

    always_ff @(posedge aclk) begin
        // A3.1.2: VALIDs LOW during reset and in the first cycle after it.
        if (!run) begin
            `AXI4L_CHK_M(!awvalid)
            `AXI4L_CHK_M(!wvalid)
            `AXI4L_CHK_M(!arvalid)
            `AXI4L_CHK_S(!bvalid)
            `AXI4L_CHK_S(!rvalid)
        end
        if (run) begin
            // A3.2.1: once VALID is HIGH it stays HIGH, with the payload
            // unchanged, until the handshake.
            if (past_awvalid && !past_awready) `AXI4L_CHK_M(awvalid && aw_pl == past_aw_pl)
            if (past_wvalid  && !past_wready)  `AXI4L_CHK_M(wvalid  && w_pl  == past_w_pl)
            if (past_arvalid && !past_arready) `AXI4L_CHK_M(arvalid && ar_pl == past_ar_pl)
            if (past_bvalid  && !past_bready)  `AXI4L_CHK_S(bvalid  && b_pl  == past_b_pl)
            if (past_rvalid  && !past_rready)  `AXI4L_CHK_S(rvalid  && r_pl  == past_r_pl)

            // Checker capacity (MAX_OUT).
            if (awvalid) `AXI4L_CHK_M(aw_n < CW'(N))
            if (wvalid)  `AXI4L_CHK_M(w_n  < CW'(N))
            if (arvalid) `AXI4L_CHK_M(ar_n < CW'(N))

            // A3.3.1: B only for a write whose AW and W have both been accepted.
            (* fw_fact = "b_after_write", fw_channels = "aw,w,b", fw_spec = "A3.3.1" *)
            if (bvalid) `AXI4L_CHK_S(aw_n != '0 && w_n != '0)
            // A3.3.1: R only for an accepted read that has no R yet.
            (* fw_fact = "r_after_read", fw_channels = "ar,r", fw_spec = "A3.3.1" *)
            if (rvalid) `AXI4L_CHK_S(ar_n != '0)
            // B1.1.1: no exclusive access in AXI4-Lite, so never an EXOKAY response.
            (* fw_fact = "no_exokay", fw_channels = "b,r", fw_spec = "B1.1.1" *)
            if (bvalid) `AXI4L_CHK_S(bresp != AXI4L_RESP_EXOKAY)
            (* fw_fact = "no_exokay" *)
            if (rvalid) `AXI4L_CHK_S(rresp != AXI4L_RESP_EXOKAY)
        end
`ifndef FORMAL
        // No X on the controls out of reset, nor on a payload while VALID.
        if (run) begin
            `AXI4L_CHK_M(!$isunknown({awvalid, wvalid, arvalid, bready, rready}))
            `AXI4L_CHK_S(!$isunknown({bvalid, rvalid, awready, wready, arready}))
            if (awvalid) `AXI4L_CHK_M(!$isunknown(aw_pl))
            if (wvalid)  `AXI4L_CHK_M(!$isunknown(w_pl))
            if (arvalid) `AXI4L_CHK_M(!$isunknown(ar_pl))
            if (bvalid)  `AXI4L_CHK_S(!$isunknown(b_pl))
            if (rvalid)  `AXI4L_CHK_S(!$isunknown(r_pl))
        end
`endif
    end

`undef AXI4L_CHK_M
`undef AXI4L_CHK_S
endmodule

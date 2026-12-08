// Passive AXI4-Stream interface checker, pins only. IHI0051A 2.2, 2.4.3,
// 3.1.5, with the reset rule of IHI0022H A3.1.2. The same structure as
// axi4_checker: synthesizable immediate assertions on registered history, for
// sim and formal (through sv2v).
//
// Each rule binds one side of the interface. ASSUME_TX / ASSUME_RX turn that
// side's rules into assumptions, for a formal harness whose inputs on that
// side are free.
//
// Absent signals (P widths 0, HAS_x 0) are still ports, one bit wide where
// the width is 0; tie them off as the spec defaults (3.1.5): TREADY high,
// TKEEP all ones, TSTRB equal to TKEEP, the others 0.
module axi4s_checker
    import fw_proto_axi4s_defs_pkg::*;
#(
    parameter axi4s_param_t P         = AXI4S_PARAM_DEFAULT,
    parameter bit          ASSUME_TX  = 1'b0,
    parameter bit          ASSUME_RX  = 1'b0,
    // Simulation only: a failed rule counts in n_err_m / n_err_s (read by
    // hierarchical name) instead of asserting. For tests that plant faults.
    parameter bit          COUNT_ONLY = 1'b0,
    localparam int unsigned DW_ = axi4s_w1(P.DATA_W),
    localparam int unsigned NB_ = axi4s_nb(P)
) (
    input logic                           aclk,
    input logic                           aresetn,
    input logic                           tvalid,
    input logic                           tready,
    input logic [DW_-1:0]                 tdata,
    input logic [NB_-1:0]                 tstrb,
    input logic [NB_-1:0]                 tkeep,
    input logic                           tlast,
    input logic [axi4s_w1(P.ID_W)-1:0]    tid,
    input logic [axi4s_w1(P.DEST_W)-1:0]  tdest,
    input logic [axi4s_w1(P.USER_W)-1:0]  tuser
);
    // A transmitter-side (M) and a receiver-side (S) rule, as in axi4_checker.
`ifdef FORMAL
`define AXI4S_CHK_M(c) begin if (ASSUME_TX) begin assume (c); end else begin assert (c); end end
`define AXI4S_CHK_S(c) begin if (ASSUME_RX) begin assume (c); end else begin assert (c); end end
`else
    // Failed rules seen with COUNT_ONLY (at most one count per side per cycle).
    /* verilator lint_off UNUSEDSIGNAL */
    int unsigned n_err_m, n_err_s;  // 2-state: 0 at start
    /* verilator lint_on UNUSEDSIGNAL */
`define AXI4S_CHK_M(c) begin if (ASSUME_TX) begin assume (c); end \
    else if (COUNT_ONLY) begin if (!(c)) n_err_m <= n_err_m + 1; end \
    else begin assert (c); end end
`define AXI4S_CHK_S(c) begin if (ASSUME_RX) begin assume (c); end \
    else if (COUNT_ONLY) begin if (!(c)) n_err_s <= n_err_s + 1; end \
    else begin assert (c); end end
`endif

    // ------------------------------------------------------------------
    // Payload, for the stability rule
    // ------------------------------------------------------------------
    wire [axi4s_t_bits(P)-1:0] t_pl = {tdata, tstrb, tkeep, tlast, tid, tdest, tuser};

    logic past_aresetn, past_tvalid, past_tready;
    logic [$bits(t_pl)-1:0] past_t_pl;

    always_ff @(posedge aclk) begin
        past_aresetn <= aresetn;
        past_tvalid  <= tvalid;  past_tready <= tready;  past_t_pl <= t_pl;
    end

    // ------------------------------------------------------------------
    // Rules
    // ------------------------------------------------------------------
    // In reset, or in the first cycle after it.
    wire run = past_aresetn && aresetn;

    always_ff @(posedge aclk) begin
        // A3.1.2 (IHI0051A 2.7.2): TVALID LOW during reset and in the first
        // cycle after it.
        if (!run) `AXI4S_CHK_M(!tvalid)
        if (run) begin
            // 2.2.1: once TVALID is HIGH it stays HIGH, with the payload
            // unchanged, until the handshake.
            if (past_tvalid && !past_tready) `AXI4S_CHK_M(tvalid && t_pl == past_t_pl)

            // 2.4.3: TSTRB HIGH only where TKEEP is HIGH (a byte with TKEEP
            // LOW is a null byte, never a data or position byte).
            (* fw_fact = "keep_strb", fw_channels = "t", fw_spec = "IHI0051A 2.4.3" *)
            if (tvalid && P.HAS_KEEP != 0 && P.HAS_STRB != 0) `AXI4S_CHK_M((tstrb & ~tkeep) == '0)
            // 3.1.5: TREADY may be absent; the receiver is then always ready.
            (* fw_fact = "ready_optional", fw_channels = "t", fw_spec = "IHI0051A 3.1.5", fw_fact_kind = "permission" *)
            if (P.HAS_READY == 0) `AXI4S_CHK_S(tready)
        end
`ifndef FORMAL
        // No X on the controls out of reset, nor on the payload while TVALID.
        if (run) begin
            `AXI4S_CHK_M(!$isunknown(tvalid))
            `AXI4S_CHK_S(!$isunknown(tready))
            if (tvalid) `AXI4S_CHK_M(!$isunknown(t_pl))
        end
`endif
    end

`undef AXI4S_CHK_M
`undef AXI4S_CHK_S
endmodule

// AXI4-Lite: the core specification, synthesizable part: the parameter set and
// the encodings. No classes, so it reads into any RTL flow (sv2v, Yosys). The
// classes (payload structs, port bundle) are in fw_proto_axi4l_core_pkg.
//
// AXI4-Lite is AXI4 without bursts, IDs, exclusive access, cache, QoS, region
// and user signals: every transaction is one transfer of the full data bus
// width (AMBA AXI Protocol Specification IHI0022 Issue H, B1.1).
package fw_proto_axi4l_defs_pkg;
    /* verilator lint_off UNUSEDPARAM */

    // ------------------------------------------------------------------
    // Parameters
    // ------------------------------------------------------------------
    typedef struct packed {
        int unsigned ADDR_W;     // AxADDR
        int unsigned DATA_W;     // xDATA: 32 or 64 (B1.1.1)
    } axi4l_param_t;

    localparam axi4l_param_t AXI4L_PARAM_DEFAULT = '{ADDR_W: 32, DATA_W: 32};

    // ------------------------------------------------------------------
    // Encodings
    // ------------------------------------------------------------------
    typedef enum logic [1:0] {                  // xRESP (A3.4.5); EXOKAY not in Lite (B1.1.1)
        AXI4L_RESP_OKAY   = 2'b00, AXI4L_RESP_EXOKAY = 2'b01,
        AXI4L_RESP_SLVERR = 2'b10, AXI4L_RESP_DECERR = 2'b11
    } axi4l_resp_e;

    // ------------------------------------------------------------------
    // Packed channel streams: one vector per beat, the channel's pins in
    // order, MSB first (the payload structs' packing):
    //   AW/AR {addr, prot}
    //   W     {data, strb}
    //   B     {resp}
    //   R     {data, resp}
    // ------------------------------------------------------------------
    function automatic int unsigned axi4l_ax_bits(axi4l_param_t p);
        return p.ADDR_W + 3;
    endfunction

    function automatic int unsigned axi4l_wd_bits(axi4l_param_t p);
        return p.DATA_W + p.DATA_W / 8;
    endfunction

    function automatic int unsigned axi4l_r_bits(axi4l_param_t p);
        return p.DATA_W + 2;
    endfunction
    /* verilator lint_on UNUSEDPARAM */
endpackage

// AXI4-Stream: the core specification, synthesizable part: the parameter set
// and the packed stream width. No classes, so it reads into any RTL flow (sv2v,
// Yosys). The classes (payload struct, port bundle) are in fw_proto_axi4s_core_pkg.
//
// AXI4-Stream is one valid/ready channel, transmitter to receiver, with no
// address phase (AMBA 4 AXI4-Stream Protocol Specification IHI0051A). Every
// signal but TVALID is optional (2.1, 3.1.5).
package fw_proto_axi4s_defs_pkg;
    /* verilator lint_off UNUSEDPARAM */

    // ------------------------------------------------------------------
    // Parameters. A width of 0, or HAS_x = 0, means the signal is absent.
    // ------------------------------------------------------------------
    typedef struct packed {
        int unsigned DATA_W;     // TDATA: a whole number of bytes, 0 = absent
        int unsigned ID_W;       // TID
        int unsigned DEST_W;     // TDEST
        int unsigned USER_W;     // TUSER
        int unsigned HAS_KEEP;   // TKEEP present (0/1); absent: all bytes kept
        int unsigned HAS_STRB;   // TSTRB present (0/1); absent: equal to TKEEP
        int unsigned HAS_LAST;   // TLAST present (0/1)
        int unsigned HAS_READY;  // TREADY present (0/1); absent: always ready
    } axi4s_param_t;

    localparam axi4s_param_t AXI4S_PARAM_DEFAULT = '{
        DATA_W: 32, ID_W: 0, DEST_W: 0, USER_W: 0,
        HAS_KEEP: 1, HAS_STRB: 0, HAS_LAST: 1, HAS_READY: 1
    };

    // Width of a field that may be absent: an absent field is held as one bit.
    function automatic int unsigned axi4s_w1(int unsigned w);
        return (w > 0) ? w : 1;
    endfunction

    // TSTRB/TKEEP width: one bit per TDATA byte.
    function automatic int unsigned axi4s_nb(axi4s_param_t p);
        return axi4s_w1(p.DATA_W / 8);
    endfunction

    // ------------------------------------------------------------------
    // Packed stream: one vector per transfer, the pins in order, MSB first
    // (the payload struct's packing), absent fields held as one bit:
    //   T {data, strb, keep, last, id, dest, user}
    // ------------------------------------------------------------------
    function automatic int unsigned axi4s_t_bits(axi4s_param_t p);
        return axi4s_w1(p.DATA_W) + 2 * axi4s_nb(p) + 1
               + axi4s_w1(p.ID_W) + axi4s_w1(p.DEST_W) + axi4s_w1(p.USER_W);
    endfunction
    /* verilator lint_on UNUSEDPARAM */
endpackage

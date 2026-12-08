// ------------------------------------------------------------------
// The port bundle: one channel, transmitter to receiver (the AXI4-Stream
// roles, IHI0051A 1.2). TREADY may be absent (HAS_READY = 0): the checker's
// ready_optional fact. Clock and reset are not here (as axi4_bundle).
// ------------------------------------------------------------------
(* fw_proto_bundle = "axi4s", fw_roles = "transmitter,receiver", fw_defs_pkg = "fw_proto_axi4s_defs_pkg" *)
class axi4s_bundle #(axi4s_param_t P = AXI4S_PARAM_DEFAULT);
    // Not `t` (as axi4_bundle): the channel is named t.
    typedef axi4s_types #(P) ty;
    (* fw_fwd *) fw_rv_ch #(ty::t_t) t;
endclass

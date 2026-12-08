// ------------------------------------------------------------------
// The port bundle: channels, their direction relative to the manager,
// and their handshake family. Clock and reset are not here (as axi4_bundle).
// ------------------------------------------------------------------
(* fw_proto_bundle = "axi4l", fw_roles = "mgr,sub", fw_defs_pkg = "fw_proto_axi4l_defs_pkg" *)
class axi4l_bundle #(axi4l_param_t P = AXI4L_PARAM_DEFAULT);
    typedef axi4l_types #(P) t;
    (* fw_fwd *) fw_rv_ch #(t::aw_t) aw;
    (* fw_fwd *) fw_rv_ch #(t::w_t)  w;
    (* fw_rev *) fw_rv_ch #(t::b_t)  b;
    (* fw_fwd *) fw_rv_ch #(t::ar_t) ar;
    (* fw_rev *) fw_rv_ch #(t::r_t)  r;
endclass

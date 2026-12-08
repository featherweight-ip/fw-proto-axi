// ------------------------------------------------------------------
// The transfer payload, sized by P. Member names are the AMBA names without
// the T prefix; the bundle's channel name supplies it.
// ------------------------------------------------------------------
class axi4s_types #(axi4s_param_t P = AXI4S_PARAM_DEFAULT);
    typedef struct packed {
        (* fw_opt = "DATA_W" *)   logic [axi4s_w1(P.DATA_W)-1:0] data;
        (* fw_opt = "HAS_STRB" *) logic [axi4s_nb(P)-1:0]        strb;
        (* fw_opt = "HAS_KEEP" *) logic [axi4s_nb(P)-1:0]        keep;
        (* fw_opt = "HAS_LAST" *) logic                          last;
        (* fw_opt = "ID_W" *)     logic [axi4s_w1(P.ID_W)-1:0]   id;
        (* fw_opt = "DEST_W" *)   logic [axi4s_w1(P.DEST_W)-1:0] dest;
        (* fw_opt = "USER_W" *)   logic [axi4s_w1(P.USER_W)-1:0] user;
    } t_t;
    typedef logic [axi4s_w1(P.DATA_W)-1:0] data_t;
    typedef logic [axi4s_nb(P)-1:0]        strb_t;
endclass

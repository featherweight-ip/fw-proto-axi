// ------------------------------------------------------------------
// Channel payloads, sized by P. Member names are the AMBA names without
// the channel prefix; the bundle's channel name supplies the prefix.
// ------------------------------------------------------------------
class axi4l_types #(axi4l_param_t P = AXI4L_PARAM_DEFAULT);
    typedef struct packed {
        logic [P.ADDR_W-1:0]       addr;
        logic [2:0]                prot;
    } aw_t;
    typedef struct packed {
        logic [P.ADDR_W-1:0]       addr;
        logic [2:0]                prot;
    } ar_t;
    typedef struct packed {
        logic [P.DATA_W-1:0]       data;
        logic [P.DATA_W/8-1:0]     strb;
    } w_t;
    typedef struct packed {
        axi4l_resp_e               resp;
    } b_t;
    typedef struct packed {
        logic [P.DATA_W-1:0]       data;
        axi4l_resp_e               resp;
    } r_t;
    typedef logic [P.ADDR_W-1:0]   addr_t;
    typedef logic [P.DATA_W-1:0]   data_t;
    typedef logic [P.DATA_W/8-1:0] strb_t;
endclass

// verilog-axi axi_register behind the AXI4 class API (K7c): three registers
// side by side, one per register type, so one image covers all three.
//
//   reg_top
//   +-- dut : reg_api                 (class: three axi4_sub_sockets, three axi4_mgr_sockets)
//   |   +-- core : reg_sys            (RTL structural: emitted as module reg_sys)
//   |   |   +-- r0, r1, r2 : reg_rtl  (extern: axi_register, every channel's
//   |   |                              *_REG_TYPE = 0 bypass, 1 simple, 2 skid)
//   |   +-- s<i>_abs, m<i>_abs        abstractors
//   +-- tb0, tb1, tb2 : reg_tb        (managers, on dut.s<i>)
//   +-- mem0, mem1, mem2 : ip_axi_mem (memories, on dut.m<i>)
`include "fw_hdl_macros.svh"

package axi_register_ip_pkg;
    import fw_hdl_pkg::*;
    import fw_proto_pkg::*;
    import fw_proto_axi4_defs_pkg::*;
    import fw_proto_axi4_core_pkg::*;
    import fw_proto_axi4_core_pkg_woven::*;
    import fw_proto_axi4_behav_pkg::*;
    import ip_axi_tb_pkg::*;

    // axi_register's pins: QOS and REGION on both sides, the same widths.
    localparam axi4_param_t P = '{ADDR_W: 16, DATA_W: 32, ID_W: 4,
                                  AWUSER_W: 0, WUSER_W: 0, BUSER_W: 0, ARUSER_W: 0, RUSER_W: 0,
                                  HAS_QOS: 1, HAS_REGION: 1};

    `include "reg_rtl.svh"

    `include "reg_sys.svh"

    `include "reg_api.svh"
    typedef fw_proto_reg #(reg_api, "reg_api") reg_api_reg;

    `include "reg_tb.svh"

    `include "reg_top.svh"
endpackage

// Pass 2: runs the emitted reg_top_sim (three axi_registers, one per register
// type, six transactors, the run-time class tree) and checks it.
`include "ip_axi_pin_chk.svh"
module axi_register_tb;
    import fw_proto_pkg::*;
    import axi_register_ip_pkg::*;
    import ip_axi_tb_pkg::*;
    import reg_top_shells_pkg::*;

    logic clock = 1'b0;
    logic reset = 1'b1;
    always #5ns clock = ~clock;

    reg_top_sim u_sim (.clock(clock), .reset(reset));

    // The kit's pin checker on both ports of each register (K7).
    bit plant_chk = 1'b0;
    initial plant_chk = $test$plusargs("plant_chk");
`define REG_CHK(I) \
    `IP_AXI_PIN_CHK(u_chk_s``I, P, u_sim.dut_core_s``I``_, u_sim.dut_core_s``I``_awqos, u_sim.dut_core_s``I``_arqos, \
                    u_sim.dut_core_s``I``_awregion, u_sim.dut_core_s``I``_arregion); \
    `IP_AXI_PIN_CHK(u_chk_m``I, P, u_sim.dut_core_m``I``_, u_sim.dut_core_m``I``_awqos, u_sim.dut_core_m``I``_arqos, \
                    u_sim.dut_core_m``I``_awregion, u_sim.dut_core_m``I``_arregion)
    `REG_CHK(0);
    `REG_CHK(1);
    `REG_CHK(2);

    // The AXI4 rules on the six abstractors, by path.
    ip_axi_rules #(P) rules = new;
    initial begin
        rules.at("dut.s0_abs");
        rules.at("dut.s1_abs");
        rules.at("dut.s2_abs");
        rules.at("dut.m0_abs");
        rules.at("dut.m1_abs");
        rules.at("dut.m2_abs");
    end

    initial begin
        automatic int errors = 0;
        automatic int chk[6];
        automatic reg_api_shell s;

        repeat (4) @(posedge clock);
        reset = 1'b0;
        while (u_sim.u_root.root == null || !u_sim.u_root.root.elaborated) @(posedge clock);
        if (!$cast(s, u_sim.u_root.root.dut)) begin
            $display("FAIL: dut is not reg_api_shell");
            errors++;
        end else if (s.core != null) begin
            $display("FAIL: the shell built the RTL's description");
            errors++;
        end

        // Polled: Verilator evaluates a wait() expression eagerly.
        while (!u_sim.u_root.root.tb0.done || !u_sim.u_root.root.tb1.done
               || !u_sim.u_root.root.tb2.done) @(posedge clock);
        errors += u_sim.u_root.root.tb0.n_errors + u_sim.u_root.root.tb1.n_errors
                + u_sim.u_root.root.tb2.n_errors;
        errors += u_sim.u_root.root.mem0.sub.n_errors + u_sim.u_root.root.mem1.sub.n_errors
                + u_sim.u_root.root.mem2.sub.n_errors;
        chk = '{u_chk_s0.n_err_m + u_chk_s0.n_err_s, u_chk_m0.n_err_m + u_chk_m0.n_err_s,
                u_chk_s1.n_err_m + u_chk_s1.n_err_s, u_chk_m1.n_err_m + u_chk_m1.n_err_s,
                u_chk_s2.n_err_m + u_chk_s2.n_err_s, u_chk_m2.n_err_m + u_chk_m2.n_err_s};
        $display("[axi_register] pin checker failures by REG_TYPE (s/m): 0 %0d/%0d 1 %0d/%0d 2 %0d/%0d",
                 chk[0], chk[1], chk[2], chk[3], chk[4], chk[5]);
        foreach (chk[i]) errors += chk[i];
        errors += rules.check("axi_register");
        $display("[axi_register] checks=%0d errors=%0d",
                 u_sim.u_root.root.tb0.n_checks + u_sim.u_root.root.tb1.n_checks
                 + u_sim.u_root.root.tb2.n_checks, errors);
        if (errors == 0) $display("[axi_register] PASS");
        else             $fatal(1, "[axi_register] FAIL (%0d errors)", errors);
        $finish;
    end

    initial begin
        #10ms;
        $display("[axi_register] stuck: tb0 idle %0b, tb1 idle %0b, tb2 idle %0b",
                 u_sim.u_root.root.tb0.mgr.idle(), u_sim.u_root.root.tb1.mgr.idle(),
                 u_sim.u_root.root.tb2.mgr.idle());
        $fatal(1, "[axi_register] TIMEOUT");
    end
endmodule

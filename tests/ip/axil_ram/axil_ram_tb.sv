// verilog-axi axil_ram under the kit's AXI4-Lite pin checker (K7c). No
// AXI4-Lite transactor exists, so this is a plain SV bench: a random Lite
// manager (independent AW/W timing, random BREADY/RREADY, a write and a read
// at once), a reference memory, and axi4l_checker (COUNT_ONLY) on the pins.
// Two RAMs: PIPELINE_OUTPUT 0 and 1.
//
// Known deviation: axil_ram raises BVALID in the cycle it accepts AW and W,
// and (PIPELINE_OUTPUT 0) RVALID in the cycle it accepts AR, so the response
// is up before the handshake it answers has completed (A3.3.1). The checker
// counts one sub-side failure in each such cycle; the bench counts those
// cycles itself (n_early) and requires the two counts to be equal.
//
// Teeth: +plant flips one bit of the reference (the bench must fail);
// +plant_chk hides RVALID from the checker (it must count failures).
module axil_ram_h #(parameter int PIPE = 0, parameter int unsigned N = 400) (
    input  logic clock,
    input  logic reset
);
    import fw_proto_axi4l_defs_pkg::*;
    localparam axi4l_param_t P = '{ADDR_W: 12, DATA_W: 32};
    localparam int AW = 12, DW = 32, SW = DW / 8;

    logic [AW-1:0] awaddr, araddr;
    logic [2:0]    awprot, arprot;
    logic          awvalid, awready, wvalid, wready, bvalid, bready;
    logic          arvalid, arready, rvalid, rready;
    logic [DW-1:0] wdata, rdata;
    logic [SW-1:0] wstrb;
    logic [1:0]    bresp, rresp;

    axil_ram #(.DATA_WIDTH(DW), .ADDR_WIDTH(AW), .PIPELINE_OUTPUT(PIPE)) dut (
        .clk(clock), .rst(reset),
        .s_axil_awaddr(awaddr), .s_axil_awprot(awprot), .s_axil_awvalid(awvalid), .s_axil_awready(awready),
        .s_axil_wdata(wdata), .s_axil_wstrb(wstrb), .s_axil_wvalid(wvalid), .s_axil_wready(wready),
        .s_axil_bresp(bresp), .s_axil_bvalid(bvalid), .s_axil_bready(bready),
        .s_axil_araddr(araddr), .s_axil_arprot(arprot), .s_axil_arvalid(arvalid), .s_axil_arready(arready),
        .s_axil_rdata(rdata), .s_axil_rresp(rresp), .s_axil_rvalid(rvalid), .s_axil_rready(rready));

    bit plant_chk;
    initial plant_chk = $test$plusargs("plant_chk");
    axi4l_checker #(.P(P), .MAX_OUT(8), .COUNT_ONLY(1'b1)) u_chk (
        .aclk(clock), .aresetn(!reset),
        .awvalid(awvalid), .awready(awready), .awaddr(awaddr), .awprot(awprot),
        .wvalid(wvalid), .wready(wready), .wdata(wdata), .wstrb(wstrb),
        .bvalid(bvalid), .bready(bready), .bresp(bresp),
        .arvalid(arvalid), .arready(arready), .araddr(araddr), .arprot(arprot),
        .rvalid(rvalid && !plant_chk), .rready(rready), .rdata(rdata), .rresp(rresp));

    // Cycles where axil_ram raises the response with the request handshake.
    int unsigned n_early = 0;
    always @(posedge clock)
        if (!reset && ((awvalid && awready) || (PIPE == 0 && arvalid && arready))) n_early++;

    // The reference: 64 words, so writes and reads hit the same words.
    logic [DW-1:0] ref_mem[64];
    int unsigned   n_errors = 0, n_checks = 0;
    bit            done = 0;

    function automatic logic [AW-1:0] word_addr(int unsigned w);
        return AW'(w * SW);
    endfunction

    task automatic gap(int unsigned max);
        repeat ($urandom_range(max)) @(posedge clock);
    endtask

    task automatic wr(int unsigned w, logic [DW-1:0] d, logic [SW-1:0] s);
        fork
            begin
                gap(3);
                awaddr <= word_addr(w); awprot <= 3'($urandom); awvalid <= 1'b1;
                do @(posedge clock); while (!awready);
                awvalid <= 1'b0; awaddr <= 'x;
            end
            begin
                gap(3);
                wdata <= d; wstrb <= s; wvalid <= 1'b1;
                do @(posedge clock); while (!wready);
                wvalid <= 1'b0; wdata <= 'x;
            end
        join
        forever begin
            bready <= ($urandom_range(3) != 0);
            @(posedge clock);
            if (bvalid && bready) break;
        end
        bready <= 1'b0;
        n_checks++;
        if (bresp != 2'b00) begin $display("FAIL: [axil_ram %0d] BRESP %0d", PIPE, bresp); n_errors++; end
        for (int l = 0; l < SW; l++) if (s[l]) ref_mem[w][8*l +: 8] = d[8*l +: 8];
    endtask

    task automatic rd(int unsigned w);
        logic [DW-1:0] exp = ref_mem[w];
        gap(3);
        araddr <= word_addr(w); arprot <= 3'($urandom); arvalid <= 1'b1;
        do @(posedge clock); while (!arready);
        arvalid <= 1'b0; araddr <= 'x;
        forever begin
            rready <= ($urandom_range(3) != 0);
            @(posedge clock);
            if (rvalid && rready) break;
        end
        rready <= 1'b0;
        n_checks++;
        if (rdata !== exp || rresp != 2'b00) begin
            $display("FAIL: [axil_ram %0d] word %0d read %h resp %0d, expected %h", PIPE, w, rdata, rresp, exp);
            n_errors++;
        end
    endtask

    initial begin
        awvalid = 0; wvalid = 0; bready = 0; arvalid = 0; rready = 0;
        while (reset) @(posedge clock);
        // Every word written once in full, so reads have a reference.
        for (int unsigned w = 0; w < 64; w++) wr(w, $urandom, '1);
        if ($test$plusargs("plant")) ref_mem[5][0] = ~ref_mem[5][0];
        // A write and a read of another word at once.
        repeat (N) begin
            int unsigned ww = $urandom_range(63), rw;
            do rw = $urandom_range(63); while (rw == ww);
            fork
                wr(ww, $urandom, SW'($urandom));
                rd(rw);
            join
        end
        for (int unsigned w = 0; w < 64; w++) rd(w);
        done = 1;
    end
endmodule

module axil_ram_tb;
    logic clock = 1'b0;
    logic reset = 1'b1;
    always #5ns clock = ~clock;

    axil_ram_h #(.PIPE(0)) h0 (.clock(clock), .reset(reset));
    axil_ram_h #(.PIPE(1)) h1 (.clock(clock), .reset(reset));

    initial begin
        automatic int errors;
        repeat (4) @(posedge clock);
        reset = 1'b0;
        while (!h0.done || !h1.done) @(posedge clock);
        $display("[axil_ram] pin checker failures (mgr/sub, early-response cycles): PIPELINE_OUTPUT=0 %0d/%0d, %0d; 1 %0d/%0d, %0d",
                 h0.u_chk.n_err_m, h0.u_chk.n_err_s, h0.n_early, h1.u_chk.n_err_m, h1.u_chk.n_err_s, h1.n_early);
        errors = h0.n_errors + h1.n_errors + h0.u_chk.n_err_m + h1.u_chk.n_err_m
               + (h0.u_chk.n_err_s != h0.n_early) + (h1.u_chk.n_err_s != h1.n_early);
        $display("[axil_ram] checks=%0d errors=%0d", h0.n_checks + h1.n_checks, errors);
        if (errors == 0) $display("[axil_ram] PASS");
        else             $fatal(1, "[axil_ram] FAIL (%0d errors)", errors);
        $finish;
    end

    initial begin
        #5ms;
        $fatal(1, "[axil_ram] TIMEOUT");
    end
endmodule

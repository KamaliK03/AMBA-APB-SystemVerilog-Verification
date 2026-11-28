// ============================================================================
// Module      : tb (top.sv)
// Description : Top-Level Testbench Harness for AMBA-APB Verification
//               Instantiates Clock/Reset Generators, APB Interface, DUT Slave,
//               Bound SVA Protocol Checker, and Layered Verification Test
// ============================================================================
`include "intf.sv"
`include "apb_slave.sv"
`include "test.sv"
`include "assertion.sv"

module tb;

    // System clock (100 MHz -> 10 ns period)
    logic PCLK;

    // Instantiate APB Interface
    apb_if #(
        .ADDR_WIDTH(5),
        .DATA_WIDTH(32)
    ) vif (
        .PCLK(PCLK)
    );

    // Verification testcase handle
    test t;

    // Instantiate AMBA-APB Slave DUT
    apb_slave #(
        .ADDR_WIDTH(5),
        .DATA_WIDTH(32),
        .MEM_DEPTH (24)
    ) dut (
        .PCLK   (PCLK),
        .PRESETn(vif.PRESETn),
        .PSEL   (vif.PSEL),
        .PENABLE(vif.PENABLE),
        .PWRITE (vif.PWRITE),
        .PADDR  (vif.PADDR),
        .PWDATA (vif.PWDATA),
        .PRDATA (vif.PRDATA),
        .PREADY (vif.PREADY),
        .PSLVERR(vif.PSLVERR)
    );

    // Bind SystemVerilog Protocol Assertions directly to DUT
    bind apb_slave apb_protocol_assertions #(
        .ADDR_WIDTH(5),
        .DATA_WIDTH(32),
        .MEM_DEPTH (24)
    ) apb_chk_inst (
        .PCLK   (PCLK),
        .PRESETn(PRESETn),
        .PSEL   (PSEL),
        .PENABLE(PENABLE),
        .PWRITE (PWRITE),
        .PADDR  (PADDR),
        .PWDATA (PWDATA),
        .PRDATA (PRDATA),
        .PREADY (PREADY),
        .PSLVERR(PSLVERR)
    );

    // Free-running clock generation
    initial begin
        PCLK = 1'b0;
        forever #5 PCLK = ~PCLK;
    end

    // Active-low asynchronous reset sequence
    initial begin
        vif.PRESETn = 1'b0;
        #22;
        vif.PRESETn = 1'b1;
    end

    // Launch verification environment and terminate cleanly upon completion
    initial begin
        t = new(vif);
        t.run();
        #20;
        $finish;
    end

endmodule


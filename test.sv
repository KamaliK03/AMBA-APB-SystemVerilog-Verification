// ============================================================================
// Class       : test
// Description : Top-Level Verification Testcase Wrapper for AMBA-APB
//               Executes the Multi-Phase Environment and Triggers Final
//               Scoreboard and Functional Coverage Reports
// ============================================================================
`include "environment.sv"

class test;

    env            e;
    virtual apb_if vif;

    function new(virtual apb_if vif);
        this.vif = vif;
        e        = new(vif);
    endfunction

    // Execute full verification lifecycle and print final metrics
    task run();
        $display("=========================================================");
        $display("   STARTING AMBA-APB SYSTEMVERILOG VERIFICATION TEST");
        $display("=========================================================");

        e.run();
        e.mon.report_cov();

        $display("[%0t ns] [TEST] Verification Sequence Finished Successfully.", $time);
    endtask

endclass


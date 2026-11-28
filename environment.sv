// ============================================================================
// Class       : env
// Description : Top-Level Verification Environment for AMBA-APB
//               Connects Generator, Driver, Monitor, and Scoreboard via
//               Parameterized Mailboxes and Manages End-of-Test Reporting
// ============================================================================
`include "apb_transaction.sv"
`include "generator.sv"
`include "driver.sv"
`include "monitor.sv"
`include "scoreboard.sv"

class env;

    // Verification sub-components
    generator  gen;
    driver     drv;
    monitor    mon;
    scoreboard scb;

    // Communication mailboxes
    mailbox #(apb_transaction) gen_drv_mbx;
    mailbox #(apb_transaction) mon_scb_mbx;

    // Virtual interface handle
    virtual apb_if vif;

    function new(virtual apb_if vif);
        this.vif = vif;

        gen_drv_mbx = new();
        mon_scb_mbx = new();

        gen = new(gen_drv_mbx);
        drv = new(vif, gen_drv_mbx);
        mon = new(vif, mon_scb_mbx);
        scb = new(mon_scb_mbx);
    endfunction

    // Pre-test reset synchronization
    task pre_test();
        wait (vif.PRESETn === 1'b1);
        repeat (2) @(posedge vif.PCLK);
    endtask

    // Main concurrent execution phase
    task test_run();
        fork
            gen.run();
            drv.run();
            mon.run();
            scb.run();
        join_none
    endtask

    // Post-test drain time and final verification reporting
    task post_test();
        // Level-sensitive wait prevents missing zero-delay generator completion
        wait (gen.generation_complete === 1'b1);
        wait (scb.total_checked == gen.total_generated);
        repeat (5) @(posedge vif.PCLK);
        scb.report();
    endtask

    // Complete environment lifecycle wrapper
    task run();
        pre_test();
        test_run();
        post_test();
    endtask

endclass


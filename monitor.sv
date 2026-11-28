// ============================================================================
// Class       : monitor
// Description : Passive AMBA-APB Bus Monitor & Coverage Trigger
//               Samples Completed Transfers (PSEL & PENABLE & PREADY)
//               Captures Data/PSLVERR Responses, Samples Functional Coverage,
//               and Forwards Deep-Copied Packets to the Scoreboard
// ============================================================================
`include "coverage.sv"

class monitor;

    virtual apb_if             vif;
    mailbox #(apb_transaction) mbx;
    coverage                   cov;
    int                        trans_sampled;

    function new(virtual apb_if vif, mailbox #(apb_transaction) mbx);
        this.vif           = vif;
        this.mbx           = mbx;
        this.cov           = new();
        this.trans_sampled = 0;
    endfunction

    // Main passive monitoring loop
    task run();
        apb_transaction tr;

        forever begin
            @(posedge vif.PCLK);

            // Sample strictly when out of reset and ACCESS handshake completes
            if (vif.PRESETn === 1'b1 && vif.PSEL === 1'b1 && vif.PENABLE === 1'b1 && vif.PREADY === 1'b1) begin
                tr         = new();
                tr.pwrite  = vif.PWRITE;
                tr.addr    = vif.PADDR;
                tr.pslverr = vif.PSLVERR;

                if (vif.PWRITE) begin
                    tr.data   = vif.PWDATA;
                    tr.prdata = 32'h0000_0000;
                end else begin
                    tr.data   = 32'h0000_0000;
                    tr.prdata = vif.PRDATA;
                end

                trans_sampled++;
                tr.display("MON");

                // Sample functional coverage and send independent copy to scoreboard
                cov.sample(tr);
                mbx.put(tr.copy());
            end
        end
    endtask

    // Forward coverage report call
    function void report_cov();
        cov.report_coverage();
    endfunction

endclass


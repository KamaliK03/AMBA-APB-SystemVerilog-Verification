// ============================================================================
// Class       : driver
// Description : AMBA-APB Bus Functional Model (BFM) Driver
//               Translates Transaction Packets into Pin-Level SETUP and ACCESS
//               Phases with Reset Safety and Zero-Race Handshaking
// ============================================================================
class driver;

    virtual apb_if             vif;
    mailbox #(apb_transaction) mbx;
    int                        trans_driven;

    function new(virtual apb_if vif, mailbox #(apb_transaction) mbx);
        this.vif          = vif;
        this.mbx          = mbx;
        this.trans_driven = 0;
    endfunction

    // Reset all APB master outputs to safe IDLE defaults
    task reset_bus();
        vif.PSEL    <= 1'b0;
        vif.PENABLE <= 1'b0;
        vif.PWRITE  <= 1'b0;
        vif.PADDR   <= '0;
        vif.PWDATA  <= '0;
    endtask

    // Drive a single AMBA-APB transfer (SETUP -> ACCESS -> IDLE)
    task drive_transfer(apb_transaction tr);
        // Wait until active-low reset is de-asserted
        wait (vif.PRESETn === 1'b1);

        // 1. SETUP Phase (1 clock cycle: PSEL=1, PENABLE=0)
        @(posedge vif.PCLK);
        vif.PSEL    <= 1'b1;
        vif.PENABLE <= 1'b0;
        vif.PWRITE  <= tr.pwrite;
        vif.PADDR   <= tr.addr;
        vif.PWDATA  <= tr.pwrite ? tr.data : 32'h0000_0000;

        // 2. ACCESS Phase (PSEL=1, PENABLE=1 until PREADY is sampled high)
        @(posedge vif.PCLK);
        vif.PENABLE <= 1'b1;

        do begin
            @(posedge vif.PCLK);
        end while (vif.PREADY !== 1'b1 && vif.PRESETn === 1'b1);

        // 3. Return to IDLE Phase
        vif.PSEL    <= 1'b0;
        vif.PENABLE <= 1'b0;
        vif.PWRITE  <= 1'b0;
        vif.PWDATA  <= 32'h0000_0000;

        trans_driven++;
    endtask

    // Main driver execution loop
    task run();
        apb_transaction tr;
        reset_bus();

        forever begin
            mbx.get(tr);
            drive_transfer(tr);
        end
    endtask

endclass


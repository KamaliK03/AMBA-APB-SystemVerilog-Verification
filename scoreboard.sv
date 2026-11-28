// ============================================================================
// Class       : scoreboard
// Description : Self-Checking Reference Model & Scoreboard for AMBA-APB
//               Maintains Mirror Memory for Valid Space (0-23), Validates
//               Read Data Integrity, and Verifies PSLVERR on Out-of-Bounds
//               Accesses (24-31)
// ============================================================================
class scoreboard;

    mailbox #(apb_transaction) mbx;

    localparam int MEM_DEPTH = 24;
    bit [31:0] ref_mem [0:MEM_DEPTH-1];

    int total_checked;
    int write_count;
    int pass_count;
    int fail_count;

    function new(mailbox #(apb_transaction) mbx);
        this.mbx           = mbx;
        this.total_checked = 0;
        this.write_count   = 0;
        this.pass_count    = 0;
        this.fail_count    = 0;

        for (int i = 0; i < MEM_DEPTH; i++) begin
            ref_mem[i] = 32'h0000_0000;
        end
    endfunction

    // Main verification comparison loop
    task run();
        apb_transaction tr;

        forever begin
            mbx.get(tr);
            total_checked++;

            // ----------------------------------------------------------------
            // Case 1: Out-of-Bounds Address Access (Addr >= 24 -> Expect PSLVERR)
            // ----------------------------------------------------------------
            if (tr.addr >= MEM_DEPTH) begin
                if (tr.pwrite) begin
                    write_count++;
                    if (tr.pslverr === 1'b1) begin
                        $display("[%0t ns][SCB] PASS (ERR-WR) | Addr=%02d | PSLVERR asserted as expected",
                                 $time, tr.addr);
                        pass_count++;
                    end else begin
                        $error("[%0t ns][SCB] FAIL (ERR-WR) | Addr=%02d | Expected PSLVERR=1, Got=%0b",
                               $time, tr.addr, tr.pslverr);
                        fail_count++;
                    end
                end else begin
                    if (tr.pslverr === 1'b1 && tr.prdata === 32'hDEAD_BEEF) begin
                        $display("[%0t ns][SCB] PASS (ERR-RD) | Addr=%02d | PSLVERR=1 & RData=0x%08h",
                                 $time, tr.addr, tr.prdata);
                        pass_count++;
                    end else begin
                        $error("[%0t ns][SCB] FAIL (ERR-RD) | Addr=%02d | Expected PSLVERR=1 & 0xDEAD_BEEF, Got PSLVERR=%0b & 0x%08h",
                               $time, tr.addr, tr.pslverr, tr.prdata);
                        fail_count++;
                    end
                end
            end
            // ----------------------------------------------------------------
            // Case 2: Valid Address Space (Addr 0 to 23 -> Expect OKAY)
            // ----------------------------------------------------------------
            else begin
                if (tr.pwrite) begin
                    write_count++;
                    if (tr.pslverr === 1'b0) begin
                        ref_mem[tr.addr] = tr.data;
                        $display("[%0t ns][SCB] PASS (WRITE)  | Addr=%02d | Stored Data=0x%08h",
                                 $time, tr.addr, tr.data);
                        pass_count++;
                    end else begin
                        $error("[%0t ns][SCB] FAIL (WRITE)  | Addr=%02d | Unexpected PSLVERR=1 on valid write",
                               $time, tr.addr);
                        fail_count++;
                    end
                end else begin
                    if (tr.pslverr === 1'b0 && tr.prdata === ref_mem[tr.addr]) begin
                        $display("[%0t ns][SCB] PASS (READ)   | Addr=%02d | Expected=0x%08h | Got=0x%08h",
                                 $time, tr.addr, ref_mem[tr.addr], tr.prdata);
                        pass_count++;
                    end else begin
                        $error("[%0t ns][SCB] FAIL (READ)   | Addr=%02d | Expected=0x%08h (PSLVERR=0) | Got=0x%08h (PSLVERR=%0b)",
                               $time, tr.addr, ref_mem[tr.addr], tr.prdata, tr.pslverr);
                        fail_count++;
                    end
                end
            end
        end
    endtask

    // Final Scoreboard Summary Banner
    function void report();
        $display("=========================================================");
        $display("   AMBA-APB SCOREBOARD VERIFICATION SUMMARY");
        $display("   Total Transactions Checked : %0d", total_checked);
        $display("   Write Operations Processed : %0d", write_count);
        $display("   Checks Passed              : %0d", pass_count);
        $display("   Checks Failed              : %0d", fail_count);
        if (fail_count == 0) begin
            $display("   FINAL VERIFICATION STATUS  : ALL CHECKS PASSED");
        end else begin
            $display("   FINAL VERIFICATION STATUS  : VERIFICATION FAILED");
        end
        $display("=========================================================");
    endfunction

endclass


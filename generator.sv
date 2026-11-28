// ============================================================================
// Class       : generator
// Description : Multi-Phase Stimulus Generator for AMBA-APB Verification
//               Executes Full Address Sweep (Valid + Error Space), Directed
//               Boundary Corner Cases, and Constrained-Random Traffic
// ============================================================================
class generator;

    mailbox #(apb_transaction) mbx;

    int addr_space_size     = 32;
    int random_pkts         = 20;
    int total_generated     = 0;
    bit generation_complete = 0;

    function new(mailbox #(apb_transaction) mbx);
        this.mbx = mbx;
    endfunction

    // Helper task to randomize with inline constraints and send deep copy
    task send_directed(bit write_en, bit [4:0] target_addr, bit [31:0] fixed_data = 32'h0, bit use_fixed_data = 1'b0, string tag = "GEN");
        apb_transaction tr = new();

        if (use_fixed_data) begin
            if (!tr.randomize() with {
                pwrite == write_en;
                addr   == target_addr;
                data   == fixed_data;
            }) begin
                $fatal(1, "[GEN] Randomization failed for directed packet at addr %0d", target_addr);
            end
        end else begin
            if (!tr.randomize() with {
                pwrite == write_en;
                addr   == target_addr;
            }) begin
                $fatal(1, "[GEN] Randomization failed for address %0d", target_addr);
            end
        end

        total_generated++;
        tr.display(tag);
        mbx.put(tr.copy());
    endtask

    // Phase 1: Full 32-address write followed by read-back sweep (covers 0-23 valid & 24-31 error space)
    task write_read_sweep();
        $display("--- [GEN] Phase 1: Full 32-Address Write/Read Sweep ---");
        for (int i = 0; i < addr_space_size; i++) begin
            send_directed(1'b1, i[4:0], 32'h0, 1'b0, "GEN-SWEEP-WR");
        end

        for (int i = 0; i < addr_space_size; i++) begin
            send_directed(1'b0, i[4:0], 32'h0, 1'b0, "GEN-SWEEP-RD");
        end
    endtask

    // Phase 2: Directed boundary & walking-bit data corner cases
    task directed_corner_cases();
        $display("--- [GEN] Phase 2: Directed Boundary & Corner Cases ---");
        send_directed(1'b1, 5'd0,  32'h0000_0000, 1'b1, "GEN-CORNER-WR");
        send_directed(1'b0, 5'd0,  32'h0000_0000, 1'b0, "GEN-CORNER-RD");

        send_directed(1'b1, 5'd23, 32'hAAAA_5555, 1'b1, "GEN-CORNER-WR");
        send_directed(1'b0, 5'd23, 32'h0000_0000, 1'b0, "GEN-CORNER-RD");

        send_directed(1'b1, 5'd24, 32'hFFFF_FFFF, 1'b1, "GEN-ERR-WR");
        send_directed(1'b0, 5'd24, 32'h0000_0000, 1'b0, "GEN-ERR-RD");
    endtask

    // Phase 3: Constrained-random traffic using transaction class distributions
    task constrained_random_phase();
        apb_transaction tr;
        $display("--- [GEN] Phase 3: Constrained-Random Traffic (%0d packets) ---", random_pkts);
        for (int i = 0; i < random_pkts; i++) begin
            tr = new();
            if (!tr.randomize()) begin
                $fatal(1, "[GEN] Constrained-random generation failed on packet %0d", i);
            end
            total_generated++;
            tr.display("GEN-RAND");
            mbx.put(tr.copy());
        end
    endtask

    // Main generator execution flow
    task run();
        write_read_sweep();
        directed_corner_cases();
        constrained_random_phase();

        $display("--- [GEN] All %0d Stimulus Packets Generated ---", total_generated);
        generation_complete = 1'b1;
    endtask

endclass





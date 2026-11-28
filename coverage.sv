// ============================================================================
// Class       : coverage
// Description : Functional Coverage Collector for AMBA-APB Verification
//               Tracks Read/Write Modes, Valid/Boundary/Invalid Address Spaces,
//               Payload Distributions, PSLVERR Responses, and Cross-Coverage
// ============================================================================
class coverage;

    apb_transaction tr;

    covergroup apb_cg;
        option.per_instance = 1;
        option.name         = "apb_functional_cg";

        // 1. Transfer Direction (Write vs. Read)
        cp_pwrite : coverpoint tr.pwrite {
            bins WRITE = {1'b1};
            bins READ  = {1'b0};
        }

        // 2. Address Space Partitioning (Aligned with MEM_DEPTH = 24)
        cp_addr : coverpoint tr.addr {
            bins valid_low     = {[5'd0  : 5'd7]};
            bins valid_mid     = {[5'd8  : 5'd15]};
            bins valid_high    = {[5'd16 : 5'd22]};
            bins boundary_max  = {5'd23};           // Highest valid address
            bins invalid_range = {[5'd24 : 5'd31]}; // Out-of-bounds error space
        }

        // 3. Write Payload Distribution (Sampled primarily on writes)
        cp_wdata : coverpoint tr.data iff (tr.pwrite) {
            bins zero_val = {32'h0000_0000};
            bins low_val  = {[32'h0000_0001 : 32'h0000_0064]};
            bins mid_val  = {[32'h0000_0065 : 32'h0000_03E8]};
            bins high_val = {[32'h0000_03E9 : 32'hFFFF_FFFE]};
            bins max_val  = {32'hFFFF_FFFF};
        }

        // 4. Read Data Observation (Sampled on reads)
        cp_prdata : coverpoint tr.prdata iff (!tr.pwrite) {
            bins zero_rdata  = {32'h0000_0000};
            bins valid_rdata = {[32'h0000_0001 : 32'hFFFF_FFFF]} iff (!tr.pslverr);
            bins error_pat   = {32'hDEAD_BEEF} iff (tr.pslverr);
        }

        // 5. Slave Error Response Flag
        cp_pslverr : coverpoint tr.pslverr {
            bins OKAY  = {1'b0};
            bins ERROR = {1'b1};
        }

        // 6. Cross Coverage: Every Address Region exercised with Both Read & Write
        cx_rw_addr : cross cp_pwrite, cp_addr;

        // 7. Cross Coverage: Verify PSLVERR triggers strictly on invalid addresses
        cx_addr_err : cross cp_addr, cp_pslverr {
            ignore_bins valid_no_err   = binsof(cp_addr.valid_low)     && binsof(cp_pslverr.ERROR);
            ignore_bins mid_no_err     = binsof(cp_addr.valid_mid)     && binsof(cp_pslverr.ERROR);
            ignore_bins high_no_err    = binsof(cp_addr.valid_high)    && binsof(cp_pslverr.ERROR);
            ignore_bins bound_no_err   = binsof(cp_addr.boundary_max)  && binsof(cp_pslverr.ERROR);
            ignore_bins invalid_no_ok  = binsof(cp_addr.invalid_range) && binsof(cp_pslverr.OKAY);
        }

    endgroup

    function new();
        apb_cg = new();
    endfunction

    // Sample transaction metrics
    function void sample(apb_transaction t);
        this.tr = t;
        apb_cg.sample();
    endfunction

    // Print functional coverage percentage summary
    function void report_coverage();
        $display("=========================================================");
        $display("   FUNCTIONAL COVERAGE SUMMARY");
        $display("   Overall APB Coverage : %0.2f %%", apb_cg.get_inst_coverage());
        $display("=========================================================");
    endfunction

endclass


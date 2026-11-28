// ============================================================================
// Class       : apb_transaction
// Description : Constrained-Random Transaction Packet for AMBA-APB Verification
//               Includes Valid/Invalid Address Targeting and Deep-Copy Utility
// ============================================================================
class apb_transaction;

    // Randomized stimulus fields
    rand bit        pwrite;
    rand bit [4:0]  addr;
    rand bit [31:0] data;

    // Sampled response fields (populated by monitor)
    bit [31:0]      prdata;
    bit             pslverr;

    // Weighted payload distribution (zero, small, medium, and full-range values)
    constraint data_dist_c {
        soft data dist {
            32'h0000_0000                  :/ 5,
            [32'h0000_0001:32'h0000_0064] :/ 25,
            [32'h0000_0065:32'h0000_03E8] :/ 30,
            [32'h0000_03E9:32'hFFFF_FFFF] :/ 40
        };
    }

    // Target 80% valid memory space (0-23) and 20% error-injection space (24-31)
    constraint addr_dist_c {
        soft addr dist {
            [5'd0  : 5'd23] :/ 80,
            [5'd24 : 5'd31] :/ 20
        };
    }

    // Balanced read/write traffic distribution
    constraint rw_dist_c {
        soft pwrite dist {
            1'b1 :/ 50,
            1'b0 :/ 50
        };
    }

    // Deep-copy method to prevent mailbox handle aliasing
    function apb_transaction copy();
        apb_transaction tr = new();
        tr.pwrite  = this.pwrite;
        tr.addr    = this.addr;
        tr.data    = this.data;
        tr.prdata  = this.prdata;
        tr.pslverr = this.pslverr;
        return tr;
    endfunction

    // Formatted transaction logger
    function void display(string tag = "TRANS");
        if (pwrite) begin
            $display("[%0t ns][%s] WRITE | Addr: %02d (0x%02h) | WData: 0x%08h | PSLVERR: %0b",
                     $time, tag, addr, addr, data, pslverr);
        end else begin
            $display("[%0t ns][%s] READ  | Addr: %02d (0x%02h) | RData: 0x%08h | PSLVERR: %0b",
                     $time, tag, addr, addr, prdata, pslverr);
        end
    endfunction

endclass


// ============================================================================
// Module      : apb_protocol_assertions
// Description : SystemVerilog Assertions (SVA) Suite for AMBA-APB v2.0
//               Verifies Phase Transitions, Bus Stability, X-Propagation,
//               and PSLVERR Boundary Compliance
// ============================================================================
module apb_protocol_assertions #(
    parameter int ADDR_WIDTH = 5,
    parameter int DATA_WIDTH = 32,
    parameter int MEM_DEPTH  = 24
) (
    input logic                  PCLK,
    input logic                  PRESETn,
    input logic                  PSEL,
    input logic                  PENABLE,
    input logic                  PWRITE,
    input logic [ADDR_WIDTH-1:0] PADDR,
    input logic [DATA_WIDTH-1:0] PWDATA,
    input logic [DATA_WIDTH-1:0] PRDATA,
    input logic                  PREADY,
    input logic                  PSLVERR
);

    // ------------------------------------------------------------------------
    // 1. Phase Transition: SETUP (PSEL & !PENABLE) must move to ACCESS
    // ------------------------------------------------------------------------
    property p_setup_to_access;
        @(posedge PCLK) disable iff (!PRESETn)
        (PSEL && !PENABLE) |=> (PSEL && PENABLE);
    endproperty

    assert property (p_setup_to_access)
        else $error("[%0t ns] SVA FAIL: SETUP phase did not transition to ACCESS", $time);
    cover property (p_setup_to_access);

    // ------------------------------------------------------------------------
    // 2. Enable Qualification: PENABLE must never be asserted without PSEL
    // ------------------------------------------------------------------------
    property p_penable_requires_psel;
        @(posedge PCLK) disable iff (!PRESETn)
        PENABLE |-> PSEL;
    endproperty

    assert property (p_penable_requires_psel)
        else $error("[%0t ns] SVA FAIL: PENABLE asserted while PSEL is low", $time);

    // ------------------------------------------------------------------------
    // 3. Control & Address Stability: PADDR and PWRITE must stay stable
    //    from SETUP through the end of the ACCESS phase
    // ------------------------------------------------------------------------
    property p_ctrl_stable_in_transfer;
        @(posedge PCLK) disable iff (!PRESETn)
        (PSEL && !PENABLE) |=> ($stable(PADDR) && $stable(PWRITE));
    endproperty

    assert property (p_ctrl_stable_in_transfer)
        else $error("[%0t ns] SVA FAIL: PADDR or PWRITE changed during active transfer", $time);

    // ------------------------------------------------------------------------
    // 4. Write Data Stability: PWDATA must remain stable during write transfer
    // ------------------------------------------------------------------------
    property p_wdata_stable_in_write;
        @(posedge PCLK) disable iff (!PRESETn)
        (PSEL && !PENABLE && PWRITE) |=> $stable(PWDATA);
    endproperty

    assert property (p_wdata_stable_in_write)
        else $error("[%0t ns] SVA FAIL: PWDATA changed during active write transfer", $time);

    // ------------------------------------------------------------------------
    // 5. PREADY Timing: PREADY must only assert after an active ACCESS cycle
    //    and de-assert on the following cycle for zero-wait-state completion
    // ------------------------------------------------------------------------
    property p_ready_after_access;
        @(posedge PCLK) disable iff (!PRESETn)
        PREADY |-> $past(PSEL && PENABLE);
    endproperty

    assert property (p_ready_after_access)
        else $error("[%0t ns] SVA FAIL: PREADY asserted without prior ACCESS phase", $time);

    property p_ready_single_cycle;
        @(posedge PCLK) disable iff (!PRESETn)
        PREADY |=> !PREADY;
    endproperty

    assert property (p_ready_single_cycle)
        else $error("[%0t ns] SVA FAIL: PREADY remained high for multiple cycles", $time);

    // ------------------------------------------------------------------------
    // 6. PSLVERR Qualification: Error flag must only assert alongside PREADY
    //    and must assert on the completion handshake of out-of-range accesses
    // ------------------------------------------------------------------------
    property p_pslverr_qualified;
        @(posedge PCLK) disable iff (!PRESETn)
        PSLVERR |-> PREADY;
    endproperty

    assert property (p_pslverr_qualified)
        else $error("[%0t ns] SVA FAIL: PSLVERR asserted without PREADY", $time);

    property p_pslverr_on_invalid_addr;
        @(posedge PCLK) disable iff (!PRESETn)
        (PSEL && PENABLE && PREADY && (PADDR >= MEM_DEPTH)) |-> PSLVERR;
    endproperty

    assert property (p_pslverr_on_invalid_addr)
        else $error("[%0t ns] SVA FAIL: Out-of-range address did not trigger PSLVERR", $time);
    cover property (p_pslverr_on_invalid_addr);

    // ------------------------------------------------------------------------
    // 7. X/Z Unknown Value Checks on Active Control Bus & Read Data
    // ------------------------------------------------------------------------
    property p_no_unknown_ctrl;
        @(posedge PCLK) disable iff (!PRESETn)
        (PSEL === 1'b1) |-> !$isunknown({PENABLE, PWRITE, PADDR});
    endproperty

    assert property (p_no_unknown_ctrl)
        else $error("[%0t ns] SVA FAIL: Unknown (X/Z) detected on APB control bus", $time);

    property p_valid_read_data;
        @(posedge PCLK) disable iff (!PRESETn)
        (PREADY && !$past(PWRITE)) |-> !$isunknown(PRDATA);
    endproperty

    assert property (p_valid_read_data)
        else $error("[%0t ns] SVA FAIL: Unknown (X/Z) detected on PRDATA during read", $time);

endmodule





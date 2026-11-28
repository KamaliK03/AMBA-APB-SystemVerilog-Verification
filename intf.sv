// ============================================================================
// Interface   : apb_if
// Description : SystemVerilog Interface for AMBA-APB v2.0 Bus Protocol
//               Includes Parameterized Bus Widths and Directional Modports
// ============================================================================
interface apb_if #(
    parameter int ADDR_WIDTH = 5,
    parameter int DATA_WIDTH = 32
) (
    input logic PCLK
);

    // Reset and Control Signals
    logic                  PRESETn;
    logic                  PSEL;
    logic                  PENABLE;
    logic                  PWRITE;

    // Address and Data Buses
    logic [ADDR_WIDTH-1:0] PADDR;
    logic [DATA_WIDTH-1:0] PWDATA;
    logic [DATA_WIDTH-1:0] PRDATA;

    // Slave Response Signals
    logic                  PREADY;
    logic                  PSLVERR;

    // Master (Driver) Modport
    modport master_mp (
        input  PCLK, PRESETn, PRDATA, PREADY, PSLVERR,
        output PSEL, PENABLE, PWRITE, PADDR, PWDATA
    );

    // Slave (DUT) Modport
    modport slave_mp (
        input  PCLK, PRESETn, PSEL, PENABLE, PWRITE, PADDR, PWDATA,
        output PRDATA, PREADY, PSLVERR
    );

    // Passive Monitor Modport
    modport monitor_mp (
        input  PCLK, PRESETn, PSEL, PENABLE, PWRITE, PADDR, PWDATA, PRDATA, PREADY, PSLVERR
    );

endinterface


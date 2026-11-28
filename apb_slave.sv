// ============================================================================
// Module      : apb_slave
// Description : AMBA-APB v2.0 Compliant Slave with Address Range Validation
//               and Back-to-Back Transfer Support
// ============================================================================
module apb_slave #(
    parameter int ADDR_WIDTH = 5,
    parameter int DATA_WIDTH = 32,
    parameter int MEM_DEPTH  = 24   // Valid addresses: 0 to 23; 24 to 31 trigger PSLVERR
) (
    input  logic                  PCLK,
    input  logic                  PRESETn,
    input  logic                  PSEL,
    input  logic                  PENABLE,
    input  logic                  PWRITE,
    input  logic [ADDR_WIDTH-1:0] PADDR,
    input  logic [DATA_WIDTH-1:0] PWDATA,
    output logic                  PREADY,
    output logic                  PSLVERR,
    output logic [DATA_WIDTH-1:0] PRDATA
);

    // Strongly-typed APB FSM states
    typedef enum logic [1:0] {
        ST_IDLE   = 2'b00,
        ST_SETUP  = 2'b01,
        ST_ACCESS = 2'b10
    } apb_state_t;

    apb_state_t current_state;

    // Internal slave register array
    logic [DATA_WIDTH-1:0] slave_mem [0:MEM_DEPTH-1];
    logic                  addr_invalid;

    // Address boundary check
    assign addr_invalid = (PADDR >= MEM_DEPTH);

    // Sequential APB Protocol FSM & Datapath
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            current_state <= ST_IDLE;
            PREADY        <= 1'b0;
            PSLVERR       <= 1'b0;
            PRDATA        <= '0;

            for (int idx = 0; idx < MEM_DEPTH; idx++) begin
                slave_mem[idx] <= '0;
            end
        end else begin
            case (current_state)
                ST_IDLE: begin
                    PREADY  <= 1'b0;
                    PSLVERR <= 1'b0;

                    if (PSEL && !PENABLE) begin
                        current_state <= ST_SETUP;
                    end
                end

                ST_SETUP: begin
                    PREADY  <= 1'b0;
                    PSLVERR <= 1'b0;

                    if (PSEL && PENABLE) begin
                        current_state <= ST_ACCESS;
                    end else if (!PSEL) begin
                        current_state <= ST_IDLE;
                    end
                end

                ST_ACCESS: begin
                    PREADY <= 1'b1;

                    if (addr_invalid) begin
                        PSLVERR <= 1'b1;
                        if (!PWRITE) begin
                            PRDATA <= 32'hDEAD_BEEF; // Distinct error pattern on invalid read
                        end
                    end else begin
                        PSLVERR <= 1'b0;
                        if (PWRITE) begin
                            slave_mem[PADDR] <= PWDATA;
                        end else begin
                            PRDATA <= slave_mem[PADDR];
                        end
                    end

                    // Support back-to-back transfers or return to IDLE
                    if (PSEL && !PENABLE) begin
                        current_state <= ST_SETUP;
                    end else begin
                        current_state <= ST_IDLE;
                    end
                end

                default: begin
                    current_state <= ST_IDLE;
                    PREADY        <= 1'b0;
                    PSLVERR       <= 1'b0;
                end
            endcase
        end
    end

endmodule


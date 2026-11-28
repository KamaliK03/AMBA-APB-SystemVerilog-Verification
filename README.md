# AMBA-APB-SystemVerilog-Verification
# AMBA-APB v2.0 Protocol Design & Layered SystemVerilog Verification

A synthesizable Register-Transfer Level (RTL) implementation of an **AMBA-APB (Advanced Peripheral Bus) v2.0 Slave** paired with a class-based **SystemVerilog Verification Environment**, **SystemVerilog Assertions (SVA)**, and **Functional Coverage**, validated in **Mentor QuestaSim 10.7c**.

## DUT Architecture (`apb_slave.sv`)

- **APB Protocol FSM:** Implements a strongly typed `typedef enum` finite state machine (`ST_IDLE`, `ST_SETUP`, `ST_ACCESS`) supporting single and back-to-back transfers.
- **Memory & Address Validation:** Features a 32-bit wide internal register array (`MEM_DEPTH = 24`, valid addresses `0` to `23`). Out-of-bounds accesses (`PADDR >= 24`) safely assert `PSLVERR = 1` without corrupting valid memory and return `32'hDEAD_BEEF` on invalid reads.

## Layered Verification Architecture

The verification environment is built using modular SystemVerilog classes communicating via parameterized mailboxes (`mailbox #(apb_transaction)`):

- **Transaction (`apb_transaction.sv`):** Defines randomized stimulus fields (`pwrite`, `addr`, `data`) with `soft` weighted distribution constraints (80% valid address space, 20% out-of-bounds error space), sampled response fields (`prdata`, `pslverr`), and a `copy()` utility to prevent handle aliasing.
- **Generator (`generator.sv`):** Executes a 90-transaction, three-phase verification plan:
  1. **Full Address Sweep (64 packets):** Sequential writes and read-backs across all 32 addresses (`0–23` valid memory and `24–31` error-injection space).
  2. **Directed Boundary Corner Cases (6 packets):** Targets lower boundary (`Addr 0`), maximum valid boundary (`Addr 23`), and first invalid boundary (`Addr 24`) with all-zeros (`32'h0000_0000`), all-ones (`32'hFFFF_FFFF`), and alternating (`32'hAAAA_5555`) patterns.
  3. **Constrained-Random Stress (20 packets):** Mixed read/write traffic governed by transaction distribution weights.
- **Driver (`driver.sv`):** Reset-safe Bus Functional Model (BFM) driving pin-level `SETUP` and `ACCESS` phases with zero-race `PREADY` handshaking.
- **Monitor (`monitor.sv`):** Passively samples completed handshakes (`PRESETn && PSEL && PENABLE && PREADY`), triggers functional coverage sampling, and forwards independent packet copies to the scoreboard.
- **Scoreboard (`scoreboard.sv`):** Maintains a boundary-aware reference memory model (`0–23`), verifies read data integrity, and validates `PSLVERR` and `32'hDEAD_BEEF` responses on out-of-bounds accesses (`24–31`).
- **Assertions (`assertion.sv`):** 10 concurrent SVA properties bound directly to `apb_slave` checking phase transitions, bus signal stability (`$stable`), `PREADY`/`PSLVERR` timing qualification, and `$isunknown` X-propagation rules.
- **Functional Coverage (`coverage.sv`):** Collects coverpoint and cross-coverage metrics across transfer direction (`cp_pwrite`), architectural address partitions (`cp_addr`), payload ranges (`cp_wdata`, `cp_prdata`), error responses (`cp_pslverr`), and direction-by-address cross matrices (`cx_rw_addr`, `cx_addr_err`).

## Simulation Waveforms

### Full 90-Transaction Verification Run (`0 ns` to `4605 ns`)
![AMBA-APB Full Simulation Waveform](./apb_waveform_full.PNG)

### Protocol Handshake Detail (`SETUP` & `ACCESS` Phases)
![AMBA-APB Zoomed Handshake Waveform](./apb_waveform_zoom.PNG)

## Verification Results Summary

- **Scoreboard Checks:** `90 / 90` transactions verified with **0 errors** (`Checks Failed : 0`).
- **SVA Protocol Assertions:** All **10** concurrent assertions passed with **0 failures**.
- **Directive Coverage:** **100.00%** (`2 / 2` cover directives hit).
- **Code Coverage (Filtered):** **80.44%** overall across RTL and testbench modules.

```text
# ASSERTION RESULTS:
# --------------------------------------------------------------------
# Name                                         Failure      Pass 
#                                              Count        Count
# --------------------------------------------------------------------
# assert__p_valid_read_data                          0          1
# assert__p_no_unknown_ctrl                          0          1
# assert__p_pslverr_on_invalid_addr                  0          1
# assert__p_pslverr_qualified                        0          1
# assert__p_ready_single_cycle                       0          1
# assert__p_ready_after_access                       0          1
# assert__p_wdata_stable_in_write                    0          1
# assert__p_ctrl_stable_in_transfer                  0          1
# assert__p_penable_requires_psel                    0          1
# assert__p_setup_to_access                          0          1
```

## Repository Structure

```text
AMBA-APB-SystemVerilog-Verification/
│
├── README.md
├── apb_slave.sv
├── intf.sv
├── apb_transaction.sv
├── generator.sv
├── driver.sv
├── monitor.sv
├── scoreboard.sv
├── assertion.sv
├── coverage.sv
├── environment.sv
├── test.sv
├── top.sv
├── run.do
├── apb_waveform_full.PNG
└── apb_waveform_zoom.PNG

```

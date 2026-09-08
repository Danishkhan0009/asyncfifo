# Asynchronous Dual-Clock FIFO

A parameterizable dual-clock (asynchronous) FIFO implemented in Verilog, using Gray-code pointer synchronization to safely cross clock domains without metastability-induced data corruption.

## Overview

FIFOs that bridge two independent clock domains (e.g., a fast write-side interface and a slower read-side consumer) can't compare raw binary read/write pointers directly — a multi-bit binary value can be caught mid-transition by a synchronizer flip-flop, producing a corrupted intermediate value. This design solves that by:

- Converting binary pointers to **Gray code** before crossing domains (only one bit changes per increment, eliminating multi-bit transition hazards)
- Passing Gray-coded pointers through a **2-stage flip-flop synchronizer** in the receiving clock domain
- Deriving `full` and `empty` flags from the synchronized Gray pointers using the standard MSB-inverted comparison

## Parameters

| Parameter    | Default | Description                          |
|--------------|---------|---------------------------------------|
| `DATA_WIDTH` | 8       | Width of each data word               |
| `ADDR_WIDTH` | 4       | Address width → FIFO depth = 2^ADDR_WIDTH |

Default configuration: 8-bit wide, 16-entry deep FIFO.

## Ports

| Port       | Direction | Width          | Description                          |
|------------|-----------|----------------|---------------------------------------|
| `wr_clk`   | input     | 1              | Write domain clock                    |
| `rd_clk`   | input     | 1              | Read domain clock                     |
| `rst_n`    | input     | 1              | Active-low asynchronous reset         |
| `wr_en`    | input     | 1              | Write enable                          |
| `rd_en`    | input     | 1              | Read enable                           |
| `wr_data`  | input     | `DATA_WIDTH`   | Write data                            |
| `rd_data`  | output    | `DATA_WIDTH`   | Read data (registered)                |
| `full`     | output    | 1              | FIFO full flag                        |
| `empty`    | output    | 1              | FIFO empty flag                       |

## Architecture

- **Write domain**: binary pointer (`wr_bin`) increments on each accepted write; converted to Gray code (`wr_gray`) in the same cycle.
- **Read domain**: binary pointer (`rd_bin`) increments on each accepted read; converted to Gray code (`rd_gray`) in the same cycle.
- **Cross-domain sync**: each domain synchronizes the *other* domain's Gray pointer through two flip-flop stages (`*_gray_sync1` → `*_gray_sync2`) before using it in flag generation.
- **Full**: asserted when the write pointer's Gray code equals the synchronized read pointer's Gray code with the top two bits inverted (standard wraparound detection).
- **Empty**: asserted when the read pointer's Gray code equals the synchronized write pointer's Gray code directly.

## Known Limitations / Follow-ups

- `rst_n` is applied asynchronously and directly to both clock domains. For a fully robust implementation, each domain should use its own synchronized reset (async-assert, sync-deassert) to avoid reset-removal metastability.
- Full/empty comparison is a combinational compare over `ADDR_WIDTH+1` bits; for larger address widths this may become a timing-critical path and could be pipelined.
- No `wr_ack`/`rd_valid` or overflow/underflow error flags — writes to a full FIFO and reads from an empty FIFO are silently ignored (don't-care behavior).

## Verification

A self-checking testbench (`tb_async_fifo_dual.v`) drives writes on `wr_clk` and reads on `rd_clk` (different, unrelated periods), storing expected values in a reference model and comparing against `rd_data` on each successful read.

**Note:** an earlier version of the testbench sampled `rd_data` in the same cycle that `rd_en` was asserted, before the registered output had updated — this produced spurious mismatches. The corrected version checks `rd_data` one cycle after the read is issued.

## Files

- `async_fifo_dual.v` — FIFO RTL
- `tb_async_fifo_dual.v` — self-checking testbench

## Possible Extensions

- Almost-full / almost-empty threshold flags
- SystemVerilog assertions (SVA) for mutual exclusion of `full`/`empty` and no-data-loss properties
- CDC static verification (e.g., SpyGlass CDC) sign-off
- ECC/parity protection on stored data

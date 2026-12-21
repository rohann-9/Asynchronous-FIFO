# Asynchronous FIFO
This repository contains the Verilog code of a Parameterized Asynchronous FIFO, using Gray-coded pointers and two-flop synchronizers for safe Clock Domain Crossing (CDC).
## Table of Contents
1.  [Author](#author)
2.  [Introduction](#introduction)
3.  [Operation](#operation)
4.  [Design](#design)
5.  [Testbench](#testbench)
6.  [Results](#results)
7.  [Conclusion](#conclusion)
8.  [References](#references)

## Author
[Gundra Samuel Rohan](https://www.linkedin.com/in/samuel-rohan-gundra-466645252), M. Tech - Microelectronics & VLSI Design 2026-28,   NITC
## Introduction
- FIFO stands for "First-In, First-Out." It is a type of data structure or buffer in which the first data element added (the "first in") is the first one to be removed (the "first out").
- In an Asynchronous FIFO, the write and read operations are driven by two **independent clocks** (`wclk` and `rclk`), which may differ in frequency and phase. The write logic lives entirely in the write clock domain and the read logic lives entirely in the read clock domain.
- Asynchronous FIFOs are the standard way to pass multi-bit data safely between two clock domains, for example between a fast producer and a slower consumer, between an ADC interface and a processor, or between two IP blocks on different clocks.
- The main challenge is generating the **full** and **empty** flags, because each flag needs a pointer that belongs to the *other* clock domain. Sampling a multi-bit binary pointer across a clock boundary is unsafe, so this design uses **Gray code pointers** and **two-flop synchronizers**.
### Depth and Width
 - The depth of a FIFO refers to the total number of data entries it can hold at any given time. Here, `DEPTH = 2^ADDR_WIDTH`.
 - The width of a FIFO refers to the number of bits that can be stored in each entry. Here, it is set by `DATA_WIDTH`.
 - With the default parameters (`DATA_WIDTH = 8`, `ADDR_WIDTH = 4`), the FIFO is **16 deep x 8 bits wide**.

## Operation
The write pointer always points to the next word to be written. On a write (`wr_en` high and FIFO not full), the word on `wdata` is stored at the location addressed by the write pointer on the rising edge of `wclk`, and the write pointer is incremented. The read pointer always points to the current word to be read. The memory read is combinational, so the word addressed by the read pointer is always present on `rdata`. On a read (`rd_en` high and FIFO not empty), the read pointer is incremented on the rising edge of `rclk`, and the next word appears on `rdata`.

On reset, both pointers are set to zero, `rempty` is set and `wfull` is cleared. The write pointer is passed to the read domain to generate `rempty`, and the read pointer is passed to the write domain to generate `wfull`.

### Clock Domain Crossing and Metastability
When a signal from one clock domain is sampled by a flip-flop in another domain, it can change close to the sampling edge and violate setup/hold time. The flip-flop may then enter a **metastable** state. To handle this, each pointer crosses the boundary through a **two-flop synchronizer** (`sync_2ff`). The first flop may go metastable, but it gets one full clock period to settle before the second flop samples it.

A two-flop synchronizer is only safe for signals where **at most one bit changes at a time**. A binary counter can change many bits at once (e.g. `0111 -> 1000`), and if they are sampled mid-transition the receiving domain could see a completely wrong value. This is why the pointers are converted to Gray code before crossing.

### Gray Code Pointers
In Gray code, only **one bit changes** between consecutive values. If the synchronizer samples a pointer while it is changing, it captures either the old value or the new value, never an invalid one.

| Decimal | Binary | Gray |
|:-------:|:------:|:----:|
| 0 | 000 | 000 |
| 1 | 001 | 001 |
| 2 | 010 | 011 |
| 3 | 011 | 010 |
| 4 | 100 | 110 |
| 5 | 101 | 111 |
| 6 | 110 | 101 |
| 7 | 111 | 100 |

Each pointer handler keeps a **binary counter** (used to address the memory) and a **registered Gray pointer** (sent across the clock boundary). The conversion is:
```verilog
gray = (bin >> 1) ^ bin;
```
The Gray pointer is driven directly from a register, so no combinational glitches are sent into the synchronizer.

### Full, Empty and Wrap Around Condition
As in the Synchronous FIFO, each pointer is **one bit wider** than the address (`ADDR_WIDTH + 1` bits). The extra MSB tells whether the write pointer has wrapped around one more time than the read pointer.

-   **Empty Condition** (read clock domain): The FIFO is empty when the next read pointer equals the synchronized write pointer. Both are in Gray code, so they are compared directly:
    ```verilog
    empty_next = (rgray_next == rq2_wptr);
    ```

-   **Full Condition** (write clock domain): The FIFO is full when the write pointer has wrapped around and caught up to the read pointer. In binary, this means the MSBs differ and all other bits are equal. Because of the reflected property of Gray code, the same condition in Gray code is: the **top two bits are inverted** and all remaining bits are equal:
    ```verilog
    full_next = (wgray_next == {~wq2_rptr[ADDR_WIDTH:ADDR_WIDTH-1], wq2_rptr[ADDR_WIDTH-2:0]});
    ```

Both flags are computed from the *next* pointer value and registered, so `rempty` and `wfull` update in the same clock edge as the pointer that caused them.

### Pessimistic Flags
The synchronized pointers lag the real pointers by two clock cycles of the receiving domain. As a result:
- `wfull` is **asserted immediately** when the last location is written, but **de-asserted a few `wclk` cycles late** after a read.
- `rempty` is **asserted immediately** when the last word is read, but **de-asserted a few `rclk` cycles late** after a write.

This delay only makes the flags conservative. The FIFO can never overflow or underflow because of it.

### Signal Definition
1. **wclk** : Write clock.
2. **wrst_n** : Active low asynchronous reset for the write clock domain.
3. **wr_en** : Write enable.
4. **wdata** : Write data bits (`DATA_WIDTH` wide).
5. **wfull** : FIFO full flag (write clock domain). Goes high when the FIFO memory is full.
6. **rclk** : Read clock.
7. **rrst_n** : Active low asynchronous reset for the read clock domain.
8. **rd_en** : Read enable.
9. **rdata** : Read data bits (`DATA_WIDTH` wide).
10. **rempty** : FIFO empty flag (read clock domain). Goes high when the FIFO memory is empty.

### Parameters
| Parameter | Default | Description |
|:---------:|:-------:|:-----------|
| `DATA_WIDTH` | 8 | Width of each FIFO entry in bits |
| `ADDR_WIDTH` | 4 | Address width; FIFO depth = 2^`ADDR_WIDTH` |

## Design
The design is split into five modules, with the top module connecting them together:

| Module | File | Clock Domain | Description |
|:------|:-----|:------------:|:-----------|
| `async_fifo` | [async_fifo.v]([Asynchronous%20FIFO/async_fifo.v](https://github.com/rohann-9/Asynchronous-FIFO/blob/main/Asynchronous%20FIFO/Verilog%20Code/async_fifo.v)) | Both | Top module. Instantiates and connects all sub-modules. Gates the memory write enable with `wr_en & ~wfull`. |
| `fifo_mem` | [fifo_mem.v](https://github.com/rohann-9/Asynchronous-FIFO/blob/main/Asynchronous%20FIFO/Verilog%20Code/fifo_mem.v) | Write (write port) | 2^`ADDR_WIDTH` x `DATA_WIDTH` dual-port memory (16x8 by default). Synchronous write on `wclk`, combinational read. |
| `wptr_full` | [wptr_full.v](https://github.com/rohann-9/Asynchronous-FIFO/blob/main/Asynchronous%20FIFO/Verilog%20Code/wptr_full.v) | Write | Write pointer handler. Keeps the binary write counter, generates the Gray write pointer and the registered `wfull` flag. |
| `rptr_empty` | [rptr_empty.v](https://github.com/rohann-9/Asynchronous-FIFO/blob/main/Asynchronous%20FIFO/Verilog%20Code/rptr_empty.v) | Read | Read pointer handler. Keeps the binary read counter, generates the Gray read pointer and the registered `rempty` flag. |
| `sync_2ff` | [sync_2ff.v](https://github.com/rohann-9/Asynchronous-FIFO/blob/main/Asynchronous%20FIFO/Verilog%20Code/sync_2ff.v) | Destination | Parameterized two-flop synchronizer. Instantiated twice: `sync_r2w` (read pointer into `wclk` domain) and `sync_w2r` (write pointer into `rclk` domain). |

The data flow between the modules is:
```
              wclk domain                    |                rclk domain
                                             |
 wr_en ──► wptr_full ── wptr (Gray) ─────────┼──► sync_w2r ── rq2_wptr ──► rptr_empty ◄── rd_en
              │  ▲                           |                                │  │
         waddr│  └── wq2_rptr ◄── sync_r2w ◄─┼───────── rptr (Gray) ──────────┘  │raddr
              ▼                              |                                   ▼
 wdata ──► fifo_mem (write port) ════════════╪══════════ (read port) ──────────► rdata
                                             |
```
The RTL Schematic of the top module is given below.
![RTL Schematic](https://github.com/rohann-9/Asynchronous-FIFO/blob/main/Asynchronous%20FIFO/Assets/Schematic.png)

## Testbench
[tb_async_fifo.v](https://github.com/rohann-9/Asynchronous-FIFO/blob/main/Asynchronous%20FIFO/Verilog%20Code/tb_async_fifo.v) is the Verilog code for the testbench module. The write clock runs at **200 MHz** (5 ns period) and the read clock runs at **100 MHz** (10 ns period), so the writer is twice as fast as the reader. Both domains are held in reset for about 20 ns and then released.

The testbench includes two cases :
1. **Write until full** : 16 words (`0` to `15`) are written on consecutive `wclk` cycles to fill the FIFO.
2. **Read until empty** : `rd_en` is asserted whenever `rempty` is low, until all 16 words are read back.

Inputs are driven on the falling edge of each clock so that they are stable at the active rising edge. Simulation waveforms are given below.

**Write phase (FIFO filling up):**
![Sim Waveform - Write](https://github.com/rohann-9/Asynchronous-FIFO/blob/main/Asynchronous%20FIFO/Assets/wave%20-%201.png)

**Read phase (FIFO draining):**
![Sim Waveform - Read](https://github.com/rohann-9/Asynchronous-FIFO/blob/main/Asynchronous%20FIFO/Assets/wave%20-%202.png)

## Results
The Asynchronous FIFO design was simulated using the testbench, and the waveforms were checked. The following results are observed :
1. **Correct Data Write and Read operations** : The 16 words written in the `wclk` domain (`0` to `15`) were read out in the `rclk` domain in the same order, with no data lost or repeated.
2. **Full condition** : `wfull` goes high at **~102.5 ns**, on the same `wclk` edge as the 16th write. The memory write is gated by `~wfull`, so writes are blocked while the FIFO is full.
3. **Empty condition** : `rempty` goes high at **~275 ns**, on the same `rclk` edge as the 16th read, and `rd_en` is held low in the testbench while `rempty` is high.
4. **Synchronizer latency (pessimistic flags)** :
    - The first write happens at ~27.5 ns, but `rempty` only goes low at **~55 ns** (3 `rclk` edges later), because the write pointer has to pass through `sync_w2r`.
    - The first read happens at ~125 ns, but `wfull` only goes low at **~137.5 ns** (3 `wclk` edges later), because the read pointer has to pass through `sync_r2w`.

    This matches the expected two-flop synchronizer delay and shows that the flags are conservative.

| Event | Time |
|:------|:----:|
| Reset released | ~21 ns |
| First write (`wdata = 0`) | ~27.5 ns |
| `rempty` de-asserted | ~55 ns |
| Last write (`wdata = 15`), `wfull` asserted | ~102.5 ns |
| First read | ~125 ns |
| `wfull` de-asserted | ~137.5 ns |
| Last read, `rempty` asserted | ~275 ns |

## Conclusion
The design and implementation of an Asynchronous FIFO using Verilog HDL successfully demonstrates safe data transfer between two independent clock domains. Using Gray-coded pointers with two-flop synchronizers makes sure that only one bit of a pointer changes at a time when it crosses the clock boundary, and the extra MSB on each pointer separates the full and empty conditions. The simulation shows correct data ordering, correct full and empty flags, and the expected conservative flag behaviour caused by synchronizer latency.

Overall, the Asynchronous FIFO is a fundamental building block in multi-clock digital systems, used for clock domain crossing, rate matching between modules on different clocks, and interfacing peripherals with processors.

## References
1. [Clifford E. Cummings, "Simulation and Synthesis Techniques for Asynchronous FIFO Design", SNUG 2002](http://www.sunburst-design.com/papers/CummingsSNUG2002SJ_FIFO1.pdf)
2. [Synchronous FIFO - previous project](https://github.com/rohann-9/Synchronous-FIFO)

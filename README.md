# RISC-V SoC with a 4×4 INT8 systolic array

A five-stage integer CPU controls 16 signed multiply-accumulate units through memory-mapped registers. The experiment asks how much time a small matrix multiply saves once the processor has moved every input and output.

[Research report](docs/Research-report.pdf) · [Presentation](docs/Presentation.pptx) · [RTL test results](reports/tests.txt)

## Results

| Experiment | Measured result | Scope |
|---|---:|---|
| Software matrix multiply | 3,172 cycles | Unrolled RV32I shift-and-mask routine |
| Accelerated matrix multiply | 91 cycles | Includes input writes, polling and all 16 output stores |
| ECP5 self-test | 61.79 MHz | Post-route estimate at a 25 MHz target, automatic pins |
| SKY130 HD mapping | 21,208 cells | 0.255 mm² summed cell area before layout |

The 34.86× cycle ratio compares the first pair of 4×4 inputs on a zero-wait-state memory model. Both programs matched 512 output words over 32 input pairs. The software CPU has no hardware multiply instruction. The 46-cycle diagnostic saves only one word and is excluded from this comparison.

## Run locally

Install Make, Python 3 and Icarus Verilog, then run these commands from the repository root.

```sh
make check        # CPU, array, controller, integrated benchmark and switching tests
make trace N=4    # write build/array.vcd
make synth        # optional, requires native Yosys
make netlist      # run after make synth
```

The core implements aligned integer instructions, forwarding, load interlocks and branch flushes. SYSTEM halts execution. Misaligned accesses, traps and full ISA compliance are outside this prototype. The instruction ROM sits outside the synthesized SoC.

## Architecture

```text
Instruction ROM -> five-stage CPU -> 256-byte RAM
                         |
                   register window
                         |
             input buffers and controller
                         |
               4 x 4 signed MAC array
                         |
                16 x INT32 results
```

| Byte addresses | Function |
|---|---|
| 0x100–0x10C | Matrix A, four packed words |
| 0x110–0x11C | Matrix B, four packed words |
| 0x120 | Write one to start, read bit zero for busy |
| 0x140–0x17C | Row-major signed 32-bit results |

The controller staggers row and column inputs. Term k reaches cell (i,j) at step i+j+k. The last term arrives at step nine, so each tile needs ten active steps.

## Implementation evidence

- [ECP5 routing log](reports/route.log) covers the fixed self-test in fpga/demo.sv. Do not flash automatically assigned pins. Supply board constraints and verify the clock and I/O voltages first.
- [SKY130 mapping log](reports/sky.log) covers the full SoC with an external instruction port. The [mapped simulation](reports/skytest.txt) checks an all-ones product at zero delay.
- Run scripts/implement.sh with YoWASP Yosys 0.72.0.0.post1310 and nextpnr-ecp5 0.11.1.0.post826 after saving the [SKY130 HD Liberty file](https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib) as build/sky.lib. See [library checksum](asic/sky.sha256).
- The [physical workflow](.github/workflows/physical.yml) targets the SoC core at 40 ns using OpenLane 2.3.10 and sky130A. Launch it manually in Actions. The sky130-results artifact includes diagnostics even on failure. Check the job conclusion, GDSII, timing reports, Magic DRC and Netgen LVS before citing layout results. The initial release establishes synthesis only.

Optional operand isolation reduced multiplier output transitions by 72.4% in a single-cell 25% duty-cycle experiment. This does not measure total power.

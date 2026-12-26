# RISC-V SoC with a 4×4 INT8 systolic array

## Electrical closure experiments

[Report](docs/Research-report.pdf) · [Slides](docs/Presentation.pptx) · [Metrics](reports/closure)

The [diode and sizing experiment](https://github.com/bharath-0176/riscv-int8-soc/actions/runs/51959691120) cleared all antenna, capacitance and fanout violations. It passed routing, Magic and KLayout DRC, Netgen LVS, GDS XOR and setup timing. It failed the electrical audit with 64 slew and 194 hold violations. The [earlier layout](https://github.com/bharath-0176/riscv-int8-soc/actions/runs/51947867364) passed hold with 8 antenna nets and 83 slew violations. Both are research layouts.

Run the SKY130 physical design workflow to reproduce the current branch. The implementation targets in `asic/implementation.sdc` guide optimization. Independent checks use `asic/signoff.sdc` and `asic/audit.py` across nine timing corners. Historical results below refer to their original commits.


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
- The [physical workflow](.github/workflows/physical.yml) targets the SoC core at 40 ns using OpenLane 2.3.10 and sky130A. Launch it manually in Actions. The sky130-results artifact includes diagnostics even on failure. Check the job conclusion, GDSII, timing reports, Magic DRC and Netgen LVS before citing layout results. See the verified layout below.

Optional operand isolation reduced multiplier output transitions by 72.4% in a single-cell 25% duty-cycle experiment. This does not measure total power.

## SKY130 physical design

[OpenLane run 51927601560](https://github.com/bharath-0176/riscv-int8-soc/actions/runs/51927601560) produced a routed SoC core from commit 8a4d5f1. The 1.061 mm² floorplan includes 0.375 mm² of instances. The two area figures describe the physical build, which uses a different optimization flow from the standalone mapping experiment.

![KLayout view of metal layers 1 through 5](docs/metal.png)

| Check | Observed result |
|---|---|
| Detailed routing | 14,857 initial markers, zero by iteration six |
| Magic DRC and KLayout DRC | Zero errors in each |
| Netgen LVS | Circuits match uniquely |
| Magic and KLayout stream-out XOR | Zero differences |
| Worst setup and hold slack at 40 ns | +18.002 ns and +0.110 ns |
| Remaining electrical issues | 66 antenna nets, 347 slew violations, 28 capacitance violations |

This is a research layout. Electrical violations remain despite the successful geometry, connectivity and timing checks. See the [metrics](reports/physical/metrics.json), [LVS report](reports/physical/lvs.netgen.rpt) and [GDSII download](https://github.com/bharath-0176/riscv-int8-soc/releases/download/sky130-v1/soc.gds.gz). Verify the decompressed layout with reports/physical/SHA256SUMS. Render the five metal layers with Python and KLayout 0.30.14 using `python asic/render.py soc.gds metal.png`.

## Electrical repair experiment

[Run 51934025974](https://github.com/bharath-0176/riscv-int8-soc/actions/runs/51934025974) tested [shorter wire segments, larger repair margins and extra diodes](reports/repair/config.json) with the same RTL and clock. The [second layout](docs/repair.png) passed both DRC tools and Netgen LVS. Its worst setup and hold slack were +9.866 ns and +0.090 ns.

| Metric | Baseline | Repair experiment |
|---|---:|---:|
| Antenna nets in violation | 66 | 5 |
| Maximum capacitance violations | 28 | 0 |
| Maximum slew violations | 347 | 674 |
| Instance area in mm² | 0.375 | 0.488 |

The second layout reduced antenna violations by 92.4% but nearly doubled the worst slew count. The first layout served as the comparison baseline. Neither design has electrical sign-off. Reproduce the experiment at commit 8e5760c or replace the root config.json with the copy in reports/repair. See the [second metrics](reports/repair/metrics.json) and [comparison release](https://github.com/bharath-0176/riscv-int8-soc/releases/tag/sky130-comparison).

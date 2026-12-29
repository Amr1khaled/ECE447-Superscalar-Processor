# ECE447 · Superscalar processor

Nile University · Advanced Computer Architecture · Fall 2026

Run the same program on a five-stage scalar processor and on three superscalar policies. Check final registers, RAM and the number of instructions committed before comparing cycle counts.

## Start in EDA Playground

1. Open [ECE447_Start.html](playground/ECE447_Start.html) locally in a browser. Select **1 · Scalar** first. Use **Copy left** and **Copy right** to fill the two panes of [EDA Playground](https://www.edaplayground.com/). You can also paste [testbench.sv](playground/testbench.sv) on the left and [design.sv](playground/design.sv) on the right.
2. Choose **SystemVerilog/Verilog**, **Icarus Verilog 12.0** and compile option `-g2012`. Leave automatic downloads and EPWave off for the first run.
3. Click **Run**. Read the result in the log. For the next milestone, change only `MILESTONE` on line 29 of the left pane or copy the left pane again from the guide.

| MILESTONE | Question | Expected runs at width 2 |
|---|---|---:|
| 1 | Does the scalar pipeline compute the right answer? | 40 |
| 2 | When can policy B use an independent result earlier than A? | 120 |
| 3 | Which waits disappear with renaming? | 160 |
| 4 | Which configuration finishes each benchmark in fewer cycles? | 360 |
| 0 | All four reports in a single run | 360 |

The saved source defaults to **0**. The guide opens at **1** for study. Milestone 4 and the combined version use the same test suite and print different reports. Each width runs 40 programs under nine configurations. For the four-ALU experiment, change `WIDTH` from 2 to 4 on line 33. This also changes the fetch, issue and commit widths.

## Run the full regression in one command

The optional local runner uses Python 3.9+ with the standard library and Icarus Verilog (`iverilog` and `vvp`). Run from the project folder. No extra packages are needed.

**Windows PowerShell**

```powershell
py scripts/run.py
```

**Linux, macOS or MSYS2 with Python 3**

```sh
python3 scripts/run.py
```

You can also use `make test`. Expect **PASS 720 runs in total**, with 360 two-wide and 360 four-wide. For a short run use `py scripts/run.py --width 2 --milestone 1 --verbose`. The runner uses PATH and also checks the Windows MSYS2 UCRT64 folders on E: and C:. The standalone EDA files need no Python.

Each run creates a folder under `build/` with `run.log`, `summary.csv`, `cycles.csv` and `dump.vcd`. A failed simulation or incomplete run returns a nonzero exit status. [Read the saved results](docs/RESULTS.md) for the tested version.

## Find the code

| Location | Contents |
|---|---|
| [rtl](rtl/) | Shared ISA constants, decoder, registers, ALUs, hazard unit and both processors |
| [tb](tb/) | Sequential reference model, waveform signals, checks and reports |
| [programs](programs/) | Stored vectors, random generator and [readable programs](programs/listings.md) |
| [scripts](scripts/) | Regression runner and export script |
| [docs](docs/) | Design notes, results and team checklist |
| [playground](playground/) | Standalone versions generated for EDA Playground |

## Change the code

Edit the modules under `rtl/`, `tb/` and `programs/`. Run `py scripts/export.py` to rebuild the two panes, local guide and instruction listings, followed by `py scripts/run.py`. Run `py scripts/run.py --playground` to check both generated panes directly. On other systems replace `py` with `python3`. If you change the programs or timing, review the guide's sample numbers and the example results in docs before submitting.

Read [the architecture notes](docs/DESIGN.md) and [the team checklist](docs/TEAM.md). The starting commit is AI-assisted. Each teammate should commit their own reviewed work using their own Git identity.

"""Run the ECE447 self-checking testbench with Icarus Verilog."""
import argparse
import csv
import os
from pathlib import Path
import shutil
import subprocess
import sys
from export import ROOT, RTL, TB, generated, read


def simulate(args, width):
    kind = 'panes' if args.playground else 'modules'
    out = ROOT / 'build' / f'{kind}-w{width}-m{args.milestone}'
    out.mkdir(parents=True, exist_ok=True)
    if args.playground:
        files = [ROOT / 'playground' / f'{name}.sv' for name in ('design', 'testbench')]
    else:
        files = [ROOT / 'rtl' / f'{name}.sv' for name in RTL]
        files += [ROOT / 'tb' / f'{name}.sv' for name in TB]
    compile_cmd = ['iverilog', '-g2012', '-s', 'tb', '-I', str(ROOT/'rtl'),
                   '-I', str(ROOT/'programs'), f'-DWIDTH={width}',
                   f'-DMILESTONE={args.milestone}', '-o', 'cpu.vvp', *map(str, files)]
    print(f'Running {kind}, width {width}, milestone {args.milestone} ...', flush=True)
    subprocess.run(compile_cmd, cwd=out, check=True)
    result = subprocess.run(['vvp', 'cpu.vvp'], cwd=out, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True)
    (out / 'run.log').write_text(result.stdout, encoding='utf-8')
    if result.returncode or args.verbose:
        print(result.stdout)
    result.check_returncode()
    expected = {0:360, 1:40, 2:120, 3:160, 4:360}[args.milestone]
    with (out / 'summary.csv').open(newline='') as stream:
        rows = list(csv.DictReader(stream))
    keys = {(r['test'], r['policy']) for r in rows}
    if len(keys) != expected or len(rows) != expected or f'ALL {expected} RUNS PASSED' not in result.stdout:
        raise SystemExit('Incomplete regression. Inspect ' + str(out / 'run.log'))
    for r in rows:
        slots = sum(int(r['slots_'+c]) for c in ('data', 'resource', 'branch', 'other'))
        capacity = 1 if r['policy'].startswith('scalar') else width
        if slots + int(r['committed']) != int(r['cycles']) * capacity:
            raise SystemExit(f'Wrong slot accounting in {out} for test {r["test"]}')
    print(f'PASS  {expected} runs  |  {out.relative_to(ROOT)}')
    return expected


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--width', choices=['2', '4', 'both'], default='both')
    parser.add_argument('--milestone', type=int, choices=range(5), default=0)
    parser.add_argument('--playground', action='store_true', help='Test the two copy-and-paste files')
    parser.add_argument('--verbose', action='store_true', help='Show milestone tables')
    args = parser.parse_args()
    for path, content in generated().items():
        if not (ROOT / path).exists() or read(path) != content:
            raise SystemExit(f'{path} needs refreshing. Run scripts/export.py with Python first.')
    if os.name == 'nt' and not shutil.which('iverilog'):
        for drive in ['E', 'C']:
            folder = Path(drive + ':/msys64/ucrt64/bin')
            if (folder / 'iverilog.exe').is_file():
                os.environ['PATH'] = str(folder) + os.pathsep + os.environ['PATH']
                break
    if not all(shutil.which(cmd) for cmd in ['iverilog', 'vvp']):
        raise SystemExit('Add Icarus Verilog (iverilog and vvp) to PATH or use the two playground files.')
    widths = [2, 4] if args.width == 'both' else [int(args.width)]
    total = sum(simulate(args, width) for width in widths)
    print(f'PASS  {total} runs in total')


if __name__ == '__main__':
    try:
        main()
    except subprocess.CalledProcessError as error:
        sys.exit(error.returncode)

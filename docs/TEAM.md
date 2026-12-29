# Team handoff

## Moving the repository to GitHub

Clone the saved bundle from its download folder with Git. The name `snapshot` keeps `origin` available for the team remote.

```powershell
git clone -o snapshot .\ECE447.bundle ECE447
cd ECE447
git status
```

For a **new empty** GitHub repository, create the repository under the intended team account without adding a README, license or ignore file. Replace OWNER and REPOSITORY with the real names. Publish only after your team agrees on access and visibility.

```powershell
git remote add origin https://github.com/OWNER/REPOSITORY.git
git push -u origin main
```

If a team repository already contains work, keep its existing history. Integrate the files on a new branch in that repository and review the changes with the team. Avoid force-pushing over classmates' commits.

## Work to complete

- [ ] Check the course sheet register mapping and the lecture bubble-sort loop.
- [ ] Run the regression and review the two cycle tables and the four-ALU renaming experiment.
- [ ] Add each member's work below and link the actual commits. Use individual Git accounts.
- [ ] Finish the PDF report, including the architecture, verification, measured comparisons, limitations, contributions and tool disclosure.
- [ ] Prepare the 15-minute demonstration. Each member should explain how a change affects an execution trace.

| Member | Implementation or analysis | How it was verified | Commit or pull request |
|---|---|---|---|
| Add actual name | Describe work | Identify test or evidence | Add link |

## Sources and tools to review for the report

The starting project uses the ECE447 project brief and the Superscalar & VLIW Sheet. Prior work involved ChatGPT/Codex for RTL, verification, debugging, packaging and documentation, Claude for review and revised source files, and Gemini for review. The verification work used Icarus Verilog and Python. Earlier checks used Yosys for generic synthesis and Verilator on a prior version. Record which versions and tools the team actually used, including EDA Playground and EPWave where applicable.

The initial Codex commit records the project import and organization. It does not document any individual student's contribution. Replace the blank row with authentic contributions and update the declaration before submitting.

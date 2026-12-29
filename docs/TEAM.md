# Team submission checklist

Section 7, item 5 requires a Git repository showing contributions from each member. The project brief does not specify a hosting provider. Follow any separate course portal instructions. Keep this repository private unless the team authorizes sharing.

## Open the project

In PowerShell, open the folder containing the downloaded bundle. With Git installed, run the following commands once. Choose a new folder name if ECE447-Team already exists.

```powershell
git clone -o snapshot .\ECE447_Team.bundle ECE447-Team
Set-Location .\ECE447-Team
git log --oneline --all
py scripts/run.py
```

The final command requires Python and Icarus Verilog. It checks 360 runs at each width. For EDA Playground, open playground/ECE447_Start.html. The page includes both files and rehearsal notes for slide 10.

## Before handing in

Use an existing team repository if you already have one. Preserve prior work and merge genuine contributions. If you share one local checkout, take turns. Each person should set their own Git identity in that checkout before committing their own changes. A shared private remote also works.

| Suggested owner | Work to complete and explain |
|---|---|
| Amr Rashad | Check the load-use stall and show how 32 cycles for 21 instructions gives CPI 1.52. |
| Eyad Mohamed Arafa | Trace test 20 and identify why B takes 11 cycles and A takes 13. |
| Mostafa Hossam Eldin | Compare cycles 7–9 in rename8 and explain the separate WAR and WAW tests. |
| Omar Sameh | Verify array results, calculate the effect of unrolling and explain the smaller window. |
| Amr Khaled | Check all 40 programs and document the waveform at 935, 945 and 955 ns. |

Each contributor can add a short explanation and test evidence to a separate file in docs. Use the actual name, email, filename and commit message for your work.

```powershell
git config --local user.name "Your full name"
git config --local user.email "Your email"
git status
git add -- docs/your-file.md
git diff --cached
git commit -m "Describe the change you made and tested"
```

After combining the work on main, review the history and rerun the tests. If the instructor accepts a Git bundle, export a fresh copy from the completed repository.

```powershell
git shortlog -sn HEAD
git log --oneline --graph --all
py scripts/run.py
git bundle create ..\ECE447_Submission.bundle --all
git bundle verify ..\ECE447_Submission.bundle
```

The starter history records AI-assisted preparation only. Replace the proposed duties on page 10 with each member's actual work before submission. Check the lecture bubble-sort program against the implementation. The test currently performs one pass. Reconcile all AI tools used with the course disclosure rule, including the earlier Gemini review. Keep the PDF and presentation alongside the submission.

# Pale Coins | Depraved v2

Source for TheJimmith's Windows Steam mod and Nexus Mods review.

Depraved is a sixth starting class with seven zero attributes, zero unspent points, no gear or supplies and the game's built-in punch. It skips random starting equipment, random stats and the optional ritual key. New menu text is English. The release is specific to the original data.win hash below.

## What to inspect

- src/edit.py applies small changes to three locally dumped events. It adds the menu choice, guards the armor preview, equips one internal fist before player creation and recovers the v1 empty slot in memory when the only weapon is fist_basic. The recovery condition checks inventory state, not a saved class name.
- src/import.csx uses UndertaleModTool to recompile just those events. Build.ps1 creates a Windows MSDelta patch from the original and rebuilt files. It pins the target timestamp stored in the PA30 header to match v2.
- installer/ contains the exact release scripts and user instructions. The two CMD launchers invoke Windows PowerShell with a process-scoped execution policy bypass. They do not change the machine policy. Depraved.ps1 checks hashes and uses Windows msdelta.dll via Add-Type to apply the patch. It stages a temporary file, retains data.win.depraved-original and replaces data.win. Restore uses the verified original backup. Upgrading v1 also requires that backup.
- The installer does not download files, edit saves or request elevation. The default target is the standard Steam game folder. Reviewers should use the scratch test below instead of the CMD launchers.

## Rebuild locally

Use 64-bit Windows with NTFS, PowerShell 7 (pwsh), Windows PowerShell 5.1, Python 3.12 on PATH as python, and your own unmodified Pale Coins data.win or verified original backup. No pip packages are needed. Obtain [UTMT CLI 0.9.2.0 for Windows](https://github.com/UnderminersTeam/UndertaleModTool/releases/download/0.9.2.0/UTMT_CLI_v0.9.2.0-Windows.zip) from the official release. Leave the ZIP intact. The build checks both inputs before extracting or running the CLI.

From the extracted source directory in PowerShell, substitute your own input paths.

```powershell
pwsh -NoProfile -File .\Build.ps1 -Original 'D:\Inputs\data.win' -CliZip 'D:\Inputs\UTMT_CLI_v0.9.2.0-Windows.zip'
```

Use a clean checkout for each build. All generated files go under build/. Keep this directory private because it contains game data and decompiled code. Only build/Depraved-v2.zip is the installer package. The source archive excludes the binary delta, game files, tools and dumps.

## Integrity and review

SHA-256 reference values

| File | SHA-256 |
| --- | --- |
| Original data.win | C4CF09F22D00241665A95F2830E25922CEA1405FC91BC620363C13A0F40FC41C |
| CLI ZIP | E7573E45D107BE34F81F955C6E4AFC3C7C8F2628E5A6F307A871E3825B3DFB40 |
| v2 fixed.win | A2F8B38F13D718CC6F0EA4A06378C4966F1955C648F8A92D4AA7E56D74437CDB |
| Depraved.delta | 4926EFC90203CC9726C490C214005132DBE794A95486D52AB99719CE694C338C |
| Original release Depraved-v2.zip | D9DA4E09064781A5EE485B9CD7BA626D95C9446B932421DBB87613B642800543 |

Compare the five extracted payload files against SHA256SUMS. ZIP timestamps and compression may change the archive hash. The build fails if the output game or patch hash differs. Windows MSDelta versions may affect compression. Reference environment used Windows build 26300, PowerShell 7.7 and Python 3.12.10.

```powershell
$folder = '.\build\Depraved'
foreach ($line in Get-Content .\SHA256SUMS) {
    $hash, $name = $line -split '  ', 2
    if ((Get-FileHash -LiteralPath (Join-Path $folder $name)).Hash -ne $hash) { throw "Mismatch $name" }
}
```

For a reversible test on the build copy only, run these commands from the source root. Check the first hash against fixed.win and the second against the original. Never point this test at Steam.

```powershell
$scratch = (Resolve-Path .\build).Path
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\build\Depraved\Depraved.ps1 Install -Folder $scratch
Get-FileHash .\build\data.win
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\build\Depraved\Depraved.ps1 Restore -Folder $scratch
Get-FileHash .\build\data.win
```

The release README records testing at packaging time. Subsequent live gameplay checks were reported successful by the player. This source review checks reproducibility and file restoration independently.

param(
    [Parameter(Mandatory)][string]$Original,
    [Parameter(Mandatory)][string]$CliZip
)
$ErrorActionPreference = 'Stop'
function Confirm-Digest($File, $Expected) {
    $actual = (Get-FileHash -Algorithm SHA256 -LiteralPath $File).Hash
    if ($actual -ne $Expected) { throw "Unexpected SHA-256 for $File ($actual)" }
    Write-Host "Verified $File $actual"
}
$stock = 'C4CF09F22D00241665A95F2830E25922CEA1405FC91BC620363C13A0F40FC41C'
$patched = 'A2F8B38F13D718CC6F0EA4A06378C4966F1955C648F8A92D4AA7E56D74437CDB'
$delta = '4926EFC90203CC9726C490C214005132DBE794A95486D52AB99719CE694C338C'
$Original = (Resolve-Path -LiteralPath $Original).Path
$CliZip = (Resolve-Path -LiteralPath $CliZip).Path
Confirm-Digest $Original $stock
Confirm-Digest $CliZip 'E7573E45D107BE34F81F955C6E4AFC3C7C8F2628E5A6F307A871E3825B3DFB40'
$root = Join-Path $PSScriptRoot 'build'
if (Test-Path -LiteralPath $root) { throw 'Use a clean checkout or move the previous build directory.' }
New-Item -ItemType Directory $root | Out-Null
Push-Location -LiteralPath $root
try {
    Copy-Item -LiteralPath $Original -Destination data.win
    Confirm-Digest data.win $stock
    Expand-Archive -LiteralPath $CliZip -DestinationPath cli
    $cli = Join-Path $root 'cli\UndertaleModCli.exe'
    & $cli dump data.win -c UMT_DUMP_ALL -o src
    if ($LASTEXITCODE) { throw 'Dump failed' }
    & python -I "$PSScriptRoot\src\edit.py"
    if ($LASTEXITCODE) { throw 'Source edits failed' }
    & $cli load data.win -s "$PSScriptRoot\src\import.csx" -o fixed.win
    if ($LASTEXITCODE) { throw 'Import failed' }
    Confirm-Digest fixed.win $patched
    Copy-Item -LiteralPath "$PSScriptRoot\installer" -Destination Depraved -Recurse
    # PA30 includes the target FILETIME. Pin it to the v2 release value.
    [IO.File]::SetLastWriteTimeUtc("$root\fixed.win",[DateTime]::FromFileTimeUtc(134426382845564750))
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class MakePatch {
    [StructLayout(LayoutKind.Sequential)]
    public struct Input { public IntPtr p,n; public int e; }
    [DllImport("msdelta.dll", CharSet=CharSet.Unicode, ExactSpelling=true, SetLastError=true)]
    public static extern bool CreateDeltaW(long types,long set,long reset,string src,string dst,string opts1,string opts2,Input input,IntPtr time,uint hash,string delta);
}
"@
    $target = "$root\Depraved\Depraved.delta"
    if (![MakePatch]::CreateDeltaW(1,0,0,"$root\data.win","$root\fixed.win",$null,$null,(New-Object MakePatch+Input),[IntPtr]::Zero,0,$target)) {
        throw "CreateDeltaW failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
    }
    Confirm-Digest $target $delta
    Compress-Archive -LiteralPath "$root\Depraved" -DestinationPath "$root\Depraved-v2.zip"
} finally {
    Pop-Location
}

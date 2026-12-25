param([ValidateSet("Install","Restore")]$Action,[string]$Folder='C:\Program Files (x86)\Steam\steamapps\common\Pale Coins')
$ErrorActionPreference='Stop'
$stock='C4CF09F22D00241665A95F2830E25922CEA1405FC91BC620363C13A0F40FC41C'
$mod='A2F8B38F13D718CC6F0EA4A06378C4966F1955C648F8A92D4AA7E56D74437CDB'
$old='D1A812B913D43ABD8A3AF07349F988AF510F099DDBA7ECFCB1D4A5CEB4FCFD25'
$file=Join-Path $Folder 'data.win'
$backup="$file.depraved-original"
$temp="$file.$([guid]::NewGuid()).tmp"
$delta=Join-Path $PSScriptRoot 'Depraved.delta'
function Read-FileDigest($path){ (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
if(Get-Process -Name 'Pale Coins' -ErrorAction SilentlyContinue | Where-Object { !$_.Path -or $_.Path -eq (Join-Path $Folder 'Pale Coins.exe') }){throw 'Close Pale Coins first.'}
$current=Read-FileDigest $file
try {
 if($Action -eq 'Install'){
  if($current -eq $mod){Write-Host 'Already installed.';exit 0}
  $source=$file
  if($current -eq $old){
    $source=$backup
    if((Read-FileDigest $source) -ne $stock){throw 'Original backup mismatch.'}
  } elseif($current -ne $stock){throw 'Different game version or another mod detected. No changes made.'}
  if((Read-FileDigest $delta) -ne '4926EFC90203CC9726C490C214005132DBE794A95486D52AB99719CE694C338C'){throw 'Patch file damaged.'}
  Add-Type -TypeDefinition @"
using System.Runtime.InteropServices;
public class DepravedPatch {
 [DllImport("msdelta.dll", CharSet=CharSet.Unicode, ExactSpelling=true)]
 public static extern bool ApplyDeltaW(long flags,string source,string delta,string output);
}
"@
  if(![DepravedPatch]::ApplyDeltaW(0,$source,$delta,$temp)){throw 'Patch failed.'}
  if((Read-FileDigest $temp) -ne $mod){throw 'Output verification failed.'}
  if(!(Test-Path -LiteralPath $backup)){[IO.File]::Copy($file,$backup)}
  $expected=$mod
 } elseif($Action -eq 'Restore'){
  if($current -eq $stock){Write-Host 'Already original.';exit 0}
  if($current -ne $mod -and $current -ne $old){throw 'Game changed since install. Restore stopped.'}
  [IO.File]::Copy($backup,$temp)
  $expected=$stock
 } else {throw 'Choose Install or Restore.'}
 if((Read-FileDigest $backup) -ne $stock -or (Read-FileDigest $temp) -ne $expected -or (Read-FileDigest $file) -ne $current){throw 'File check failed. Original left in place.'}
 [IO.File]::Replace($temp,$file,[System.Management.Automation.Language.NullString]::Value)
 if((Read-FileDigest $file) -ne $expected){throw 'Final verification failed.'}
 Write-Host "$Action complete and verified."
} finally {if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp}}


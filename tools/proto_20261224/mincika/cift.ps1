$j = foreach ($s in "a", "b") { Start-Job -ArgumentList $PSScriptRoot, $s -ScriptBlock { param($d, $s) & "$d\run.ps1" -OutName "kare_$s" -TimeoutSec 240 -Env "MK_STYLES=$s;MK_CHAR=18;MK_LOG=1" } }
$j | Wait-Job | Receive-Job

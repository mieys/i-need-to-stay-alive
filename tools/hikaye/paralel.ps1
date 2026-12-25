# Sahneleri aynı anda ayrı gizli koşularda kaydeder: -Is "ad|sahne1,sahne2|karakterler|ara" ...
param([string[]]$Is, [int]$TimeoutSec = 110)
$isler = @()
foreach ($s in $Is) {
	$p = $s.Split("|")
	$out = Join-Path $env:TEMP "hikaye\$($p[0])\out"
	if (Test-Path $out) { Get-ChildItem $out -Filter "k_*.jpg" | Remove-Item -Force }
	$isler += Start-Job -ArgumentList $PSScriptRoot, $p, $TimeoutSec -ScriptBlock {
		param($kok, $p, $sure)
		$env:HK_SAHNE = $p[1]; $env:HK_KARAKTER = $p[2]; $env:HK_ARA = $p[3]; $env:HK_SONRA = $(if ($p.Count -gt 4) { $p[4] } else { "0" })
		& "$kok\kosu.ps1" -Betik "res://tools/hikaye/kayit.gd" -Ad $p[0] -TimeoutSec $sure
	}
}
$isler | Wait-Job | ForEach-Object { "$(Receive-Job $_)" }
$isler | Remove-Job

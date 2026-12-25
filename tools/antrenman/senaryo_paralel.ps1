# Senaryo cekimini bagimsiz islere bolup ayni anda kosar (her is ayri APPDATA + ayri gizli masaustu). -Planlar "pet:fok,pet:ari;spirit:can"
param([string]$Planlar, [string]$Tag = "p", [string]$Sure = "12", [string]$Ara = "1")
$i = 0
$isler = foreach ($plan in $Planlar.Split(';')) {
	$i++
	Start-Process powershell -PassThru -NoNewWindow -ArgumentList @('-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\senaryo_cekim.ps1`"", '-Plan', "`"$plan`"", '-Tag', "$Tag$i", '-Sure', $Sure, '-Ara', $Ara)
}
$isler | ForEach-Object { $_.WaitForExit() }

# Emulador de drives TL5..TL8 para a ponte /elevacao (teste de latencia; Godot DESLIGADO). Didatico ESA.
# Uso: .\emul_drives_ponte.ps1 -PeriodMs 20 -Seconds 9   (precisa de ib_base.txt: 68 bytes %IB3000..3067 separados por virgula, na mesma pasta)
﻿param([int]$PeriodMs=20,[double]$Seconds=8,[string]$Alvo='40')
Add-Type -Path "C:\Program Files (x86)\Common Files\Siemens\PLCSIMADV\API\8.0\Siemens.Simatic.Simulation.Runtime.Api.x64.dll"
$i=[Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]::CreateInterface('AMR_Test'); $i.UpdateTagList([Siemens.Simatic.Simulation.Runtime.ETagListDetails]::IOMDB,$true)
$p='"FB - Lift_DB".instLift.'
$dir=$PSScriptRoot
$img=[int[]]((Get-Content "$dir\ib_base.txt") -split ',')
$st=@(0x0250,0x0250,0x0250,0x0250); $hb=0; $ok=$true
function Step($cw,$s){ $c=$cw -band 0xFFFF
  if(($c -band 0x02) -eq 0){ return 0x0250 }
  $cmd= if(($c -band 0x0F) -eq 0x06){'sd'} elseif(($c -band 0x0F) -eq 0x07){'so'} elseif(($c -band 0x0F) -eq 0x0F){'eo'} else {'x'}
  switch($s){ 0x0250 { if($cmd -eq 'sd'){return 0x0231} } 0x0231 { if($cmd -eq 'so'){return 0x0233} } 0x0233 { if($cmd -eq 'sd'){return 0x0231}; if($cmd -eq 'eo'){return 0x0637} } 0x0637 { if($cmd -eq 'sd'){return 0x0231}; if($cmd -eq 'so'){return 0x0233} } }
  return $s }
# reset + goto via API
$i.WriteBool('Generals.Request.Reset.Status.REQ',$true)
$sw=[Diagnostics.Stopwatch]::StartNew(); $t0=$sw.ElapsedMilliseconds; $goto=$false; $resetOff=$false; $log=@(); $last=''
while($sw.Elapsed.TotalSeconds -lt $Seconds){
  if(-not $resetOff -and $sw.ElapsedMilliseconds -gt 2500){ $i.WriteBool('Generals.Request.Reset.Status.REQ',$false); $resetOff=$true }
  if($resetOff -and -not $goto -and $sw.ElapsedMilliseconds -gt 3300){ $i.WriteFloat($p+'HMI.GoTo.Data.TargetPosition',[single][double]$Alvo); $i.WriteBool($p+'HMI.GoTo.Position.On',$true); $goto=$true }
  $hb=($hb % 255)+1; $img[67]=$hb
  for($d=0;$d -lt 4;$d++){ $o=$d*12; $img[$o]=($st[$d] -shr 8) -band 0xFF; $img[$o+1]=$st[$d] -band 0xFF }
  $body='{"i":['+($img -join ',')+']}'
  $r=Invoke-RestMethod -Uri http://127.0.0.1:8402/elevacao -Method Post -Body $body -ContentType application/json
  $q=$r.q
  for($d=0;$d -lt 4;$d++){ $cw=([int]$q[$d*16] -shl 8) -bor [int]$q[$d*16+1]; $st[$d]=Step $cw $st[$d] }
  $cw0=([int]$q[0] -shl 8) -bor [int]$q[1]
  $line="SW0={0:X4} CW0={1:X4} SW3={2:X4}" -f $st[0],$cw0,$st[3]
  if($line -ne $last){ $log+=("{0:N2}s {1}" -f $sw.Elapsed.TotalSeconds,$line); $last=$line }
  Start-Sleep -Milliseconds $PeriodMs }
$i.WriteBool($p+'HMI.GoTo.Position.On',$false)
$log
"posFinal={0:N1}" -f $i.Read($p+'HMI.ToHmi.CurrentPosition').Float

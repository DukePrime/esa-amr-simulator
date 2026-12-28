# Teste da elevacao no PLCSIM AMR_Test pela interface HMI do FB - Lift (original do AMR).
# Uso: lift_hmi.ps1 -Acao status|home|goto|stop|zerar [-Alvo 100]
param([string]$Acao='status',[double]$Alvo=100)
$ErrorActionPreference='Stop'
Add-Type -Path "C:\Program Files (x86)\Common Files\Siemens\PLCSIMADV\API\8.0\Siemens.Simatic.Simulation.Runtime.Api.x64.dll"
$i=[Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]::CreateInterface('AMR_Test')
$i.UpdateTagList([Siemens.Simatic.Simulation.Runtime.ETagListDetails]::IOMDB, $true)
$p='"FB - Lift_DB".instLift.'
function Ler-Tag($n){ $i.Read($p+$n) }
function Esc-Tag($n,$v){ if($v -is [bool]){ $i.WriteBool($p+$n,$v) } else { $i.WriteFloat($p+$n,[single]$v) } }
function Estado {
  "{0:HH:mm:ss.f} Cur={1:N1} Tgt={2:N1} Err={3:N1} Fault={4} PosRun={5} Up={6} Dn={7} | CW(TL5..8): {8}" -f (Get-Date),((Ler-Tag 'HMI.ToHmi.CurrentPosition').Value),((Ler-Tag 'HMI.ToHmi.TargetPosition').Value),((Ler-Tag 'HMI.ToHmi.PositionError').Value),((Ler-Tag 'HMI.ToHmi.Fault').Value),((Ler-Tag 'HMI.ToHmi.PositionRunning').Value),((Ler-Tag 'HMI.ToHmi.AllWayUp').Value),((Ler-Tag 'HMI.ToHmi.AllWayDown').Value),(((0,16,32,48)|ForEach-Object{ '{0:X2}{1:X2}' -f $i.OutputArea.ReadByte([uint32](3000+$_)),$i.OutputArea.ReadByte([uint32](3001+$_)) }) -join ' ')
}
switch($Acao){
 'home'  { Esc-Tag 'HMI.Home.On' $true }
 'goto'  { Esc-Tag 'HMI.GoTo.Data.TargetPosition' ([single]$Alvo); Esc-Tag 'HMI.GoTo.Position.On' $true }
 'stop'  { Esc-Tag 'HMI.Stop.On' $true }
 'zerar' { foreach($n in 'Home','GoTo.Position','Stop','GoToAllUp','GoToAllDown','Jog+','Jog-','EnableLevelAdjust','BypassLimit'){ Esc-Tag "HMI.$n.On" $false } }
}
1..6 | ForEach-Object { Estado; Start-Sleep -Milliseconds 500 }
"Locks: Home="+((Ler-Tag 'HMI.Home.Lock').Value)+" GoTo="+((Ler-Tag 'HMI.GoTo.Position.Lock').Value)+" Stop="+((Ler-Tag 'HMI.Stop.Lock').Value)

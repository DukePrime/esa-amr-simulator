param([string]$Cmd="goto",[double]$Alvo=100,[int]$Seg=8)
Add-Type -Path "C:\Program Files (x86)\Common Files\Siemens\PLCSIMADV\API\8.0\Siemens.Simatic.Simulation.Runtime.Api.x64.dll"
$i=[Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]::CreateInterface('AMR_Test')
$i.UpdateTagList([Siemens.Simatic.Simulation.Runtime.ETagListDetails]::IOMDB, $true)
$p='"FB - Lift_DB".instLift.'
function B($a){ '{0:X2}' -f $i.InputArea.ReadByte([uint32]$a) }
function Q($a){ '{0:X2}' -f $i.OutputArea.ReadByte([uint32]$a) }
if($Cmd -eq "home"){ $i.WriteBool($p+'HMI.Home.On',$true) } else { $i.WriteFloat($p+'HMI.GoTo.Data.TargetPosition',[single]$Alvo); $i.WriteBool($p+'HMI.GoTo.Position.On',$true) }
$t0=Get-Date
while(((Get-Date)-$t0).TotalSeconds -lt $Seg){
 "{0:N1}s SW={1}{2} CW={3}{4} TgtVel={5}{6}{7}{8} Cur={9:N1} Err={10:N1} Run={11} Fault={12}" -f ((Get-Date)-$t0).TotalSeconds,(B 3000),(B 3001),(Q 3000),(Q 3001),(Q 3002),(Q 3003),(Q 3004),(Q 3005),$i.Read($p+'HMI.ToHmi.CurrentPosition').Float,$i.Read($p+'HMI.ToHmi.PositionError').Float,$i.Read($p+'HMI.ToHmi.PositionRunning').Bool,$i.Read($p+'HMI.ToHmi.Fault').Bool
 Start-Sleep -Milliseconds 250 }
foreach($n in 'Home','GoTo.Position','Stop','GoToAllUp','GoToAllDown','Jog+','Jog-'){ $i.WriteBool($p+"HMI.$n.On",$false) }

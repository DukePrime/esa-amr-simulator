Add-Type -Path "C:\Program Files (x86)\Common Files\Siemens\PLCSIMADV\API\8.0\Siemens.Simatic.Simulation.Runtime.Api.x64.dll"
$i=[Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]::CreateInterface('AMR_Test')
$i.UpdateTagList([Siemens.Simatic.Simulation.Runtime.ETagListDetails]::IOMDB, $true)
$p='"FB - Lift_DB".instLift.'
function Alm { (('FL','FR','RL','RR')|ForEach-Object { $_+'='+$i.Read($p+$_+'.statAlarm.MessageHMIInt.Group01').Int64 }) -join ' ' }
function Q($a){ '{0:X2}' -f $i.OutputArea.ReadByte([uint32]$a) }
$i.WriteBool('Generals.Request.Reset.Status.REQ',$true); Start-Sleep -Milliseconds 2500; $i.WriteBool('Generals.Request.Reset.Status.REQ',$false); Start-Sleep -Milliseconds 800
"reset: "+(Alm)
$i.WriteFloat($p+'HMI.GoTo.Data.TargetPosition',[single]100); $i.WriteBool($p+'HMI.GoTo.Position.On',$true)
$t0=Get-Date
while(((Get-Date)-$t0).TotalSeconds -lt 6){
 "{0:N1}s CW={1}{2} V={3}{4}{5}{6} Alm[{7}] FLpos={8:N1} FLtgt={9:N1} FLvel={10:N2} PCrun={11}" -f ((Get-Date)-$t0).TotalSeconds,(Q 3000),(Q 3001),(Q 3002),(Q 3003),(Q 3004),(Q 3005),(Alm),$i.Read($p+'FL.HMI.CurrentPosition').Float,$i.Read($p+'FL.HMI.TargetPosition').Float,$i.Read($p+'FL.HMI.Velocity').Float,$i.Read($p+'FL.HMI.PositionControl').Bool
 Start-Sleep -Milliseconds 200 }
foreach($n in 'Home','GoTo.Position','Stop'){ $i.WriteBool($p+"HMI.$n.On",$false) }

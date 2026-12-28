# Forca Generals.Request.Reset.Status.REQ por ~2 s (reset de alarmes do FB - Lift original) e le os alarmes dos fusos.
Add-Type -Path "C:\Program Files (x86)\Common Files\Siemens\PLCSIMADV\API\8.0\Siemens.Simatic.Simulation.Runtime.Api.x64.dll"
$i=[Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]::CreateInterface('AMR_Test')
$i.UpdateTagList([Siemens.Simatic.Simulation.Runtime.ETagListDetails]::IOMDB, $true)
$p='"FB - Lift_DB".instLift.'
function Alm { (('FL','FR','RL','RR')|ForEach-Object { $_+'='+$i.Read($p+$_+'.statAlarm.MessageHMIInt.Group01').Int64 }) -join ' ' }
"antes: "+(Alm)
$i.WriteBool('Generals.Request.Reset.Status.REQ',$true); Start-Sleep -Milliseconds 2500
"durante: "+(Alm)
$i.WriteBool('Generals.Request.Reset.Status.REQ',$false); Start-Sleep -Milliseconds 1500
"depois: "+(Alm)

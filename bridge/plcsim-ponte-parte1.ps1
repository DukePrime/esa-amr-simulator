<#
  ESA - Ponte PLCSIM Advanced, PARTE 1 (teste da API, sem drive virtual)

  O QUE FAZ
    1. Acha a API do PLCSIM Advanced instalada no PC e carrega.
    2. Conecta SOMENTE à instância já existente "AMR_Test" (criada por você no painel do PLCSIM Advanced).
    3. Lê %QB1 e %QB2 (comando que o PLC envia ao módulo CAN).
    4. Escreve os mesmos valores em %IB1 e %IB2 (eco) e lê de volta para conferir.
    Serve para provar que a API alcança essa CPU e esses endereços. O drive virtual entra na PARTE 2.

  O QUE NÃO FAZ
    - Não cria, liga, desliga, para, coloca em RUN, remove ou altera a instância (nunca chama
      RegisterInstance, PowerOn, PowerOff, Run, Stop nem UnregisterInstance).
    - Não abre porta de rede nem fala com a internet. Só lê/escreve imagem de processo.
    - Recusa qualquer instância que não se chame AMR_Test.

  COMO PARAR
    Ctrl+C na janela, ou feche a janela. A instância continua como estava.

  Registro: a janela também grava um arquivo em .\logs\ (pasta ao lado deste script).
#>
param(
  [string]$Instance = 'AMR_Test',
  [int]$IntervalMs = 100
)

$ErrorActionPreference = 'Stop'
$AllowedInstance = 'AMR_Test'
if ($Instance -ne $AllowedInstance) {
  Write-Host "Recusado: este script só trabalha com a instância '$AllowedInstance'." -ForegroundColor Red
  exit 1
}

$logDir = Join-Path $PSScriptRoot 'logs'
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir | Out-Null }
$log = Join-Path $logDir ("parte1-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".txt")
Start-Transcript -Path $log | Out-Null

function Show-Step($n, $text) { Write-Host ""; Write-Host "[$n] $text" -ForegroundColor Cyan }

function Get-IoMethod($obj, $name) {
  $obj.GetType().GetMethods() | Where-Object { $_.Name -eq $name } |
    Sort-Object { $_.GetParameters().Count } | Select-Object -First 1
}

function Show-AreaMethods($label, $area) {
  Write-Host "  Métodos de $label (tipo $($area.GetType().FullName)):"
  $area.GetType().GetMethods() | Where-Object { $_.DeclaringType -ne [object] -and -not $_.IsSpecialName } | ForEach-Object {
    $p = ($_.GetParameters() | ForEach-Object { "$($_.ParameterType.Name) $($_.Name)" }) -join ', '
    Write-Host ("    {0} {1}({2})" -f $_.ReturnType.Name, $_.Name, $p)
  }
}

function Read-IoByte($area, [uint32]$offset) {
  $m = Get-IoMethod $area 'ReadByte'
  if (-not $m) { throw "ReadByte não existe nesta API. Veja a lista de métodos acima." }
  $args1 = New-Object object[] ($m.GetParameters().Count)
  $args1[0] = [uint32]$offset
  $ret = $m.Invoke($area, $args1)
  if ($ret -is [byte]) { return [byte]$ret }
  for ($i = 1; $i -lt $args1.Count; $i++) { if ($args1[$i] -is [byte]) { return [byte]$args1[$i] } }
  throw "ReadByte devolveu '$ret' (esperava um byte)."
}

function Write-IoByte($area, [uint32]$offset, [byte]$value) {
  $m = Get-IoMethod $area 'WriteByte'
  if (-not $m) { throw "WriteByte não existe nesta API. Veja a lista de métodos acima." }
  $ret = $m.Invoke($area, @([uint32]$offset, [byte]$value))
  if ($null -ne $ret -and "$ret" -ne 'OK') { throw "WriteByte(%$offset) devolveu '$ret'." }
}

try {
  Show-Step 1 'Procurando a API do PLCSIM Advanced'
  $roots = @("${env:ProgramFiles(x86)}\Common Files\Siemens\PLCSIMADV\API", "$env:ProgramFiles\Common Files\Siemens\PLCSIMADV\API") |
    Where-Object { Test-Path $_ }
  $dll = $null
  if ($roots) {
    $dll = Get-ChildItem -Path $roots -Recurse -Filter 'Siemens.Simatic.Simulation.Runtime.Api.x64.dll' -ErrorAction SilentlyContinue |
      Sort-Object FullName -Descending | Select-Object -First 1
  }
  if (-not $dll) { throw "Não achei Siemens.Simatic.Simulation.Runtime.Api.x64.dll em 'Common Files\Siemens\PLCSIMADV\API'." }
  Write-Host "  DLL: $($dll.FullName)"
  Add-Type -Path $dll.FullName
  $mgr = [Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]

  Show-Step 2 "Instâncias registradas no PLCSIM Advanced"
  $infos = $mgr::RegisteredInstanceInfo
  foreach ($i in $infos) { Write-Host "  - $($i.Name)  (ID $($i.ID))" }
  if (-not ($infos | Where-Object { $_.Name -eq $AllowedInstance })) {
    throw "A instância '$AllowedInstance' não está registrada. Crie no painel do PLCSIM Advanced (Instance name = AMR_Test)."
  }

  Show-Step 3 "Conectando à instância existente '$AllowedInstance' (sem criar nem alterar nada)"
  $inst = $mgr::CreateInterface($AllowedInstance)
  Write-Host "  Nome: $($inst.Name)   Estado: $($inst.OperatingState)"
  if ("$($inst.OperatingState)" -ne 'Run') { Write-Host "  AVISO: a CPU não está em RUN. A leitura/escrita pode não refletir o programa." -ForegroundColor Yellow }

  Show-Step 4 'Áreas de E/S disponíveis (para diagnóstico)'
  Show-AreaMethods 'OutputArea' $inst.OutputArea
  Show-AreaMethods 'InputArea' $inst.InputArea

  Show-Step 5 'Autoteste: escrever em %IB1/%IB2 e ler de volta'
  Write-IoByte $inst.InputArea 1 0xA5
  Write-IoByte $inst.InputArea 2 0x5A
  $b1 = Read-IoByte $inst.InputArea 1
  $b2 = Read-IoByte $inst.InputArea 2
  $okSelf = ($b1 -eq 0xA5 -and $b2 -eq 0x5A)
  Write-Host ("  Escrevi A5 5A, li {0:X2} {1:X2} -> {2}" -f $b1, $b2, $(if ($okSelf) { 'OK' } else { 'FALHOU (a CPU pode estar sobrescrevendo %IB1/%IB2)' }))

  Show-Step 6 'Eco contínuo: %QB1/%QB2 (PLC -> módulo) copiados para %IB1/%IB2. Ctrl+C para parar.'
  Write-Host "  Para ver mudar, altere %QB1/%QB2 no PLC (tabela de observação no TIA)."
  $last = $null
  while ($true) {
    $q1 = Read-IoByte $inst.OutputArea 1
    $q2 = Read-IoByte $inst.OutputArea 2
    Write-IoByte $inst.InputArea 1 $q1
    Write-IoByte $inst.InputArea 2 $q2
    $i1 = Read-IoByte $inst.InputArea 1
    $i2 = Read-IoByte $inst.InputArea 2
    $now = "{0:X2} {1:X2} / {2:X2} {3:X2}" -f $q1, $q2, $i1, $i2
    if ($now -ne $last) {
      $last = $now
      $ok = ($i1 -eq $q1 -and $i2 -eq $q2)
      Write-Host ("  {0}  QB1={1:X2} QB2={2:X2}  ->  IB1={3:X2} IB2={4:X2}  {5}" -f (Get-Date -Format 'HH:mm:ss'), $q1, $q2, $i1, $i2, $(if ($ok) { 'eco OK' } else { 'eco DIFERENTE' }))
    }
    Start-Sleep -Milliseconds $IntervalMs
  }
}
catch {
  Write-Host ""
  Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red
  Write-Host "(Tire um print desta janela ou envie o arquivo de registro: $log)"
}
finally {
  try { Stop-Transcript | Out-Null } catch {}
}

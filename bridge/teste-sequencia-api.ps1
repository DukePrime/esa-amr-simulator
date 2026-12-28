<#
  *** NÃO USE: teste inválido (25/12/2026). A CPU reescreve %QB; a escrita pela API não prevalece (ver docs/CRONOLOGIA.md). Mantido só como registro. ***

  ESA - Teste da sequência de partida 0006 -> 0007 -> 000F, com o comando vindo da API (NÃO do TIA).

  PARA QUE SERVE
    Repete, sem clicar no TIA, o teste que o usuário fez à mão com o Modify: escreve o controlword em
    %QB1 (byte baixo) e %QB2 (byte alto) da instância AMR_Test e confere o statusword que volta em
    %IB1/%IB2 (escrito pela ponte parte 2, a partir do drive virtual da página).
    ATENÇÃO: aqui o comando vem da API do PLCSIM Advanced, simulando o PLC. O caminho real pelo TIA
    (Modify) já foi mostrado nos prints do usuário.

  PRÉ-REQUISITOS (o script confere e para se faltar algum)
    - Ponte parte 2 rodando e página drive-virtual.html aberta e conectada (%IB1/%IB2 diferentes de 00 00).

  O QUE FAZ E NÃO FAZ
    - Só a instância AMR_Test. Só escreve %QB1 e %QB2 (sempre via OutputArea). Só lê %IB1/%IB2 e %QB1/%QB2.
    - Nunca cria, liga, para, coloca em RUN nem remove instâncias. Não altera a ponte.
    - No fim deixa %QB1/%QB2 em 00 00 (comando "cortar tensão").
  COMO PARAR: Ctrl+C. O bloco final tenta deixar %QB1/%QB2 em 00 00.
#>
param([string]$Instance = 'AMR_Test', [int]$StepMs = 600)
$ErrorActionPreference = 'Stop'
if ($Instance -ne 'AMR_Test') { Write-Host "Recusado: só a instância AMR_Test." -ForegroundColor Red; exit 1 }
$logDir = Join-Path $PSScriptRoot 'logs'
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir | Out-Null }
$log = Join-Path $logDir ("teste-sequencia-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".txt")
Start-Transcript -Path $log | Out-Null
$inst = $null
$results = @()
try {
  $dll = Get-ChildItem -Path "${env:ProgramFiles(x86)}\Common Files\Siemens\PLCSIMADV\API" -Recurse -Filter 'Siemens.Simatic.Simulation.Runtime.Api.x64.dll' -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
  if (-not $dll) { throw 'API do PLCSIM Advanced não encontrada.' }
  Add-Type -Path $dll.FullName
  $mgr = [Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]
  if (-not ($mgr::RegisteredInstanceInfo | Where-Object { $_.Name -eq 'AMR_Test' })) { throw 'Instância AMR_Test não registrada.' }
  $inst = $mgr::CreateInterface('AMR_Test')
  Write-Host "Instância $($inst.Name): $($inst.OperatingState)"
  if ("$($inst.OperatingState)" -ne 'Run') { throw 'A CPU não está em RUN.' }

  function Get-Sw { [int]$inst.InputArea.ReadByte([uint32]1) -bor ([int]$inst.InputArea.ReadByte([uint32]2) -shl 8) }
  function Set-Cw($cw) {
    $inst.OutputArea.WriteByte([uint32]1, [byte]($cw -band 0xFF))
    $inst.OutputArea.WriteByte([uint32]2, [byte](($cw -shr 8) -band 0xFF))
  }

  $sw0 = Get-Sw
  if ($sw0 -eq 0) { throw 'Statusword 0000 em %IB1/%IB2: a ponte parte 2 não está rodando ou a página não está conectada. Abra a ponte e conecte a página, depois rode de novo.' }
  Write-Host ("Estado inicial: statusword {0:X4} (página conectada)" -f $sw0)

  $steps = @(
    @{ cw = 0x0000; mask = 0x004F; want = 0x0040; name = 'cortar tensão (0000)  -> ligação bloqueada (0250)' },
    @{ cw = 0x0006; mask = 0x006F; want = 0x0021; name = 'pronto para ligar (0006) -> 0231' },
    @{ cw = 0x0007; mask = 0x006F; want = 0x0023; name = 'ligar (0007)           -> 0233' },
    @{ cw = 0x000F; mask = 0x006F; want = 0x0027; name = 'habilitar operação (000F) -> 0237 (0637 com alvo atingido)' }
  )
  foreach ($s in $steps) {
    Set-Cw $s.cw
    Start-Sleep -Milliseconds $StepMs
    $q1 = $inst.OutputArea.ReadByte([uint32]1); $q2 = $inst.OutputArea.ReadByte([uint32]2)
    $sw = Get-Sw
    $ok = (($sw -band $s.mask) -eq $s.want) -and ($q1 -eq ($s.cw -band 0xFF)) -and ($q2 -eq (($s.cw -shr 8) -band 0xFF))
    $line = "{0}  QB1={1:X2} QB2={2:X2} (escrito {3:X4})  ->  statusword {4:X4}  {5}" -f $s.name, $q1, $q2, $s.cw, $sw, $(if ($ok) { 'PASSOU' } else { 'FALHOU' })
    Write-Host $line -ForegroundColor $(if ($ok) { 'Green' } else { 'Red' })
    $results += $ok
  }
  Write-Host ""
  if ($results -contains $false) { Write-Host "RESULTADO: FALHOU em pelo menos um passo." -ForegroundColor Red }
  else { Write-Host "RESULTADO: PASSOU nos 4 passos (comando vindo da API, não do TIA)." -ForegroundColor Green }
}
catch { Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red }
finally {
  try { if ($inst) { $inst.OutputArea.WriteByte([uint32]1, [byte]0); $inst.OutputArea.WriteByte([uint32]2, [byte]0); Write-Host "Final: %QB1/%QB2 = 00 00." } } catch {}
  try { Stop-Transcript | Out-Null } catch {}
}

<#
  ESA - Ponte PLCSIM Advanced, PARTE 2 (liga o PLC ao drive virtual)

  COMO FUNCIONA
    A página drive-virtual.html (aberta do seu disco, duplo clique) fala com este script por HTTP em
    127.0.0.1:8402. A cada ~50 ms:
      página -> ponte : statusword do drive virtual (6041)
      ponte  -> PLC   : escreve %IB1 (byte menos significativo) e %IB2 (mais significativo)
      PLC    -> ponte : lê %QB1 (byte menos significativo) e %QB2 (mais significativo) = controlword (6040)
      ponte  -> página: devolve o controlword, que a página aplica ao drive virtual
    Ex.: o PLC escreve 0F em %QB1 e 00 em %QB2 = controlword 000F. O drive responde 0237 = %IB1 37, %IB2 02.

  SEM RESPOSTA
    Se a página fechar/travar por mais de 3 s, ou se o drive virtual estiver com a falha "sem resposta",
    o PLC recebe statusword 0000 (valor que não existe na máquina de estados CiA 402). Ao parar o script
    com Ctrl+C ele também escreve 0000 antes de sair. Se a janela for morta à força, %IB1/%IB2 ficam
    com o último valor: use Ctrl+C.

  SEGURANÇA
    - Escuta SOMENTE em 127.0.0.1 (esta máquina). Confere que quem chama é local, que o cabeçalho Host é
      127.0.0.1/localhost e que a origem é a página aberta do disco (Origin "null") ou localhost.
    - Só trabalha com a instância AMR_Test e só nos bytes %QB1/%QB2 (lê) e %IB1/%IB2 (escreve).
    - Nunca cria, liga, para, coloca em RUN nem remove instâncias.

  COMO PARAR: Ctrl+C na janela (ou feche a janela). A instância continua como estava.
#>
param(
  [string]$Instance = 'AMR_Test',
  [int]$Port = 8402,
  [int]$TimeoutMs = 3000
)

$ErrorActionPreference = 'Stop'
$AllowedInstance = 'AMR_Test'
if ($Instance -ne $AllowedInstance) { Write-Host "Recusado: este script só trabalha com a instância '$AllowedInstance'." -ForegroundColor Red; exit 1 }

$logDir = Join-Path $PSScriptRoot 'logs'
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir | Out-Null }
$log = Join-Path $logDir ("parte2-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".txt")
Start-Transcript -Path $log | Out-Null

$listener = $null
$inst = $null

function Write-Status($sw) {
  $inst.InputArea.WriteByte([uint32]1, [byte]($sw -band 0xFF))
  $inst.InputArea.WriteByte([uint32]2, [byte](($sw -shr 8) -band 0xFF))
}

function Send-Json($ctx, $status, $obj, $origin) {
  $json = ConvertTo-Json $obj -Compress
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
  $ctx.Response.StatusCode = $status
  $ctx.Response.ContentType = 'application/json'
  if ($origin) { $ctx.Response.AddHeader('Access-Control-Allow-Origin', $origin); $ctx.Response.AddHeader('Vary', 'Origin') }
  $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
  $ctx.Response.Close()
}

function Test-Local($ctx) {
  $req = $ctx.Request
  if (-not [System.Net.IPAddress]::IsLoopback($req.RemoteEndPoint.Address)) { return 'chamada que não é local' }
  $h = $req.Headers['Host']
  if ($h -ne "127.0.0.1:$Port" -and $h -ne "localhost:$Port") { return "Host não permitido ($h)" }
  $o = $req.Headers['Origin']
  if ($o -and $o -ne 'null' -and $o -notmatch '^http://(127\.0\.0\.1|localhost)(:\d+)?$') { return "origem não permitida ($o)" }
  return $null
}

try {
  Write-Host "Ponte ESA - parte 2. Para parar: Ctrl+C." -ForegroundColor Cyan
  $dll = Get-ChildItem -Path @("${env:ProgramFiles(x86)}\Common Files\Siemens\PLCSIMADV\API") -Recurse -Filter 'Siemens.Simatic.Simulation.Runtime.Api.x64.dll' -ErrorAction SilentlyContinue |
    Sort-Object FullName -Descending | Select-Object -First 1
  if (-not $dll) { throw "Não achei a API do PLCSIM Advanced (Siemens.Simatic.Simulation.Runtime.Api.x64.dll)." }
  Add-Type -Path $dll.FullName
  $mgr = [Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]
  if (-not ($mgr::RegisteredInstanceInfo | Where-Object { $_.Name -eq $AllowedInstance })) { throw "A instância '$AllowedInstance' não está registrada no PLCSIM Advanced." }
  $inst = $mgr::CreateInterface($AllowedInstance)
  Write-Host "Instância $($inst.Name): $($inst.OperatingState)"
  if ("$($inst.OperatingState)" -ne 'Run') { Write-Host "AVISO: a CPU não está em RUN." -ForegroundColor Yellow }

  Write-Status 0   # começa dizendo "sem resposta" até a página conectar
  $listener = New-Object System.Net.HttpListener
  $listener.Prefixes.Add("http://127.0.0.1:$Port/")
  $listener.Start()
  Write-Host "Escutando em http://127.0.0.1:$Port/ (somente esta máquina)."
  Write-Host "Abra dist\drive-virtual.html do disco, clique em 'Conectar ao PLC' no painel da ponte." -ForegroundColor Green

  $pending = $listener.GetContextAsync()
  $linked = $false
  $lastPost = [DateTime]::MinValue
  $lastLine = ''
  while ($true) {
    if ($pending.Wait(100)) {
      $ctx = $pending.Result
      $pending = $listener.GetContextAsync()
      try {
        $why = Test-Local $ctx
        $origin = $ctx.Request.Headers['Origin']
        if ($why) {
          Write-Host "  Recusado: $why" -ForegroundColor Yellow
          Send-Json $ctx 403 @{ error = $why } $null
          continue
        }
        $path = $ctx.Request.Url.AbsolutePath
        if ($ctx.Request.HttpMethod -eq 'OPTIONS') {
          $ctx.Response.StatusCode = 204
          if ($origin) { $ctx.Response.AddHeader('Access-Control-Allow-Origin', $origin) }
          $ctx.Response.AddHeader('Access-Control-Allow-Headers', 'content-type')
          $ctx.Response.AddHeader('Access-Control-Allow-Private-Network', 'true')
          $ctx.Response.Close()
        }
        elseif ($path -eq '/status' -and $ctx.Request.HttpMethod -eq 'GET') {
          Send-Json $ctx 200 @{ ok = $true; instance = $inst.Name; plc = "$($inst.OperatingState)" } $origin
        }
        elseif ($path -eq '/io' -and $ctx.Request.HttpMethod -eq 'POST') {
          $body = (New-Object System.IO.StreamReader($ctx.Request.InputStream, [System.Text.Encoding]::UTF8)).ReadToEnd()
          $msg = ConvertFrom-Json $body
          $sw = 0
          if ($null -ne $msg.sw) { $sw = [int]$msg.sw -band 0xFFFF }   # sw nulo = drive sem resposta = 0000
          Write-Status $sw
          $qb1 = $inst.OutputArea.ReadByte([uint32]1)
          $qb2 = $inst.OutputArea.ReadByte([uint32]2)
          $lastPost = Get-Date
          if (-not $linked) { $linked = $true; Write-Host "  Página conectada." -ForegroundColor Green }
          Send-Json $ctx 200 @{ qb = @([int]$qb1, [int]$qb2); ib = @(($sw -band 0xFF), (($sw -shr 8) -band 0xFF)); plc = "$($inst.OperatingState)"; instance = $inst.Name } $origin
          $line = ("PLC->drive cw={0:X4} (QB1={1:X2} QB2={2:X2})   drive->PLC sw={3:X4} (IB1={4:X2} IB2={5:X2}){6}" -f (([int]$qb2 -shl 8) -bor [int]$qb1), $qb1, $qb2, $sw, ($sw -band 0xFF), (($sw -shr 8) -band 0xFF), $(if ($null -eq $msg.sw) { '  [drive sem resposta]' } else { '' }))
          if ($line -ne $lastLine) { $lastLine = $line; Write-Host ("  {0}  {1}" -f (Get-Date -Format 'HH:mm:ss'), $line) }
        }
        else { Send-Json $ctx 404 @{ error = 'não existe' } $origin }
      }
      catch { Write-Host "  Erro ao tratar chamada: $($_.Exception.Message)" -ForegroundColor Yellow; try { $ctx.Response.Abort() } catch {} }
    }
    if ($linked -and ((Get-Date) - $lastPost).TotalMilliseconds -gt $TimeoutMs) {
      $linked = $false
      Write-Status 0
      $lastLine = ''
      Write-Host ("  {0}  Página parou de responder: PLC recebe statusword 0000 (sem resposta)." -f (Get-Date -Format 'HH:mm:ss')) -ForegroundColor Yellow
    }
  }
}
catch {
  Write-Host ""
  Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red
  Write-Host "(Envie um print desta janela ou o arquivo: $log)"
}
finally {
  try { if ($inst) { Write-Status 0; Write-Host "Saindo: %IB1/%IB2 = 00 00 (sem resposta)." } } catch {}
  try { if ($listener) { $listener.Stop(); $listener.Close() } } catch {}
  try { Stop-Transcript | Out-Null } catch {}
}

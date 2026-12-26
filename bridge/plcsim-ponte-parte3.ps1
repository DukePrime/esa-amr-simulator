<#
  ESA - Ponte PLCSIM Advanced, PARTE 3 (mapa real do AMR, 4 drives TL1-TL4 = M1-M4)

  COMO FUNCIONA
    A página drive-virtual.html (aberta do disco) fala com este script por HTTP em 127.0.0.1:8402.
    A cada ~50 ms:
      página -> ponte : 48 bytes de entrada (4 drives x 12 B: StatusWord, velocidade, erro, corrente, temperatura) + opcional 8 bytes dos encoders de direção simulados (v4)
      ponte  -> PLC   : escreve %IB1..%IB48 (e %IB49..%IB56 se vierem os encoders)
      PLC    -> ponte : lê %QB1..%QB64 (4 drives x 16 B: ControlWord, velocidade em pulsos/s, modo, cópia do modo, aceleração, desaceleração)
      ponte  -> página: devolve os 64 bytes, que a página aplica aos drives virtuais.
    Endereços no módulo de teste (início 0, byte 0 = Manager): drive i (0..3): Q = 1+16*i, I = 1+12*i.
    O AMR real usa 2000.. (decisão de projeto: no teste começa no byte 1).

  SEM RESPOSTA
    Se a página fechar/travar por mais de 3 s, ou se um drive virtual estiver "sem resposta", o PLC recebe os
    12 bytes daquele drive zerados (statusword 0000, valor que não existe no CiA 402). Ctrl+C zera tudo antes de sair.

  SEGURANÇA
    - Escuta SOMENTE em 127.0.0.1; confere chamada local, cabeçalho Host e origem (null ou localhost).
    - Só trabalha com a instância AMR_Test, só lê %QB1..64 e só escreve %IB1..56 (48 dos drives + 8 dos encoders de direção simulados) e o contador de vida %IB63 (recurso só do simulador, fora dos bytes dos drives).
    - Nunca cria, liga, para, coloca em RUN nem remove instâncias.

  COMO PARAR: Ctrl+C na janela. A instância continua como estava.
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
$log = Join-Path $logDir ("parte3-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".txt")
Start-Transcript -Path $log | Out-Null

$listener = $null
$inst = $null

function Write-Inputs($bytes) {
  for ($k = 0; $k -lt $bytes.Count; $k++) { $inst.InputArea.WriteByte([uint32](1 + $k), [byte]($bytes[$k] -band 0xFF)) }
}
$script:hb = 0
function Write-Heartbeat() {
  # contador de vida da ponte em %IB63 (1..255): se parar de mudar, o CLP entende que a ponte morreu (Erro 5)
  $script:hb = ($script:hb % 255) + 1
  $inst.InputArea.WriteByte([uint32]63, [byte]$script:hb)
}
function Read-Outputs() {
  $q = New-Object 'int[]' 64
  for ($k = 0; $k -lt 64; $k++) { $q[$k] = [int]$inst.OutputArea.ReadByte([uint32](1 + $k)) }
  return $q
}
$zeros = @(0) * 56   # %IB1..56: 48 B dos drives + 8 B dos encoders de direção simulados (v4)
$script:activeId = $null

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
  Write-Host "Ponte ESA - parte 3 (mapa real, 4 drives). Para parar: Ctrl+C." -ForegroundColor Cyan
  $dll = Get-ChildItem -Path @("${env:ProgramFiles(x86)}\Common Files\Siemens\PLCSIMADV\API") -Recurse -Filter 'Siemens.Simatic.Simulation.Runtime.Api.x64.dll' -ErrorAction SilentlyContinue |
    Sort-Object FullName -Descending | Select-Object -First 1
  if (-not $dll) { throw "Não achei a API do PLCSIM Advanced (Siemens.Simatic.Simulation.Runtime.Api.x64.dll)." }
  Add-Type -Path $dll.FullName
  $mgr = [Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]
  if (-not ($mgr::RegisteredInstanceInfo | Where-Object { $_.Name -eq $AllowedInstance })) { throw "A instância '$AllowedInstance' não está registrada no PLCSIM Advanced." }
  $inst = $mgr::CreateInterface($AllowedInstance)
  Write-Host "Instância $($inst.Name): $($inst.OperatingState)"
  if ("$($inst.OperatingState)" -ne 'Run') { Write-Host "AVISO: a CPU não está em RUN." -ForegroundColor Yellow }

  Write-Inputs $zeros   # começa dizendo "sem resposta" até a página conectar
  $listener = New-Object System.Net.HttpListener
  $listener.Prefixes.Add("http://127.0.0.1:$Port/")
  $listener.Start()
  Write-Host "Escutando em http://127.0.0.1:$Port/ (somente esta máquina)."
  Write-Host "Abra http://127.0.0.1:$Port/ no navegador (a ponte entrega a página) e clique em 'Conectar ao PLC'." -ForegroundColor Green

  $pending = $listener.GetContextAsync()
  $linked = $false
  $lastPost = [DateTime]::MinValue
  $lastLine = ''
  while ($true) {
    Write-Heartbeat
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
        elseif (($path -eq '/' -or $path -eq '/drive-virtual.html') -and $ctx.Request.HttpMethod -eq 'GET') {
          # Serve a página a partir da própria ponte: mesma origem, sem pedir permissão de rede local ao navegador.
          $htmlFile = Join-Path $PSScriptRoot 'drive-virtual.html'
          if (Test-Path $htmlFile) {
            $bytes = [System.IO.File]::ReadAllBytes($htmlFile)
            $ctx.Response.StatusCode = 200
            $ctx.Response.ContentType = 'text/html; charset=utf-8'
            $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
            $ctx.Response.Close()
          } else { Send-Json $ctx 404 @{ error = 'drive-virtual.html não está na pasta da ponte' } $origin }
        }
        elseif ($path -eq '/status' -and $ctx.Request.HttpMethod -eq 'GET') {
          Send-Json $ctx 200 @{ ok = $true; instance = $inst.Name; plc = "$($inst.OperatingState)" } $origin
        }
        elseif ($path -eq '/io4' -and $ctx.Request.HttpMethod -eq 'POST') {
          $body = (New-Object System.IO.StreamReader($ctx.Request.InputStream, [System.Text.Encoding]::UTF8)).ReadToEnd()
          $msg = ConvertFrom-Json $body
          $ib = @($msg.i)
          # Página única: outra página só assume se a anterior ficou 3 s sem falar (evita dois conjuntos de drives virtuais).
          $pageId = [string]$msg.id
          if ($script:activeId -and $pageId -ne $script:activeId -and ((Get-Date) - $lastPost).TotalMilliseconds -lt $TimeoutMs -and ($msg.take -ne $true)) {
            Send-Json $ctx 409 @{ error = 'outra página já está conectada à ponte; feche-a antes' } $origin; continue
          }
          if ($script:activeId -and $pageId -ne $script:activeId) { Write-Host '  Outra página assumiu a ponte (Usar esta página).' -ForegroundColor Yellow }
          $script:activeId = $pageId
          if (($ib.Count -ne 48) -and ($ib.Count -ne 56)) { Send-Json $ctx 400 @{ error = 'esperava 48 ou 56 bytes em i' } $origin; continue }
          Write-Inputs $ib
          $q = @(Read-Outputs | ForEach-Object { [int]$_ })   # vetor simples (evita o JSON {value,Count} do PowerShell 5.1)
          $lastPost = Get-Date
          if (-not $linked) { $linked = $true; Write-Host "  Página conectada." -ForegroundColor Green }
          Send-Json $ctx 200 @{ q = $q; plc = "$($inst.OperatingState)"; instance = $inst.Name } $origin
          $line = ''
          for ($d = 0; $d -lt 4; $d++) {
            $cw = $q[16*$d] -bor ($q[16*$d+1] -shl 8)
            $tv = $q[16*$d+2] -bor ($q[16*$d+3] -shl 8) -bor ($q[16*$d+4] -shl 16) -bor ($q[16*$d+5] -shl 24)
            if ($tv -ge 2147483648) { $tv -= 4294967296 }
            $sw = $ib[12*$d] -bor ($ib[12*$d+1] -shl 8)
            $line += ("TL{0}: cw={1:X4} v={2} modo={3} | sw={4:X4}   " -f ($d+1), $cw, $tv, $q[16*$d+6], $sw)
          }
          if ($line -ne $lastLine) { $lastLine = $line; Write-Host ("  {0}  {1}" -f (Get-Date -Format 'HH:mm:ss'), $line) }
        }
        else { Send-Json $ctx 404 @{ error = 'não existe' } $origin }
      }
      catch { Write-Host "  Erro ao tratar chamada: $($_.Exception.Message)" -ForegroundColor Yellow; try { $ctx.Response.Abort() } catch {} }
    }
    if ($linked -and ((Get-Date) - $lastPost).TotalMilliseconds -gt $TimeoutMs) {
      $linked = $false
      Write-Inputs $zeros
      $lastLine = ''
      Write-Host ("  {0}  Página parou de responder: PLC recebe todas as entradas em 00 (sem resposta)." -f (Get-Date -Format 'HH:mm:ss')) -ForegroundColor Yellow
    }
  }
}
catch {
  Write-Host ""
  Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red
  Write-Host "(Envie um print desta janela ou o arquivo: $log)"
}
finally {
  try { if ($inst) { Write-Inputs $zeros; Write-Host "Saindo: %IB1..%IB56 = 00 (sem resposta)." } } catch {}
  try { if ($listener) { $listener.Stop(); $listener.Close() } } catch {}
  try { Stop-Transcript | Out-Null } catch {}
}

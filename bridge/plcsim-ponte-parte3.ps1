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

  BATERIA VIRTUAL (v8, 27/12/2026, autorizado pelo usuário: "pode alterar a ponte")
    Rota extra POST /bateria, usada pela aba Energia do Godot (desligada por padrão no Godot).
      Godot -> ponte : 81 bytes ({"i":[...]}): [0] = %IB3999, [1..80] = %IB4000..4079 (módulo CM CAN, bytes do BMS)
      ponte -> PLC   : escreve SOMENTE %IB3999..%IB4079
      PLC   -> ponte : lê SOMENTE %QB4000..%QB4007 (BMS_Outputs) e devolve em {"q":[8 bytes]}
    Sem chamada por 3 s, zera %IB3999..4079 (BMS "sem resposta"). Ctrl+C também zera. Não toca nos bytes dos drives.
    NÃO VALIDADO: nunca testado ao vivo antes de 27/12/2026.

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
# ---- Bateria virtual (v8): só %IB3999..4079 (escreve) e %QB4000..4007 (lê) ----
$BatInStart = 3999; $BatInCount = 81; $BatOutStart = 4000; $BatOutCount = 8
$script:batLast = [DateTime]::MinValue; $script:batLinked = $false
function Write-Bat($bytes) {
  for ($k = 0; $k -lt $BatInCount; $k++) { $inst.InputArea.WriteByte([uint32]($BatInStart + $k), [byte]($bytes[$k] -band 0xFF)) }
}
function Read-BatOut() {
  $q = New-Object 'int[]' $BatOutCount
  for ($k = 0; $k -lt $BatOutCount; $k++) { $q[$k] = [int]$inst.OutputArea.ReadByte([uint32]($BatOutStart + $k)) }
  return $q
}
# ---- Elevação virtual (v9): escreve %IB3000..3067 (68 B) e lê %QB3000..3063 (64 B). Godot faz o papel dos drives TL5..TL8 ----
$ElvInStart = 3000; $ElvInCount = 68; $ElvOutStart = 3000; $ElvOutCount = 64
$script:elvLast = [DateTime]::MinValue; $script:elvLinked = $false
function Write-Elv($bytes) {
  for ($k = 0; $k -lt $ElvInCount; $k++) { $inst.InputArea.WriteByte([uint32]($ElvInStart + $k), [byte]($bytes[$k] -band 0xFF)) }
}
function Read-ElvOut() {
  $q = New-Object 'int[]' $ElvOutCount
  for ($k = 0; $k -lt $ElvOutCount; $k++) { $q[$k] = [int]$inst.OutputArea.ReadByte([uint32]($ElvOutStart + $k)) }
  return $q
}
function Read-Outputs() {
  $q = New-Object 'int[]' 64
  for ($k = 0; $k -lt 64; $k++) { $q[$k] = [int]$inst.OutputArea.ReadByte([uint32](1 + $k)) }
  return $q
}

# ---- Painel de operação do SIMULADOR (v4c): lê/escreve comandos na DB_Drives_Real (só AMR_Test). O PLC continua no comando. ----
function PTag($d, $n, $q) { $d = [int]$d; $db = if ($d -lt 0) { 'DB_Movimento_Cmd' } else { 'DB_Drives_Real' }; $nm = if ($d -gt 0) { "TL${d}_$n" } else { $n }; if ($q) { "`"$db`".$nm" } else { "$db.$nm" } }
# Depois de reiniciar o PC ou baixar o programa, a lista de tags da instância fica vazia (erro NotUpToDate).
# UpdateTagList só LÊ os símbolos do programa carregado; não muda o estado da CPU.
function Update-Tags { try { $inst.UpdateTagList() } catch { $inst.UpdateTagList([Siemens.Simatic.Simulation.Runtime.ETagListDetails]::IOMDB, $true) } }
function PRd($kind, $d, $n) {
  try { return PRd1 $kind $d $n } catch { if ("$_" -notmatch 'NotUpToDate|DoesNotExist') { throw }; Update-Tags; return PRd1 $kind $d $n }
}
function PRd1($kind, $d, $n) {
  foreach ($q in @($false, $true)) {
    try { switch ($kind) { 'i16' { return [int]$inst.ReadInt16((PTag $d $n $q)) } 'i32' { return [int]$inst.ReadInt32((PTag $d $n $q)) } 'f' { return [double]$inst.ReadFloat((PTag $d $n $q)) } 'b' { return [bool]$inst.ReadBool((PTag $d $n $q)) } } } catch { $err = $_ }
  }
  throw $err
}
function PWr($kind, $d, $n, $v) {
  try { PWr1 $kind $d $n $v } catch { if ("$_" -notmatch 'NotUpToDate|DoesNotExist') { throw }; Update-Tags; PWr1 $kind $d $n $v }
}
function PWr1($kind, $d, $n, $v) {
  foreach ($q in @($false, $true)) {
    try { switch ($kind) { 'i16' { $inst.WriteInt16((PTag $d $n $q), [int16]$v) } 'f' { $inst.WriteFloat((PTag $d $n $q), [single]$v) } 'b' { $inst.WriteBool((PTag $d $n $q), [bool]$v) } }; return } catch { $err = $_ }
  }
  throw $err
}
function SleepHb($ms) { $t = 0; while ($t -lt $ms) { Start-Sleep -Milliseconds 50; Write-Heartbeat; $t += 50 } }
# Movimento do AMR: blocos originais (LSimoveC) no PLC, comandados pela DB_Movimento_Cmd (vNormX/Y/A de -1 a 1).
# $d = -1 endereça essa DB. Com programa antigo as tags não existem.
function Mov-Ativo { try { return [bool](PRd 'b' -1 'Habilitar') } catch { return $false } }
function Set-MovimentoOff { try { foreach ($n in 'vNormX', 'vNormY', 'vNormA') { PWr 'f' -1 $n 0 }; PWr 'b' -1 'Habilitar' $false } catch { } }
function Sai-DoMovimento {
  if (-not (Mov-Ativo)) { return }
  Set-MovimentoOff; SleepHb 200
  foreach ($d in 2, 4) { PWr 'f' $d 'AnguloAlvoGraus' (PRd 'f' $d 'AnguloGraus'); PWr 'b' $d 'ControleAngulo' $true }
  foreach ($d in 1..4) { PWr 'i16' $d 'VelocidadeRpm' 0; PWr 'b' $d 'Parar' $false; PWr 'b' $d 'Iniciar' $false }
  SleepHb 200
  foreach ($d in 1..4) { PWr 'b' $d 'Iniciar' $true }
  SleepHb 700
}
function Painel-Status() {
  $tl = @()
  foreach ($d in 1..4) {
    $o = [ordered]@{ tl = $d; estado = (PRd 'i16' $d 'Estado'); erro = (PRd 'i16' $d 'Erro'); rpm = (PRd 'i16' $d 'VelocidadeRpm'); velRealPps = (PRd 'i32' $d 'VelocidadeRealPps') }
    if ($d -eq 2 -or $d -eq 4) { $o.angulo = [math]::Round((PRd 'f' $d 'AnguloGraus'), 2); $o.alvo = [math]::Round((PRd 'f' $d 'AnguloAlvoGraus'), 2); $o.controle = (PRd 'b' $d 'ControleAngulo') }
    $tl += $o
  }
  $veiculo = $null
  try { $veiculo = @{ ativo = (PRd 'b' -1 'Habilitar'); x = [math]::Round((PRd 'f' -1 'vNormX'), 3); y = [math]::Round((PRd 'f' -1 'vNormY'), 3); a = [math]::Round((PRd 'f' -1 'vNormA'), 3); erro = (PRd 'b' -1 'Erro') } } catch { }
  return @{ tl = $tl; ponteOk = (PRd 'b' 0 'Ponte_Ok'); veiculo = $veiculo }
}
function Painel-Cmd($m) {
  $acao = [string]$m.acao
  switch ($acao) {
    'ligar' {
      $st = Painel-Status
      if (@($st.tl | Where-Object { $_.estado -eq 90 }).Count -gt 0) { return @{ ok = $false; msg = 'Há drive bloqueado por erro: clique em Reconhecer falha antes de Ligar.' } }
      foreach ($d in 1..4) { PWr 'i16' $d 'VelocidadeRpm' 0; PWr 'b' $d 'Parar' $false; PWr 'b' $d 'Iniciar' $false }
      foreach ($t in $st.tl) { if ($t.tl -eq 2 -or $t.tl -eq 4) { PWr 'f' $t.tl 'AnguloAlvoGraus' $t.angulo; PWr 'b' $t.tl 'ControleAngulo' $true } }   # Ligar não gira a direção: alvo = ângulo atual
      SleepHb 200
      foreach ($d in 1..4) { PWr 'b' $d 'Iniciar' $true }   # nova borda de Iniciar
      PWr 'b' -1 'Manual' $true; PWr 'b' -1 'Habilitar' $true   # programa novo: o FB_Movimento_AMR escreve Iniciar/Parar dos drives a partir de Habilitar (vNorm = 0 até o 'mover')
      return @{ ok = $true; msg = 'Ligando os 4 drives.' }
    }
    'parar' {
      Set-MovimentoOff
      SleepHb 200
      foreach ($d in 1..4) { PWr 'i16' $d 'VelocidadeRpm' 0 }
      foreach ($d in 2, 4) { PWr 'b' $d 'ControleAngulo' $false }
      foreach ($d in 1..4) { PWr 'b' $d 'Parar' $true; PWr 'b' $d 'Iniciar' $false }
      return @{ ok = $true; msg = 'Parando os 4 drives.' }
    }
    'reconhecer' {
      Set-MovimentoOff
      SleepHb 200
      foreach ($d in 1..4) { PWr 'b' $d 'Iniciar' $false; PWr 'b' $d 'Parar' $false; PWr 'b' $d 'ReconhecerFalha' $true }
      SleepHb 700
      foreach ($d in 1..4) { PWr 'b' $d 'ReconhecerFalha' $false }
      return @{ ok = $true; msg = 'Falha reconhecida. Agora clique em Ligar.' }
    }
    'velocidade' {
      Sai-DoMovimento
      $rpm = [int][math]::Max(-2130, [math]::Min(2130, [double]$m.rpm))
      foreach ($d in 1, 3) { PWr 'i16' $d 'VelocidadeRpm' $rpm }
      return @{ ok = $true; msg = "Velocidade de tração: $rpm rpm." }
    }
    'angulo' {
      Sai-DoMovimento
      $f = [math]::Max(-90.0, [math]::Min(90.0, [double]$m.frente)); $t = [math]::Max(-90.0, [math]::Min(90.0, [double]$m.tras))
      PWr 'f' 2 'AnguloAlvoGraus' $f; PWr 'f' 4 'AnguloAlvoGraus' $t
      foreach ($d in 2, 4) { PWr 'b' $d 'ControleAngulo' $true }
      return @{ ok = $true; msg = "Ângulo pedido: frente ${f} graus, trás ${t} graus." }
    }
    'testarFimDeCurso' {
      # Ensaio didático: gira a direção dianteira para a esquerda sem o controle de ângulo, até passar de 90 graus (programa v5).
      if ((PRd 'i16' 2 'Estado') -ne 40) { return @{ ok = $false; msg = 'Ligue os drives antes de testar o fim de curso.' } }
      Sai-DoMovimento
      PWr 'b' 2 'ControleAngulo' $false; PWr 'i16' 2 'VelocidadeRpm' 200
      return @{ ok = $true; msg = 'Testando: a direção dianteira vai passar de 90 graus e o PLC deve gerar erro 6.' }
    }
    'mover' {
      # Comando do veículo para os blocos originais. x, y em m/s e a em graus/s; a DB recebe -1..1 (500 / 350 mm/s e 25 graus/s, modo manual do AMR).
      $st = Painel-Status
      if ($null -eq $st.veiculo) { return @{ ok = $false; msg = 'O PLC não tem a DB_Movimento_Cmd: baixe o programa novo no TIA.' } }
      if (@($st.tl | Where-Object { $_.estado -ne 40 }).Count -gt 0) { return @{ ok = $false; msg = 'Ligue os 4 drives antes de mover o AMR.' } }
      # -1.0 / 1.0 (double): com -1 e 1 inteiros o PowerShell escolhe Min(int,int) e arredonda 0,6 para 1 e 0,4 para 0.
      $x = [math]::Max(-1.0, [math]::Min(1.0, [double]$m.x / 0.5)); $y = [math]::Max(-1.0, [math]::Min(1.0, [double]$m.y / 0.35)); $a = [math]::Max(-1.0, [math]::Min(1.0, [double]$m.a / 25.0))
      PWr 'f' -1 'vNormX' $x; PWr 'f' -1 'vNormY' $y; PWr 'f' -1 'vNormA' $a
      PWr 'b' -1 'Habilitar' $true
      return @{ ok = $true; msg = ('Movimento: frente {0} m/s, lado {1} m/s, giro {2} graus/s.' -f $m.x, $m.y, $m.a) }
    }
    default { return @{ ok = $false; msg = "Comando desconhecido: $acao" } }
  }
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

  try { Update-Tags; Write-Host "Lista de tags do programa atualizada." }
  catch { Write-Host "AVISO: não atualizei a lista de tags: $($_.Exception.Message)" -ForegroundColor Yellow }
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
        elseif ($path -eq '/modelo/amr-leve.glb' -and $ctx.Request.HttpMethod -eq 'GET') {
          # Modelo 3D leve do AMR (opcional): arquivo amr-leve.glb na mesma pasta da ponte.
          $glbFile = Join-Path $PSScriptRoot 'amr-leve.glb'
          if (Test-Path $glbFile) {
            $bytes = [System.IO.File]::ReadAllBytes($glbFile)
            $ctx.Response.StatusCode = 200
            $ctx.Response.ContentType = 'model/gltf-binary'
            try { $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length) } catch { }  # navegador pode cancelar o pedido
            try { $ctx.Response.Close() } catch { }
          } else { Send-Json $ctx 404 @{ error = 'amr-leve.glb não está na pasta da ponte' } $origin }
        }
        elseif ($path -eq '/status' -and $ctx.Request.HttpMethod -eq 'GET') {
          Send-Json $ctx 200 @{ ok = $true; instance = $inst.Name; plc = "$($inst.OperatingState)" } $origin
        }
        elseif ($path -eq '/painel' -and $ctx.Request.HttpMethod -eq 'GET') {
          try { Send-Json $ctx 200 (Painel-Status) $origin } catch { Send-Json $ctx 500 @{ error = "DB sem os campos do painel (programa v4 no PLC?): $($_.Exception.Message)" } $origin }
        }
        elseif ($path -eq '/cmd' -and $ctx.Request.HttpMethod -eq 'POST') {
          $cbody = (New-Object System.IO.StreamReader($ctx.Request.InputStream, [System.Text.Encoding]::UTF8)).ReadToEnd()
          $cmsg = ConvertFrom-Json $cbody
          if ($script:activeId -and [string]$cmsg.id -ne $script:activeId) { Send-Json $ctx 409 @{ error = 'comando de página que não é a conectada' } $origin; continue }
          try { $r = Painel-Cmd $cmsg; Write-Host ("  {0}  Painel: {1} -> {2}" -f (Get-Date -Format 'HH:mm:ss'), $cmsg.acao, $r.msg); Send-Json $ctx 200 $r $origin }
          catch { Send-Json $ctx 500 @{ ok = $false; error = $_.Exception.Message } $origin }
        }
        elseif ($path -eq '/bateria' -and $ctx.Request.HttpMethod -eq 'POST') {
          # Bateria virtual (Godot, aba Energia). Independe da página dos drives; não mexe nos bytes deles.
          $bbody = (New-Object System.IO.StreamReader($ctx.Request.InputStream, [System.Text.Encoding]::UTF8)).ReadToEnd()
          $bmsg = ConvertFrom-Json $bbody
          $bi = @($bmsg.i)
          if ($bi.Count -ne $BatInCount) { Send-Json $ctx 400 @{ error = "esperava $BatInCount bytes em i (%IB3999..4079)" } $origin; continue }
          try {
            Write-Bat $bi
            $bq = @(Read-BatOut | ForEach-Object { [int]$_ })
            $script:batLast = Get-Date
            if (-not $script:batLinked) { $script:batLinked = $true; Write-Host "  Bateria virtual conectada (%IB3999..4079 / %QB4000..4007)." -ForegroundColor Green }
            Send-Json $ctx 200 @{ q = $bq; plc = "$($inst.OperatingState)"; instance = $inst.Name } $origin
          } catch {
            Write-Host "  Bateria: erro ao escrever/ler a área de E/S: $($_.Exception.Message)" -ForegroundColor Yellow
            Send-Json $ctx 500 @{ error = "erro na área de E/S do PLCSIM: $($_.Exception.Message)" } $origin
          }
        }
        elseif ($path -eq '/elevacao' -and $ctx.Request.HttpMethod -eq 'POST') {
          # Elevação virtual (Godot, aba CAN 2). Independe da página dos drives de tração; não mexe nos bytes deles.
          $ebody = (New-Object System.IO.StreamReader($ctx.Request.InputStream, [System.Text.Encoding]::UTF8)).ReadToEnd()
          $emsg = ConvertFrom-Json $ebody
          $ei = @($emsg.i)
          if ($ei.Count -ne $ElvInCount) { Send-Json $ctx 400 @{ error = "esperava $ElvInCount bytes em i (%IB3000..3067)" } $origin; continue }
          try {
            Write-Elv $ei
            $eq = @(Read-ElvOut | ForEach-Object { [int]$_ })
            $script:elvLast = Get-Date
            if (-not $script:elvLinked) { $script:elvLinked = $true; Write-Host "  Elevação virtual conectada (%IB3000..3067 / %QB3000..3063)." -ForegroundColor Green }
            Send-Json $ctx 200 @{ q = $eq; plc = "$($inst.OperatingState)"; instance = $inst.Name } $origin
          } catch {
            Write-Host "  Elevação: erro ao escrever/ler a área de E/S: $($_.Exception.Message)" -ForegroundColor Yellow
            Send-Json $ctx 500 @{ error = "erro na área de E/S do PLCSIM: $($_.Exception.Message)" } $origin
          }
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
    if ($script:batLinked -and ((Get-Date) - $script:batLast).TotalMilliseconds -gt $TimeoutMs) {
      $script:batLinked = $false
      try { Write-Bat (@(0) * $BatInCount) } catch { }
      Write-Host ("  {0}  Bateria virtual parou de responder: %IB3999..4079 = 00 (BMS sem resposta)." -f (Get-Date -Format 'HH:mm:ss')) -ForegroundColor Yellow
    }
    if ($script:elvLinked -and ((Get-Date) - $script:elvLast).TotalMilliseconds -gt $TimeoutMs) {
      $script:elvLinked = $false
      try { Write-Elv (@(0) * $ElvInCount) } catch { }
      Write-Host ("  {0}  Elevação virtual parou de responder: %IB3000..3067 = 00." -f (Get-Date -Format 'HH:mm:ss')) -ForegroundColor Yellow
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
  try { if ($inst -and $script:batLinked) { Write-Bat (@(0) * $BatInCount); Write-Host "Saindo: %IB3999..4079 = 00 (bateria sem resposta)." } } catch {}
  try { if ($inst -and $script:elvLinked) { Write-Elv (@(0) * $ElvInCount); Write-Host "Saindo: %IB3000..3067 = 00 (elevação sem resposta)." } } catch {}
  try { if ($listener) { $listener.Stop(); $listener.Close() } } catch {}
  try { Stop-Transcript | Out-Null } catch {}
}

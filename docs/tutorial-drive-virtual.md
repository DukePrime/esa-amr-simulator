# Tutorial — Drive virtual MOONS (etapa 1)

Status: **Validado pelo usuário em 25/12/2026** (comportamento e telas). Valores de status e parâmetros seguem como típicos/estimados até conferir com o manual MOONS e o AMR real. Escopo da etapa 1: **lógica de um drive, testes automáticos e uma tela de estados**; a etapa 2 (quatro drives e dois módulos, 25/12/2026) está **em revisão**. Sem PLC, sem PLCSIM Advanced, sem mexer no TIA nem no projeto `AMR`.

## 1. Objetivo
Um programa que **se comporta como um drive MOONS visto pelo PLC**. O programa do TIA manda o comando; o drive virtual responde com status, velocidade e posição, sem drive físico. Começamos só por **tração** (TL1/TL3) e **direção** (TL2/TL4); a elevação (TL5 a TL8) fica para depois.

## 2. Por que
- O AMR real nunca foi simulado e não há bancada. Sem drive, o PLC em simulação não tem com quem conversar.
- O aluno (engenheiro de automação) precisa ver o efeito do seu programa e de falhas (drive em falha, sem resposta na rede, drive que não habilita).
- A lógica fica **separada** da ligação com o PLC, para a etapa 3 só encaixar o PLCSIM Advanced.

## 3. O que simula e o que não simula
| Simula | Não simula |
|---|---|
| máquina de estados CiA 402 (controlword 6040 → statusword 6041) | a rede CAN em si (tempo de barramento, arbitragem) |
| tração: velocidade desejada (60FF) com rampa, velocidade real (606C) | corrente, torque e aquecimento do motor |
| direção: posição desejada (607A) com perfil trapezoidal, posição real (6064) | freio, STO, encoder físico |
| falhas: drive em falha (603F), sem resposta, não habilita | códigos de erro reais da MOONS (o `0xFF01` é didático) |
| bytes dos PDOs padrão do EDS (little-endian) | o mapeamento real de PDO do AMR (vem do TIA, a ler) |

## 4. Como usar
**Com um clique (artefato privado):** https://claude.ai/artifact/HAs2qUNMd2YcfYgFA8XeRh (precisa estar logado no Claude).

**Sem instalar nada (Windows):** abra `dist/drive-virtual.html` com duplo clique no navegador. Cópia fora do repositório: `docs/drive-virtual.html` na pasta do projeto (`D:\! Selettra IA\ESA\docs\`). O GitHub só mostra o código desse arquivo; baixe-o (botão *Download raw file*) para abrir.

**Com Node 20+ (desenvolvimento e testes):**
```
npm test            # 42 testes automáticos
npm start           # tela em http://localhost:8080/ui/
npm run build       # regenera dist/drive-virtual.html
```

**Ícones de ajuda:** cada campo, botão e painel tem um ícone **?** azul. Passe o mouse (ou toque) para ver o que o item significa, o objeto CANopen correspondente e quando usar. Esc fecha.

### Passo a passo na tela
1. Escolha o drive (**Tração** ou **Direção**). O nó CANopen só muda os COB-IDs mostrados.
2. Clique **Partida automática**, ou envie na mão `0006`, `0007`, `000F` (botões da coluna 1). O estado vai a *Operação habilitada*.
3. **Tração:** modo 3, mova o slider de velocidade. A velocidade real sobe em rampa.
4. **Direção:** modo 1, mova o slider de posição. O eixo gira até o alvo e marca *alvo atingido*.
5. Teste as falhas (coluna 3). A falha do drive só sai com `0080` e depois nova partida.

![Tela inicial](img/01-tela-inicial.png)

### AMR com dois módulos (etapa 2)
Agora são **quatro drives**: módulo 1 = **TL1** (tração) + **TL2** (direção), módulo 2 = **TL3** (tração) + **TL4** (direção), como no mapa do PDF elétrico. O seletor **Drive**, no alto, escolhe qual dos quatro aparece e é comandado nas colunas 1 a 3.

O quadro "AMR com dois módulos" liga os quatro drives a um desenho de cima:
- **Roda ampliada** do módulo do drive selecionado: esterça pela **posição real** do drive de direção e as faixas rolam pela **velocidade real** da tração. Bordas verdes só em *Operação habilitada*, vermelhas em falha.
- **Piso:** o AMR (duas rodas motrizes que esterçam, módulo 1 azul e módulo 2 roxo) anda, gira e deixa rastro. A cinemática vem das duas rodas de verdade; se elas discordarem (um drive parado ou em falha), aparece o **arraste**, em amarelo.

Como usar: **Partida dos quatro drives**, depois velocidade e ângulo do módulo 1. O seletor **Direção dos módulos** diz como o módulo 2 acompanha:
| Modo | Efeito |
|---|---|
| Paralelo (caranguejo) | mesmo ângulo nos dois: o AMR anda de lado, sem girar |
| Oposto (curva fechada) | ângulos contrários: o AMR gira em curva fechada |
| Independente | você comanda cada módulo (útil para provocar arraste) |

Os atalhos escrevem nos objetos 60FF (tração) e 607A (direção), como o PLC faria.

![Ângulos opostos](img/06-amr-dois-modulos-oposto.png)

![Caranguejo](img/08-amr-caranguejo.png)

Com **TL3 em falha** e TL1 andando, o AMR tenta seguir mas as rodas brigam (arraste):

![Arraste com TL3 em falha](img/09-arraste-falha-tl3.png)

**O chassi usa o CAD real reduzido** quando `amr-leve.glb` é carregado (ver `docs/instrucoes/10-modelo-3d-real.md`); sem ele, e no quadro do módulo, **é um desenho simplificado**. Os modelos 3D reais existem na pasta do projeto (drives MOONS em `esa-entrada/moons/*.glb` e o AMR completo em `SL250905 ... Durr.glb`, 67 MB); usá-los fica para uma etapa 3D futura. **Suposições a confirmar no desenho mecânico:** módulo 1 na frente e módulo 2 atrás no eixo longitudinal; nós CANopen provisórios 1 a 4 para TL1 a TL4 (o real vem do projeto TIA). **Estimados:** roda de 0,2 m, redução 10:1, direção calculada com dados reais (10000 pulsos × redução 140 ÷ 360 ≈ 3889 cnt/°, ±350000 cnt = ±90°), 1,2 m entre módulos (editáveis em *Parâmetros*).

### Vista 3D
Duas vistas 3D, animadas pelos mesmos drives (arraste para girar a câmera, roda do mouse aproxima):
- **Chassi em transparente** (estilo raio-X) andando no piso, com os **dois módulos** e o rastro.
- **Módulo do drive selecionado**, com rótulos: motor de direção (TL2), engrenagem de direção, sensor de ângulo da roda, fim de curso do ângulo, motor de tração (TL1) e roda. A engrenagem grande gira com o ângulo de direção, o pinhão e o sensor giram junto, e a roda rola com a velocidade real. Os rótulos dos motores ficam verdes em Operação habilitada, vermelhos em falha e cinza fora disso.

![Vista 3D](img/07-vista-3d.png)

**É um modelo simplificado**, feito de formas básicas a partir de uma imagem de referência do tipo de conjunto (roda + motor de tração + motor de direção com engrenagem, sensor de ângulo e fim de curso). Não é o CAD do AMR nem o GLB, e o arranjo dos componentes não foi confirmado no projeto mecânico. Usa three.js (licença MIT, em `vendor/`), embutido no arquivo único; funciona sem internet. Sem WebGL, a tela avisa e as vistas 2D continuam.

### Tração em rampa
Aceleração estimada de 1500 rpm/s: com alvo de 1500 rpm, a velocidade real sobe em linha reta (azul) atrás do alvo (tracejado).

![Tração em rampa](img/02-tracao-rampa.png)

### Direção até a posição
Perfil trapezoidal: acelera, mantém a velocidade do perfil, freia e para exatamente no alvo, sem passar dele.

![Direção](img/05-direcao-posicao.png)

### Drive em falha
Estado *Falha*, statusword `0x0218`, erro `603F = 0xFF01`; o eixo freia sozinho.

![Falha](img/03-falha-drive.png)

### Sem resposta na rede
O PLC não recebe TPDO nenhum; o drive ignora comandos novos e segue o último alvo (como um drive que perdeu o mestre).

![Sem resposta](img/04-sem-resposta.png)

### Fins de curso, status e módulo real (26/12/2026)

- **Fim de curso da direção (programa v5):** passar de ±90° gera **erro 6** nos 4 drives. Reconhecer falha e Ligar; a roda volta para 90°. Para ensaiar, use **Testar fim de curso** no Painel de operação. Detalhes na instrução 11.
- **Vista 3D do AMR:** o canto superior esquerdo mostra o status geral e a velocidade e o ângulo dos módulos dianteiro e traseiro (valores dos drives virtuais).
- **Módulo de roda:** com o `amr-leve.glb` carregado, aparece o CAD real com motor de direção, BS (encoder), BG (fins de curso), MA (motor de tração) e roda. Detalhes na instrução 10.

## 5. Referência de valores
### Partida (CiA 402)
| PLC envia (6040) | Drive responde (6041) | Estado |
|---|---|---|
| `16#0006` | `16#0231` | Pronto para ligar |
| `16#0007` | `16#0233` | Ligado |
| `16#000F` | `16#0237` | Operação habilitada |
| `16#0080` (borda de subida) | `16#0250` | Falha reconhecida → ligação bloqueada |
| `16#0002` | `16#0217` | Parada rápida ativa |
| (falha) | `16#0218` | Falha |

**Atenção ao comparar no PLC:** em operação habilitada e parado/no alvo o drive soma o **bit 10 (alvo atingido)**: `16#0637`. Compare com máscara (`AND 16#006F` → `16#0027`), não com igualdade.

### Bytes de rede (nó N, byte menos significativo primeiro)
| PDO | COB-ID | Conteúdo |
|---|---|---|
| RPDO1 | 0x200+N | 6040 |
| RPDO2 | 0x300+N | 6040 + 607A (posição desejada) |
| RPDO3 | 0x400+N | 6040 + 60FF (velocidade desejada) |
| TPDO1 | 0x180+N | 6041 |
| TPDO2 | 0x280+N | 6064 |
| TPDO3 | 0x380+N | 606C |
| TPDO4 | 0x480+N | 6064 + 606C |

Exemplo: controlword `000F` + velocidade 1500 (`0x05DC`) → `0F 00 DC 05 00 00`.

## 6. Confirmado, hipótese e decisão
- **Confirmado (EDS SingleAxis V1.1):** existência e tipos dos objetos 6040, 6041, 603F, 6060, 6061, 60FF, 606C, 607A, 6064 e o mapeamento padrão de PDO acima.
- **Hipótese:** valores de statusword são típicos do CiA 402, **não lidos do manual da MOONS**. O mapeamento real do AMR (FB14/FB5 no TIA) pode diferir. O EDS aplicável a cada modelo (53SAC/520AC) segue por confirmar.
- **Decisão de projeto (provisória):** todos os parâmetros abaixo são **estimados** e ficam em `src/drive/config.js` (e editáveis na tela).

| Parâmetro | Tração | Direção |
|---|---|---|
| Velocidade máxima | 3000 rpm | 500 rpm |
| Aceleração / desaceleração | 1500 rpm/s | 400 rpm/s |
| Velocidade do perfil (posição) | 1000 rpm | 200 rpm |
| Parada rápida / falha | 5000 rpm/s | 5000 rpm/s |
| Contagens por volta | 10000 | 10000 |
| Limite de posição | sem limite | ±350000 cnt (±90° da roda; calculado) |

Unidades do modelo: rpm do eixo do motor e contagens do encoder (as unidades reais dos objetos da MOONS não foram confirmadas). No modo posição o drive parte imediatamente ao receber o alvo; o CiA 402 real exige o pulso no bit 4 (*novo setpoint*), disponível em `positionStartMode: 'newSetpoint'`.

## 7. Estrutura do código
```
src/drive/cia402.js         estados, comandos e transições (sem tempo)
src/drive/virtual-drive.js  o drive: setControl(), step(dt), outputs, falhas
src/drive/config.js         parâmetros estimados (tração e direção)
src/drive/pdo.js            bytes dos PDOs (ponte para a etapa 3)
src/amr/amr.js              AMR: 2 módulos (TL1/TL2, TL3/TL4), cinemática e arraste
vendor/three.min.js         three.js r149 (MIT) para as vistas 3D
ui/view3d.js                modelo 3D simplificado do módulo e do chassi
ui/                         tela; dist/ = arquivo único para duplo clique
tests/                      42 testes (node --test)
scripts/                    build, servidor e geração dos prints
```
A etapa 3 usa só `setControl()`, `step()` e `outputs` (mais `pdo.js`) para ligar o PLCSIM Advanced. Hoje, entre o PLC e o módulo CAN passam só comando e status (`%QB`/`%IB`); velocidade e posição exigirão mais bytes, a tratar na etapa 3.

## 8. Prints do TIA Portal e da ponte
Tela do TIA Portal V20 capturada em 25/12/2026 (projeto descartável `Teste_CM_CAN`, `Software PLC_2`, online com a instância `AMR_Test`): a watch table `Teste_CAN` com %QB1/%QB2 (comando, o PLC escreve) e %IB1/%IB2 (estado, a ponte escreve). O Modify é feito nesta tabela.

![TIA: watch table Teste_CAN com %QB e %IB](img/11-tia-tabela-observacao-teste-can.jpg)

Painel "Ligação com o PLC" da página (print feito com a **ponte falsa** de teste, `scripts/mock-bridge.mjs`; com o PLCSIM de verdade o nome da instância aparece como `AMR_Test`):

![Painel de ligação com o PLC](img/10-ligacao-plc-ponte.png)

Teste ponta a ponta com o PLCSIM de verdade (print do usuário, 25/12/2026 19:08): o PLC (%QB1=07, %QB2=00) comandou o drive virtual, que respondeu 0233 (%IB1=33, %IB2=02), com a ponte conectada a `AMR_Test` em Run.

![Ligação real: PLC AMR_Test comandando o drive virtual](img/12-ligacao-plc-real-amr-test.png)

Mesmo teste, 19:15: com %QB1=0F e %QB2=00 (controlword 000F) o drive entrou em "Operação habilitada" e respondeu 0637 (%IB1=37, %IB2=06, alvo atingido). A sequência 0006 → 0007 → 000F deu 0231 → 0233 → 0637 (prints 12 e 13 e o log da ponte).

![Operação habilitada pelo PLC](img/13-ligacao-plc-real-operacao-habilitada.png)

### Programa de partida no PLC (etapa 3)
O comando 0006, 0007, 000F agora vem de um programa no próprio PLC (`Teste_CM_CAN`, nunca no `AMR`): `DB_Partida_TL1` (comandos `Iniciar`, `Parar`, `ReconhecerFalha`) e `FC_Partida_TL1`, chamada pelo `Main`. Fontes e explicação em `bridge/plc/`. Cada passo só avança quando o drive responde o estado esperado, comparando com a máscara 006F, com tempo limite de 3 s. Erros: 1 tempo esgotado, 2 drive em falha, 3 sem resposta (statusword 0000).

Download no TIA (feito pelo usuário; o Openness não baixa em CPU de segurança): 0 erros, 0 avisos.

![TIA: download concluído](img/15-tia-download-programa-partida.png)

Teste (20:08, `Iniciar` = TRUE): Estado 10, 20, 30, 40 com controlword 0006, 0007, 000F e statusword 0231, 0233, 0637, em cerca de 0,3 s.

Teste do "sem resposta" (20:17): com o drive operando, o usuário fechou a página. A ponte avisou "Página parou de responder" às 20:17:04 e escreveu 00 00 em %IB1/%IB2. O programa do PLC foi a Estado 90, Erro 3, controlword 0000, statusword 0000. Para voltar ao normal: reabra a página, conecte, e rode `teste-partida-plc.ps1 -Modo Reiniciar` (ou ponha `ReconhecerFalha` = TRUE e depois FALSE no DB).

### Ponte PLCSIM Advanced (etapa 3)
- **Parte 1** (`bridge/EXECUTAR-parte1.bat`): provou a API. Em 25/12/2026, às 18:31, %QB1 foi de 00 para 01 e voltou, e a ponte leu e ecoou em %IB1.
- **Parte 2** (`bridge/EXECUTAR-parte2.bat`): liga o PLC ao drive virtual da página. Escrita, com testes automáticos e teste no navegador com ponte falsa, **ainda não executada com o PLCSIM** (Em revisão).
- **Mapa de bytes** (decisão de projeto, a confirmar no projeto TIA real): controlword = %QB1 (byte menos significativo) + %QB2 (mais significativo); statusword = %IB1 (menos significativo) + %IB2 (mais significativo). Exemplos: PLC manda 0006, 0007, 000F e lê 0231, 0233 e 0637 (0237 com o bit 10 "alvo atingido", que no modo velocidade com 0 rpm já vem ligado: byte alto 06).
- **Sem resposta:** se a página fechar por mais de 3 s, se a ponte parar com Ctrl+C ou se o drive estiver com a falha "sem resposta", o PLC recebe statusword **0000**. O PLC deve tratar 0000 como "drive sem resposta".
- Só o controlword vem do PLC nesta parte; modo e velocidade continuam na tela, porque o mapa de teste do CM CAN tem só 2 bytes em cada sentido.

### Ponte parte 3: mapa real do AMR, 4 drives, programa v3 (26/12/2026)
- **Como usar:** `bridge/EXECUTAR-parte3.bat` e abrir **http://127.0.0.1:8402/** (a ponte entrega a página). Conectar ao PLC. **Só uma página** pode estar conectada; a segunda mostra "outra página conectada". Passo a passo e testes: `docs/instrucoes/06`, `07` e `08`.
- **Mapa real (confirmado no projeto TIA, cópia de leitura):** CM CAN `-KF001.70`, 1000 kbit/s, Node IDs M1..M4 = 2..5 (TL1..TL4). Por drive: 16 B de saída (ControlWord U16, TargetVelocity I32 em pulsos/s, Modo I8, cópia do modo I8, aceleração U32, desaceleração U32) e 12 B de entrada (StatusWord U16, velocidade I32, ErrorCode U16, corrente I16, temperatura U16; corrente e temperatura vão como 0). No módulo de teste os endereços começam em 1 (no AMR real, em 2000).
- **Estimado (não lido no AMR):** pulsos por volta = 10000 e rampas de 50000 pulsos/s².
- **Programa do PLC (v2/v3, didático):** partida CiA 402 (0006, 0007, 000F), velocidade em rpm convertida em pulsos/s, Erro 1 tempo, 2 drive em falha, 3 sem resposta, 4 drive saiu de operação, **5 ponte sem vida (v3)**. Depois de qualquer erro o drive não religa sozinho: reconhecer a falha e dar nova borda de Iniciar.
- **Contador de vida (v3):** a ponte escreve um contador em %IB63; se parar por 1 s, o PLC vai a Erro 5 e velocidade 0. É recurso **só do simulador**, não existe no AMR real.
- **Testes registrados em 26/12/2026:** partida e 300 rpm (= 50000 pps) nos 4; falha de comunicação; reinício; falha injetada em um drive (os outros seguem); ponte encerrada à força (parada em ≤1 s); aviso de segunda página. Detalhes na `docs/CRONOLOGIA.md`.
- **Limites:** as vistas 2D e 3D serão melhoradas no futuro; não há certificação de PL/SIL nem validação de função de segurança.

## 9. Próximas etapas
2. ~~Os quatro drives (TL1 a TL4) juntos.~~ **Feita em 25/12/2026; validada pelo usuário em 26/12/2026** (melhoria das vistas 2D e 3D fica para o futuro).
3. Ligação com o PLC pelo PLCSIM Advanced (V8.0 Upd1): partes 1, 2 e 3 testadas (mapa real, 4 drives, v3). Em aberto: período SYNC, PulsesPerRevolution, módulo `.71`, ENC; simulação de corrente e temperatura; melhoria das vistas 2D/3D.

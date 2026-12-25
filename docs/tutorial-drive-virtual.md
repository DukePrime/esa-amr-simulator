# Tutorial — Drive virtual MOONS (etapa 1)

Status: **Validado pelo usuário em 25/12/2026** (comportamento e telas). Valores de status e parâmetros seguem como típicos/estimados até conferir com o manual MOONS e o AMR real. Escopo desta etapa: **só a lógica de um drive, testes automáticos e uma tela de estados**. Sem PLC, sem PLCSIM Advanced, sem mexer no TIA nem no projeto `AMR`.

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
npm test            # 40 testes automáticos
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

### Módulo de tração e direção (vista 2D)
O quadro **4 · Módulo de tração e direção** liga os dois drives a um desenho de cima:
- **Roda ampliada:** gira (esterça) conforme a **posição real** do drive de direção (TL2) e as faixas rolam conforme a **velocidade real** do drive de tração (TL1). A seta verde mostra o sentido e a intensidade; as bordas ficam verdes só com o drive em *Operação habilitada*, vermelhas em falha.
- **Piso:** um veículo simples (uma roda motriz que esterça e duas rodas traseiras passivas, modelo de triciclo) anda e curva. O rastro em azul mostra o caminho.

Como usar: clique **Partida dos dois drives**, mova **Velocidade da tração** (frente e ré) e **Ângulo da direção** (esquerda positivo). Os atalhos escrevem nos objetos 60FF (tração) e 607A (direção), como o PLC faria. Injete uma falha em um dos drives (escolha o drive em *Drive*, no alto) e veja a roda deixar de obedecer.

![Módulo em curva](img/06-modulo-curva.png)

**É um desenho simplificado**, não o 3D real. Os modelos 3D reais já existem na pasta do projeto (drives MOONS em `esa-entrada/moons/*.glb` e o AMR completo em `SL250905 ... Durr.glb`, de 67 MB); usá-los fica para uma etapa 3D, extraindo só o conjunto de roda, tração e direção. Medidas **estimadas** do módulo: roda de 0,2 m, redução 10:1, ±50000 cnt = ±90° na direção, 1,2 m entre eixos (editáveis em *Parâmetros*).

### Vista 3D (quadro 5)
Duas vistas 3D, animadas pelos mesmos drives (arraste para girar a câmera, roda do mouse aproxima):
- **Chassi em transparente** (estilo raio-X) andando no piso, com duas rodas traseiras passivas e o módulo na frente, mais o rastro.
- **Módulo de tração e direção**, com rótulos: motor de direção (TL2), engrenagem de direção, sensor de ângulo da roda, fim de curso do ângulo, motor de tração (TL1) e roda. A engrenagem grande gira com o ângulo de direção, o pinhão e o sensor giram junto, e a roda rola com a velocidade real. Os rótulos dos motores ficam verdes em Operação habilitada, vermelhos em falha e cinza fora disso.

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
| Limite de posição | sem limite | ±50000 cnt |

Unidades do modelo: rpm do eixo do motor e contagens do encoder (as unidades reais dos objetos da MOONS não foram confirmadas). No modo posição o drive parte imediatamente ao receber o alvo; o CiA 402 real exige o pulso no bit 4 (*novo setpoint*), disponível em `positionStartMode: 'newSetpoint'`.

## 7. Estrutura do código
```
src/drive/cia402.js         estados, comandos e transições (sem tempo)
src/drive/virtual-drive.js  o drive: setControl(), step(dt), outputs, falhas
src/drive/config.js         parâmetros estimados (tração e direção)
src/drive/pdo.js            bytes dos PDOs (ponte para a etapa 3)
src/amr/drive-module.js     módulo: drive de tração + drive de direção + cinemática da roda
vendor/three.min.js         three.js r149 (MIT) para as vistas 3D
ui/view3d.js                modelo 3D simplificado do módulo e do chassi
ui/                         tela; dist/ = arquivo único para duplo clique
tests/                      40 testes (node --test)
scripts/                    build, servidor e geração dos prints
```
A etapa 3 usa só `setControl()`, `step()` e `outputs` (mais `pdo.js`) para ligar o PLCSIM Advanced. Hoje, entre o PLC e o módulo CAN passam só comando e status (`%QB`/`%IB`); velocidade e posição exigirão mais bytes, a tratar na etapa 3.

## 8. Prints do TIA Portal
Nesta etapa o TIA **não foi acessado**, então não há prints dele (todos os prints acima são da tela do drive virtual). Quando o TIA for acessado (etapa 3), os prints entram aqui.

## 9. Próximas etapas
2. Os quatro drives (TL1 a TL4) juntos.
3. Ligação com o PLC pelo PLCSIM Advanced (V7.0 Upd1 instalado; o PLCSIM V20 Upd2 não serve para isso).

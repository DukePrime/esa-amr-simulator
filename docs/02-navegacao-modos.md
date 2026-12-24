# ESA — Navegação: modos e transições (leitura do projeto TIA)

Data: 24/12/2026 · Fonte: projeto TIA `AMR` (cópia com alterações de simulação; ver `01-inventario.md`, seção 12), lido por `DescribeBlockLogic` em modo somente leitura. **Evidência de código, ainda não confirmada em operação real.**

## 1. Quem escolhe o modo

O modo de navegação **vem do Master Control (MC)**, não de uma decisão do PLC: o bloco `sys - Navigation - Mode` lê `Mc.FromMC.Navigation.Mode.Ans` e `Mc.FromMC.Navigation.Mode.Line`. O PLC apenas deriva o estado a partir desses comandos e do estado do PGV e do pedido ANS+. Isso responde à dúvida do RoadMap (seção 9.2): o gerenciador de modos real é o MC mais a lógica de confirmação no PLC.

## 2. Estados derivados (`sys - Navigation - Mode`)

| Estado (saída) | Condição lida no código | Observação |
|---|---|---|
| `Mode.Ans` | MC pede Ans, não pede Line, PGV sem DMC ativo; ou calibração ativa | navegação laser (ANS+) |
| `Mode.Line` | MC pede Line, não pede Ans, **sem ordem ANS+ em execução** | seguimento de linha com o PGV |
| `Mode.Line+ANS` | (MC pede Ans e Line) ou (MC pede Ans e PGV com DMC ativo) | modo combinado |
| `Mode.ANSToLine` | MC pede Line, mas **ainda há ordem ANS+ em execução** | estado de transição |

## 3. Transição ANS+ → linha

Quando o MC pede Line e há ordem ANS+ em execução, o bloco só conclui a passagem se o **PGV frontal capturou a linha ("LINE Grabbed")** ou capturou o **código DMC ("DMC Grabbed")**. Nesse momento, em sequência:

1. liga o pedido de **odometria relativa** das rodas (`Wheels.Request.Odo.Relative.Set`);
2. **cancela** a ordem ANS+ (`Ans.Request.Cancel`);
3. faz **reset** do pedido ANS+ (`Ans.Request.Reset`).

Existe um ramo adicional da condição ligado a uma constante falsa (desabilitado no código): foi encontrado, não deve ser tomado como comportamento.

## 4. Orquestrador `FB - Navigation`

- Recebe pedidos do MC e da IHM: definir posição atual e destino (`HMI.Current/Destination`), iniciar missão local, iniciar missão por MC, remover, **abortar** (reseta o stepper, encerra missão e cancela o pedido no ANS+) e movimento assistido (linha desabilitada por constante falsa).
- Chama, nesta ordem, os blocos de FromMC, FromVDA, Stepper, NearToDestination, IdentPoint, **Mode**, **Pgv**, CheckInPosition, CheckLine, CheckPoint, Anticollision, Mission e MUX. (As chamadas aparecem como redes vazias na leitura; o conteúdo está em cada `sys - Navigation - …`.)
- Publica ao MC: alarmes, posição, origem, atual, destino, distância e flags da missão (anticolisão, mover, pronta, pedida, iniciada).

### Mensagens de navegação (6, texto original)

| # | Classe | Texto |
|---|---|---|
| 1 | Aviso | Navigation: Data not valid from MC (após 1 s) |
| 2 | Falha | Navigation: Line Not Found |
| 3 | Falha | Navigation: Line Lost |
| 4 | Aviso | Anticollision On |
| 5 | Falha | CheckPointFailed |
| 6 | Falha | Navigation: Precise Positioning Not Reached |

## 5. Sobre "indução" e "linha"

- Aqui **"Line" é a linha lida pelo PGV** (`LINE Grabbed`), com códigos DMC para posição absoluta. Nada neste trecho cita o sensor Götting.
- **Resposta do usuário (24/12/2026): o AMR vai seguir fio embutido no piso.** Isso é o que justifica o sensor Götting, que é indutivo.
- **O que o PDF elétrico mostra do Götting** (BG20, PDF p.10, 34, 57, 72 e 123): "sensor de orientação HG 19330 para veículos guiados automaticamente", referência **HG G-19370ZC**, "sensor multifrequência combinado CAN/CANopen". Está na **rede CANopen 1** (folha #040/02), junto aos drives TL1 a TL4, pelo conector ST2 (cabo -WF17) e fica na lateral direita frontal (p.57, item 17). Alimentação +UB e CAN_H/CAN_L/GND. **Frequências do fio e parâmetros não constam no PDF.**
- Portanto há **dois meios de guiar**: laser ANS+ e, por fio, o Götting; o PGV lê linha/DMC no piso. Falta ler no TIA `Gotting/FB - Gotting` (DB21) para saber se ele alimenta o modo `Line` ou outra função. **Pendência 5: a existência do fio está resolvida pelo usuário; o uso no código segue aberto.**

## 6. Implicações para o ESA

- O Navigation Lab deve modelar **o MC como origem do modo** e o PLC como confirmador; o aluno vê "pedido do MC" separado de "estado confirmado".
- A transição ANS+ → linha é um bom **primeiro cenário didático** (3 passos observáveis, 6 mensagens associadas, 1 falha repetível: "Line Not Found").
- Os ramos desabilitados por constante falsa devem ser listados como "não reproduzir".

## 7. Próximas leituras

`sys - Navigation - Pgv`, `FB - PGV`, `FB - Gotting`, `sys - Navigation - MUX`, `CheckInPosition` e `CheckLine`.

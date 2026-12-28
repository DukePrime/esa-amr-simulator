# ESA — Objetivos revisados (24/12/2026)

Status: **rascunho para aprovação**. Separação: **Decisão** = dita pelo usuário; **Evidência** = lida nos arquivos; **Proposta** = inferência do Claude, ainda não aprovada.

## 1. Decisão do usuário

- **Persona do MVP: engenheiro de automação.** Na prática, ele **programa no TIA Portal e vê tudo acontecer no simulador**, e aprende a **estrutura padrão de programação** usada neste projeto.
- Alvo único: AMR SL250905 (MD1500), por ser o único com elétrica, 3D, TIA e manual completos. O usuário confirmou em 24/12/2026 que o **projeto-modelo deve derivar do SL250905**.
- **Licenças:** o aluno usa o **TIA Portal e o PLCSIM do próprio computador** (licença dele). O ESA não distribui software Siemens.
- **Autorização:** o usuário declarou em 24/12/2026 ter **autorização incondicional** para reaproveitar o SL250905 (declaração dele; não há documento no repositório). Registrar a fonte da autorização (contrato ou e-mail) na pasta de documentos antes de distribuir.
- **CAN faz parte do aprendizado:** o aluno **deve aprender a configurar o CAN** (CM CAN, DB de configuração, NMT, PDO). Portanto o ESA **não pode esconder o CAN**: precisa simular os escravos CANopen (drives MOONS, encoders TZBOT, sensor Götting) de forma que a configuração feita pelo aluno tenha efeito.
- **Ferramentas no computador do usuário** (captura de tela, 24/12/2026): S7-PLCSIM **V20 Upd2** e **S7-PLCSIM Advanced V8.0 Upd1 (corrigido em 25/12/2026; antes constava V7.0)** instalados; também WinCC Unified PC V20, Startdrive V20 e TIA Project Server. **Licença: o usuário respondeu "já temos licença" (24/12/2026)**; ele não nomeou o produto, entende-se que seja o PLCSIM Advanced (a confirmar o nome exato e a edição).
- **Escopo final:** o objetivo é construir **um AMR completo**, não só um exercício. A ordem dos exercícios é de entrega, não de escopo.

## 2. O que isso muda no RoadMap v1.1

| Tema no RoadMap | Antes | Agora (proposta) |
|---|---|---|
| Modo de execução (seção 7.4) | autônomo era o principal; integrado, opcional | **integrado passa a ser o núcleo do MVP**: o PLC roda no TIA/PLCSIM e o ESA devolve as entradas simuladas |
| Fidelidade (seção 11.2) | visual e funcional | **funcional + integrado**; dinâmica fica para depois |
| Dispositivos virtuais | didáticos | precisam responder **como o PLC espera** (endereços, bytes, tempos) |
| Laboratórios (seção 23.1) | seis em paralelo | começar por **um**: tração e direção (exemplo da seção 22.4) |
| Diagnóstico | principal | continua, mas como **consequência** do que o aluno programa |

## 3. Ciclo de ensino proposto

1. O aluno abre o projeto-modelo no **TIA Portal** (estrutura padrão, com um bloco para ele completar).
2. Carrega no **PLC simulado** (PLCSIM / PLCSIM Advanced).
3. O **ESA** lê as saídas do PLC (habilitação do drive, freio, comandos), move o AMR em 3D e **devolve** os estados dos sensores, encoders e feedbacks.
4. O aluno observa o AMR, os sinais e os alarmes, corrige a lógica e repete.
5. O ESA verifica critérios (por exemplo: freio só libera com STO ok) e registra o resultado.

## 4. "Estrutura padrão de programação" observada (evidência)

Fonte: árvore de blocos do projeto `AMR` (cópia com alterações de simulação).

- **Um subsistema = um trio:** `FB - <Nome>` (lógica de alto nível) + `<Nome>` (DB global/instância) + `sys - <Nome>` (blocos de sistema internos). Exemplos: Navigation, Wheels, Lift, Battery, Pgv, Pls, Charger, Alarms, Mc.
- **Pasta `! - Common`** reúne o que é reaproveitável entre AMRs (Safety, LSimoveC, Ans, Mc, Battery, Drivers, VDA5050); pastas na raiz (Wheels, Lift, Contactors, Breakers, CanOpen, Telemetry) são específicas deste AMR.
- **Tipos de dados (UDT) por sufixo:** `…MNG` (gerenciamento/estado), `…PRM` (parâmetros), `…SFT` (interface com safety), `…FromMC` / `…ToMC` (troca com o Master Control), `…INPUTS` / `…OUTPUTS`.
- **I/O isolado em quatro funções:** `FC - Read Inputs`, `FC - Hardware Inputs`, `FC - Write Outputs`, `FC - Hardware Outputs`, com tabelas de tags separadas (Standard, Safety, Analog, Profinet, CanOpen).
- **Alarmes por bloco:** cada FB tem redes "Message NN - FAULT/WARNING" e publica em `Alarms` e `AlarmsToMC`.
- **Safety isolada:** blocos F (`SFT - …`) separados da lógica padrão, com DBs `STANDARD <> SFT` e `SFT - MC<>AGV` como fronteira.
- **Linguagens:** LAD na orquestração, SCL na matemática e nos protocolos, F-LAD na safety.

## 5. Riscos novos para o modo integrado (evidência e proposta)

1. **Módulos CAN não simulam no PLCSIM.** As notas do SL250905 mostram que o FB1515 do CM CAN e blocos LSimoveC bloquearam a simulação. O ESA precisaria **simular os escravos CANopen** (drives MOONS, encoders TZBOT, sensor Götting) por trás do bloco ou substituir a camada CAN para o aluno.
2. **PGV e scanner via PROFINET:** exigem modelar os telegramas (UDTs `Pgv100_*` já existem no projeto, o que ajuda).
3. **Licenças:** TIA Portal V20, PLCSIM e a biblioteca LSimoveC são Siemens; a distribuição a alunos depende de licenças e de autorização sobre o código do cliente (pendência 9). **Decisão necessária.**
4. **Projeto-modelo didático:** o aluno não deveria receber o projeto real do cliente. É preciso um **projeto-modelo derivado**, com blocos substituídos por versões didáticas.
5. **Segurança:** safety F no PLCSIM é didática; o ESA continua sem certificar função de segurança.

## 6. Ordem de construção do AMR completo (proposta)

Como o alvo é o AMR completo, a **arquitetura precisa cobrir tudo desde o início** (modelo único de componente, camada de I/O, ponte com o PLC). Só o conteúdo didático entra por fatias. Sequência proposta, cada fatia fechando um ciclo programar → simular → observar:

| # | Fatia | Por que nesta ordem |
|---|---|---|
| 1 | **Tração e direção** (STO, freio, drives, encoders, joystick, modo manual) | todo o resto depende de rodas e do modo manual; usa só I/O padrão e CANopen |
| 2 | **Energia e contatores** (bateria, BMS, disjuntores, carregamento) | alimenta tudo e define permissivos |
| 3 | **Segurança didática** (emergência, scanners, bypass, reset) | liga-se aos permissivos das fatias 1 e 2 |
| 4 | **Elevação** (4 motores, fins de curso, pesagem) | depende de 1 a 3 |
| 5 | **Navegação** (PGV, linha, ANS+, MC, modos) | exige a base completa e o simulador do MC |
| 6 | **Diagnóstico e alarmes** (transversal, começa na fatia 1) | cada fatia entrega suas falhas |

## 7. Pendências de decisão restantes

1. **Blocos Siemens:** mesmo com a autorização do usuário sobre o SL250905, **LSimoveC, ANS+ e o FB1515 são produtos Siemens** com licença própria. Verificar se a licença permite repassar os blocos ao aluno no projeto-modelo.
2. **CAN no PLCSIM (a testar):** o manual do CM CAN (A5E48404255) **não informa** se o módulo é simulável; as notas do SL250905 mostram que o FB1515 impediu a simulação. É preciso um **teste de bancada**: carregar um projeto mínimo com CM CAN no PLCSIM V20 e no PLCSIM Advanced V8.0 e ver o que o módulo expõe. O resultado define como o ESA entrega os escravos CANopen.
3. **PLCSIM Advanced:** ele está instalado no computador do usuário, mas é licenciado à parte. Se o aluno só tiver o PLCSIM V20, a ponte com o ESA muda (sem API do Advanced).


## Respostas do usuário em 24/12/2026 (cinco perguntas)

1. **Licença:** "já temos licença" (produto não nomeado; entendido como PLCSIM Advanced).
2. **Drives:** "cada drive está especificado no projeto elétrico". Mapa extraído em `docs/03-drives-moons-eds.md`.
3. **Sensor Götting:** o AMR **segue fio embutido no piso**. Ver `docs/02-navegacao-modos.md`, seção 5.
4. **Plano B (simular drives por fora se o PLCSIM não aceitar o CAN):** **ainda não decidido**.
5. **Data da primeira versão:** **ainda não existe**. Quem usará cronologia e marcos: não respondido.

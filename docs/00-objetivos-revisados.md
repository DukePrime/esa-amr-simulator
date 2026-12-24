# ESA — Objetivos revisados (24/12/2026)

Status: **rascunho para aprovação**. Separação: **Decisão** = dita pelo usuário; **Evidência** = lida nos arquivos; **Proposta** = inferência do Claude, ainda não aprovada.

## 1. Decisão do usuário

- **Persona do MVP: engenheiro de automação.** Na prática, ele **programa no TIA Portal e vê tudo acontecer no simulador**, e aprende a **estrutura padrão de programação** usada neste projeto.
- Alvo único: AMR SL250905 (MD1500), por ser o único com elétrica, 3D, TIA e manual completos. O usuário confirmou em 24/12/2026 que o **projeto-modelo deve derivar do SL250905**.
- **Licenças:** o aluno usa o **TIA Portal e o PLCSIM do próprio computador** (licença dele). O ESA não distribui software Siemens.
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

1. **Autorização:** derivar o projeto-modelo do SL250905 envolve código e documentos do cliente (Mercedes/Dürr) e blocos da Siemens (LSimoveC, ANS+). É preciso confirmar com a Selettra/NEMS o que pode ser reaproveitado e o que deve ser substituído por versão didática antes de distribuir qualquer coisa a alunos.
2. **CAN e PLCSIM:** definir se o ESA simula os escravos CANopen por trás de um bloco substituto ou se o projeto-modelo troca a camada CAN por I/O direto.
3. **PLCSIM ou PLCSIM Advanced:** a comunicação com o ESA depende de qual dos dois o aluno tem (API, S7 ou OPC UA).

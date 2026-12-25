# Erro de compilação -KF002 (Teste_CM_CAN)

Projeto de teste: `04_Automacao/Projetos_TIA/Teste_CM_CAN` (TIA Portal V20). Não é o projeto AMR original.

## Situação (2026-12-25)
Compilação do -KF002: 2 erros, 3 avisos. Os 2 erros estão em Software PLC_2 (CPU 1505SP F):
1. Password for confidential PLC configuration data is not configured.
2. The PLC communication certificate cannot be configured without the password for confidential PLC configuration data. Enter the password. (texto completo confirmado; depende do erro 1).

Avisos (não bloqueiam): download completo necessário; COB ID sem PDO de recepção válido; X2 PROFINET sem sub-rede.

## Correção
1. Software PLC_2 > Properties > Protection & Security > Access level / Protection of confidential PLC configuration data: definir senha (criada pelo próprio usuário, só para teste, não registrar aqui nem no chat).
2. Protection & Security > Certificate manager: gerar/usar o certificado de comunicação PLC (após a senha).
3. Recompilar o -KF002 (Software > Compile > Hardware and software (rebuild all)).
4. NÃO usar "Protect this project" (irreversível; o -KF001 compila sem isso).

## Status
- VALIDADO (13:15:56): senha dos dados confidenciais definida; os 2 erros originais sumiram.
- Resta 1 erro: Software PLC_2 > Users and roles: "At least one user must have the following runtime right: Full a..." (cortado). Os 3 avisos seguem iguais.
- Caminhos (ainda não testados; a Siemens não confirmou a mensagem em busca rápida): (a) desativar o controle de acesso da CPU só neste projeto de teste (recomendado); (b) criar em Security settings > Users and roles um usuário com papel que tenha o direito de runtime "Full access" no Software PLC_2.
- Próximo passo: aplicar um caminho, recompilar e confirmar.

## Marcos validados (2026-12-25)
- Compilação do -KF002 sem erros que bloqueiem o download (Users and roles resolvido pelo usuário).
- Download do -KF002 concluído às 13:28:48: 0 erros, 1 aviso. Hardware, certificado, conexões, rotas e módulo `-KF002.70` carregados; assinaturas F online/offline coincidem; Software PLC_2 iniciou.
- O download NÃO prova que o módulo CAN funciona na simulação.

## Em investigação: Go online falha (13:29)
"Connection to Software PLC_2, via address IP=192.168.73.1, failed." / "The connection to the target module cannot be established." (2x).
Hipóteses (não confirmadas): instância PLCSIM não está em RUN; Go online usa outra interface PG/PC que o download; algum adaptador do PC usa o IP 192.168.73.1 (conflito); o destino é físico e não responde.

### Diagnóstico de rede (ipconfig, 16:39)
- Nenhum adaptador usa 192.168.73.1 (sem conflito de IP) e nenhum está na rede 192.168.73.x.
- Wi-Fi 3: 192.168.2.3. Ethernet 5: ativo com IP automático 169.254.137.35 (sem DHCP). Demais Ethernet desconectadas.
- Hipótese (não confirmada): Ethernet 5 é o adaptador virtual do PLCSIM e precisa de IP fixo na rede do PLC, p.ex. 192.168.73.100 / 255.255.255.0 (máscara do PLC não confirmada; destino PLCSIM ainda não confirmado).
- Próximo passo: confirmar nome do adaptador, ajustar IP, repetir Go online.

## Sequência validada (2026-12-25) — marcos do ESA
1. Senha dos dados confidenciais do PLC definida (Protection & Security) -> 2 erros originais resolvidos.
2. Exigência "pelo menos um usuário com direito de runtime Full access" resolvida (caminho usado não informado pelo usuário).
3. Compilação sem erros e download do -KF002 sem erros (13:28:48, 1 aviso).
4. Go online funcionou após fixar o Ethernet 5 em 192.168.73.100 / 255.255.255.0 e conectar por ele no Extended go online. (Usuário disse apenas "Funcionou"; destino PLCSIM presumido, não confirmado por escrito.)

## Roteiro: o módulo CAN -KF002.70 simula de verdade?
Critério: "carregou" = download OK + Software PLC_2 em RUN. "Simula" = o CANopen Manager sai de erro e os dados trafegam.
1. Online, abrir Device configuration > -KF002.70 > Online & diagnostics > Diagnostics. Anotar o estado do módulo (OK / erro / não suportado em simulação) e do CANopen Manager (Operational vs Stopped/Pre-operational).
2. Conferir o diagnóstico do Software PLC_2 (Diagnostic buffer): sem falha de módulo -KF002.70.
3. Abrir uma tabela de observação (watch table) com as entradas/saídas mapeadas do CAN (endereços de PDO) e observar valores online.
4. Forçar/alterar um valor de saída (ou de entrada simulada) e verificar a resposta no mapeamento de PDO.
5. Registrar print de cada passo.
Aprovado: Manager Operational, sem erro no buffer e valores de PDO respondendo. Reprovado/inconclusivo: módulo só aparece sem falha mas sem tráfego; aí o simulador pode não emular o hardware CAN e o teste fica restrito à lógica.
Aviso conhecido: "This COB ID is not assigned to a valid receive PDO" (COB ID sem PDO de recepção válido) deve ser revisto se não houver tráfego.

## Resultado do diagnóstico online do -KF002.70 (16:43)
- Online & diagnostics: "Module exists. OK", sem mensagens em Standard diagnostics; Local modules verde. Marcas laranja em Safety Administration e no nível da CPU (causa não verificada).
- LIMITE: isso prova só que o PLC simulado aceita o módulo. NÃO prova comunicação CANopen simulada (não há drive e nada é acusado).

## Próximo teste: simular o drive pelos endereços de I/O
1. No TIA, Device configuration > -KF002.70 > Properties > I/O addresses / PDO mapping: anotar endereços de entrada (TPDO do drive, p.ex. statusword) e saída (RPDO, p.ex. controlword).
2. No PLCSIM (tabela SIM): escrever a statusword nos endereços de entrada; no TIA, observar numa watch table se o programa lê o mesmo valor.
3. Fazer o PLC escrever a controlword; ver o valor nas saídas na tabela SIM do PLCSIM.
4. Critério: valor escrito aparece no outro lado nos dois sentidos. Se sim, o ESA pode fazer o papel dos drives por esses endereços.
Pendente: confirmar na documentação Siemens (CANopen V20 / PLCSIM Advanced) o suporte de simulação do módulo. Busca rápida não confirmou; não assumir.

## Endereços do -KF002.70 (16:45)
Entradas %IB0..%IB15, saídas %QB0..%QB15, atualização automática. Print não mostra onde ficam status/controle. Teste planejado em %IW14/%QW14 (fim da faixa) NÃO é o mapeamento confirmado do drive.
Documentação consultada (CANopen DOC V20, 109479771): trata de S7-1200 com CM CANopen e não descreve a divisão dos bytes nem PLCSIM. Única pista aplicável: a aba "Process Image" (CANopen Manager) mostra para quais endereços os PDOs são enviados. Usar essa aba para achar os bytes certos. Suporte de PLCSIM/PLCSIM Advanced ao módulo: sem confirmação.
Pendente: script de API do PLCSIM Advanced, só se for esse o simulador (aguardando resposta do usuário).

## Verificação no PC (16:5x)
- Simulador: PLCSIM V20 (não Advanced). Em execução: plcsim.exe, S7PLCSIMV20, VplcHost64. Ethernet 5 = "Siemens PLCSIM Virtual Ethernet Adapter" (192.168.73.100/24). Software PLC_2 é controlador de software virtual, não CLP físico. Ressalva: ping e S7 (porta 102) a 192.168.73.1 falham a partir do PC; a confirmação válida é a do TIA online/PLCSIM.
- Watch table "Teste_CAN" criada vazia no Software PLC_2, só offline; Openness não adiciona linhas (%IW14/%QW14 devem ser adicionadas na interface). Projeto não salvo (TIA online bloqueia Save): tabela só em memória até Ctrl+S/desconectar.
- Módulo -KF002.70: Input 0 tamanho 128 / Output 0 tamanho 128 (coerente com %IB0-15/%QB0-15).
- Nada escrito em %IW14/%QW14; sem download.
- Passo 4 pendente: listas Transmit/Receive PDO do CANopen Manager (print necessário).

## PLCSIM carregou tags do -KF002.70 (17:03)
Na tabela do PLCSIM V20 apareceram as tags IB0:P, QB0, QB1 e QB2 (repetidas 4x, nomes cortados no print). Teste de caminho passa a usar esses bytes: 16#37 em IB0:P (PLCSIM) e 16#0F em QB2 (TIA), no lugar de %IW14/%QW14. Pendente: nomes completos e função de cada byte (aba IO tags do módulo no TIA, leitura sem alterar).

## Passo validado: sentido de entrada (17:05)
16#37 escrito em IB0:P no PLCSIM V20 aparece em %IB0 na watch table do TIA.
LIMITE: prova o caminho de I/O (PLCSIM -> TIA) pelos endereços do módulo, NÃO a comunicação CANopen.
Pendente: sentido de saída. %QW14 mostrava 16#0000 com 16#000F só na coluna Modify value (não se sabe se o Modify foi executado). Repetir com %QB2 (16#0F pelo TIA, conferir no PLCSIM).

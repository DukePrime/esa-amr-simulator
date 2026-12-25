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

## Tags do -KF002.70 (17:08)
%IB0 = CANopen Manager.Status (16#37); %QB1 = Transmit OD_1.01 (16#0F); %QB2 = Transmit OD_1.02 (16#0F); %QB0 provável controle do Manager (não confirmado).
- %IB0 é status do módulo, NÃO a statusword do drive. Só essa entrada existe: dados recebidos do drive ainda sem endereço (combina com o aviso "This COB ID is not assigned to a valid receive PDO").
- %QB1/%QB2: coluna Modify vazia; sentido TIA->PLCSIM NÃO provado por esse print.

## Roteiro: mapear statusword (6041) do drive, nó 2 (somente Teste_CM_CAN)
Confirmado nos 3 EDS MOONS (MBDV20, DulAxes, SingleAxis): TPDO1 (comm 1800) COB-ID = $NODEID+0x180; mapeamento 1A00 sub1 = 0x60410010 (statusword 6041:00, 16 bits); RPDO1 (1400) = $NODEID+0x200 com 1600 sub1 = 0x60400010 (controlword 6040). TPDO2 = +0x280? NÃO verificado; RPDO2 +0x300, RPDO3 +0x400 (vistos).
Valores para nó 2: TPDO1 do drive = COB-ID 0x182 (0x180+2), 2 bytes, 6041:00 UINT16. RPDO1 do drive = COB-ID 0x202, 2 bytes, 6040:00 UINT16.
No TIA (CANopen Manager do -KF002.70), nomes de campos conforme a interface (a conferir):
1. Receive data object dictionary: adicionar objeto 0x6041, subíndice 0, UINT16 (nó 2).
2. Receive PDO: novo PDO com COB-ID 0x182 (nó 2 -> manager), comprimento 2 bytes, mapeando 6041:00.
3. (Transmit) análogo para 6040 com COB-ID 0x202 (manager -> nó 2).
4. Compilar: o aviso do COB-ID deve sumir e deve surgir entrada (%IB..) para a statusword. Anotar o endereço.
SUPOSIÇÕES: nó ID 2 (vem do coordenador); qual EDS/modelo do drive vale; transmission type e uso de SYNC; que a interface Siemens aceite essas entradas; 0x182 só vale se o drive estiver no padrão de fábrica.

## PLCSIM Advanced e 1505SP F V30.1 (Siemens, manual PLCSIM Advanced V6.0 UPD1, 02/2024)
- Família Software/Open Controller listada, incl. CPU 1505SP F; nota de rodapé: firmware 30.0 e 30.1 suportados; trocar firmware exige nova instância; PC station não suportado.
- Compatibilidade declarada: TIA V14 a V19. V20 NÃO confirmado (manual é anterior; texto lido parcialmente, 100k de 120k caracteres).
- Módulos de comunicação/CPs: não suportados; I/O módulos configurados e fieldbus (PROFINET IO, PROFIBUS DP) não simulados. CANopen não citado no trecho lido -> assumir não simulado.
- API (C++/C#) para co-simulação existe; lista de tags/endereços acessíveis está no manual da API (não lido). Para o ESA, confirmar leitura/escrita de I/O por endereço na API antes de depender dela.

## CORREÇÃO ao roteiro da statusword (17:09) — versão vigente
- O Transmit PDO já existe no -KF002.70: PDO-001, COB-ID 202, índice 2000 com 2 subíndices de 8 bits (tags Transmit OD_1.01 e OD_1.02). O passo 3 do roteiro anterior (criar Transmit 0x202/6040) NÃO deve ser feito (duplicaria o envio).
- Recepção: criar no Receive data object dictionary um objeto com 2 subíndices de 8 bits, no índice sugerido pelo TIA, e o primeiro Receive PDO com COB-ID 182. Inferência (não confirmada): esse dicionário é o do próprio Manager, não o do drive; o índice não precisa ser 6041. Baseada no envio já configurado.
- A causa do aviso "This COB ID is not assigned to a valid receive PDO" NÃO está confirmada; pode referir-se também ao COB-ID 202 do lado do nó.
- CANopen transmite o byte menos significativo primeiro (little-endian): o programa deve montar a palavra de 16 bits com a ordem certa dos 2 bytes.
- Pendente: versão do PLCSIM Advanced do usuário.

## Receive PDO configurado e compilado (17:1x) — marco
TIA offline, Teste_CM_CAN, só -KF002.70 (sem download; AMR e Transmit PDO-001/202 intocados):
- Receive data object dictionary: objeto 2001 hex (Receive OD_1, índice sugerido pelo TIA), 2 subíndices Unsigned8: 2001.01 e 2001.02.
- Receive PDO-001 ativo, COB-ID 182 hex (campo confirmado como hex; o Transmit aparece como 202 hex), 11 bit, transmissão "Manufacturer-specific event control", alocação 2001.01, 2001.02.
- Compilação: 0 erros, 4 avisos: download completo necessário; COB ID sem PDO de recepção válido (persiste); COB ID sem PDO de envio válido (NOVO); módulo sem sub-rede. Projeto salvo.
- IO tags (lidas da Default tag table; a aba IO tags da tela mostrou "No IO tags available"): Status %IB0 (Byte); Control %QB0 (Byte, confirmado); Transmit OD_1.01 %QB1 e OD_1.02 %QB2 (USInt); novos Receive OD_1.01 %IB1 e OD_1.02 %IB2 (USInt). Manager: Input 0 / Output 0 de 128 bits.
- Os avisos de COB ID persistem após criar o PDO de recepção 182: a causa NÃO está resolvida. Hipótese: os avisos se referem ao lado do nó (drive), que não está configurado como escravo.
- Watch table Teste_CAN agora tem %IW14 (Modify 16#0001), %QW14 (Modify 16#000F) e tags Status/Transmit (preenchida por outra origem).
- Pendente: download e novo teste de I/O com %IB1/%IB2 (PLCSIM -> TIA) e %QB1/%QB2 (TIA -> PLCSIM).

## MARCO: teste dos dois sentidos no PLCSIM V20 (17:2x)
Autorizado pelo Nagabe (reinicializar DBs e baixar gerenciamento de usuários, só neste simulador). Destino confirmado como simulador (rota pela interface PLCSIM; "Load preview: loaded from a simulated PLC").
- Download pela tela (Openness recusa download em CPU F): "Loading completed (errors: 0; warnings: 0)". Ações aceitas: Re-initialize DBs, download de user management, Text libraries. PLC virtual (Instance_1, Software PLC_2) em RUN. IP X1 do PLC na interface PLCSIM = 192.168.0.1 (e não 192.168.73.1 como se supunha).
- Sentido 1, drive->PLC (PLCSIM->TIA): OK. IB1:P=16#37 e IB2:P=16#02 no PLCSIM; TIA leu %IB1=55, %IB2=2; %IB0=00.
- Sentido 2, PLC->drive (TIA->PLCSIM): OK. QB1/QB2 zerados no PLCSIM, TIA mostrou 00/00; Modify now %QB1=16#0F, %QB2=16#05; PLCSIM mostrou QB1=0F, QB2=05; QB0=00.
- LIMITE: prova o caminho de dados dos bytes do CANopen Manager dentro do PLCSIM (imagem de processo). NÃO prova comunicação CAN real com o drive, nem resolve os avisos de COB ID.
- Estado: TIA online com Modify aplicado em %QB1=0F/%QB2=05; projeto não salvo desde o download (salvar offline); Teste_CAN ganhou linhas %IB1/%IB2 em tela.
- Próximo: o ESA fazer o papel dos drives por esses bytes; decidir como trocar dados programaticamente (PLCSIM Advanced V20 não confirmado).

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

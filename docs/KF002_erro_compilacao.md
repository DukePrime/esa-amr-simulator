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
Compilação de 13:09:22 (anterior à senha). Próximo passo: definir a senha e recompilar; aguardando confirmação do usuário no TIA Portal.

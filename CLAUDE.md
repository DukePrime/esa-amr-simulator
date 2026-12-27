# CLAUDE.md — ESA

## Projeto
ESA (Engineering Simulator for AMRs): simulador 3D e plataforma de ensino de AMRs industriais. A fonte de verdade é `docs/roadmap/ESA_Projeto_Visao_Arquitetura_Roadmap_NEMS_Solutions_v1.1.md`. Leia as seções 1, 17, 18, 20 e 24 antes de propor trabalho.

## Regras de engenharia (do documento mestre)
- Nenhum componente, parâmetro, frequência, tolerância ou endereço é atribuído ao AMR de referência sem evidência nos arquivos reais (projeto TIA, elétrica, 3D, BOM).
- Separar sempre: informação confirmada, hipótese e decisão de projeto. Citar a origem.
- **Padrão obrigatório (decisão do usuário, 26/12/2026):** a programação do projeto TIA original do AMR é a referência do ESA. Reaproveitar os blocos dele (inclusive LSimoveC) no projeto de teste, no PC do usuário. Blocos Siemens e do integrador **não** vão para o GitHub. Erro na lógica original: mostrar ao usuário antes de mudar. Nunca alterar o projeto AMR original.
- **Regra permanente (usuário, 27/12/2026):** todas as lógicas vêm do TIA original. O comando é sempre bidirecional: o que o TIA envia tem que surtir efeito no ESA, e o ESA devolve o retorno. Quando ligado ao PLC, o Godot não inventa comportamento. Bloco que não puder ser copiado, ou erro na lógica original: não alterar; informar qual e por quê.
- O componente é uma entidade única (ID) ligada a 3D, circuito, I/O, tag, bloco PLC, comportamento simulado, alarme e exercício.
- O ESA é didático: não certifica PL/SIL, não valida funções de segurança. Identificar visualmente dado real, simulado e não validado.
- **Plataforma: Godot** (decisão do usuário, 26/12/2026). A versão web (three.js) é protótipo e referência. OPC UA e SQLite são candidatos, ainda não decididos.
- PGV: fabricante e modelo ainda a confirmar; não presumir.

## Fase atual
Fase 1 — Descoberta: inventário, versões TIA/firmware, análise do projeto-fonte S7-1500, pendências da seção 20.

## Idioma
Documentação e comunicação em português (Brasil).

## Contexto local
Pasta de trabalho do usuário: `D:\! Selettra IA\ESA`. Projetos paralelos: AutoTIA (`D:\! Selettra IA\AutoTIA`) e REA.

## Documentação viva (regra do usuário, 24/12/2026)
- **Sempre** criar e atualizar: `docs/CRONOLOGIA.md` (etapas com data, evidência e status), `docs/MARCOS.md` (marcos e estado) e `docs/instrucoes/` (passo a passo reproduzível). A equipe do usuário depende disso para entender etapas e cronologia.
- Status só vira **Validado** com confirmação do usuário ou teste registrado; caso contrário, **Em revisão**.
- Toda etapa nova gera uma linha na cronologia no mesmo commit que o resultado.

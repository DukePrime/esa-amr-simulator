# ESA — Inventário (Fase 1, passo 1)

Data: 24/12/2026 · Status: **rascunho para validação** · Origem: listagem de pastas do computador do usuário e leitura do Manual de Operação Rev25 e das notas de simulação PLCSIM. O projeto TIA, o PDF elétrico e o modelo 3D ainda **não foram abertos**; só foram listados.

> Regra do projeto: o que está marcado como *hipótese* ou *a confirmar* não pode virar requisito. Arquivos do cliente não entram neste repositório.

## 1. Candidato a AMR de referência

Projeto interno **SL250905 — AGVs Logísticos Ônibus (MBB / Dürr)**, na pasta `D:\! Selettra IA\AutoTIA\Projetos Selettra\Mercedes\SL250905 - AGV_Logístico_Onibus`. É o único projeto completo (elétrica + 3D + TIA + manual) encontrado até agora. **Falta o usuário confirmar que este é o AMR de referência do ESA.**

## 2. Arquivos encontrados (caminhos relativos à pasta acima)

| Área | Arquivo | Formato | Tamanho | Aberto? |
|---|---|---|---|---|
| Elétrica | `2 - Projeto Elétrico/E250905.AGV.001 … MBB_R1V3.pdf` | PDF | 7,8 MB | não |
| Mecânica / 3D | `3 - Projeto Mecânico/SL250905 - AGVs Logísticos Ônibus MBB - Durr.glb` | **GLB (glTF binário)** | 70 MB | não |
| CLP | `4 - Software/CLP/SL250905 - AGV_Log_Onibus2.0_V20/…ap20` | TIA Portal V20 | 100 arquivos | não |
| CLP (cópia p/ simulação) | `…AGV_Log_Onibus2.0_V20_2/…ap20` | TIA Portal V20 | 137 arquivos | não |
| CLP | `…_V20_2.backup`, `ET200SPCM_CANConfig_Selettra_2026-12-24.scl`, manual CM CAN (PDF e TXT) | misto | — | só as notas |
| CLP | `Simulacao_PLCSIM_Alteracoes_2026-12-24.md` | MD | 5,8 KB | **sim** |
| IHM | `4 - Software/IHM/` (Alarmes, Arquivos, Imagens PT/EN, telas demarcadas, `descricoes_telas_IHM_EN.md`) | PNG/XML/MD | ~133 imagens | só listado |
| Documentação | `1 - Documentos Gerados/Manual de Operacao/` (Rev25 em MD, DOCX e HTML; v1.0 PT; rascunhos Rev03–24) | MD/DOCX/HTML | 0,6 a 23 MB | **sim (MD Rev25)** |
| Outras pastas | `4 - Software/Inversor-Drive`, `Rede`, `Scanner`, `Tabela de Interlocks`, `1 - Documentos Gerados/AFD` | — | **nenhum arquivo visível** | — |

## 3. Respostas às 10 pendências da seção 20 do RoadMap

| # | Pendência | Resposta até agora | Evidência | Estado |
|---|---|---|---|---|
| 1 | Modelo, fabricante e versão do AMR | AMR logístico para ônibus, "N-PIVOT", projeto SL250905, cliente MBB / Dürr. Versão do equipamento não encontrada | Manual Rev25 (título, seção 6.1) | parcial |
| 2 | Versão do TIA e firmware da CPU | TIA Portal **V20**, PLCSIM V20 Upd2. Manual cita CPU Open Controller 6ES7677-2SB43-0GB1 (1515SP PC2). A cópia de simulação usa software controller 1505SP F V30.1 | Manual 3.10.1; notas PLCSIM | provável sem conflito: a 1505SP F é o software controller que roda no Open Controller 1515SP PC (conhecimento geral, **a confirmar** na BOM ou no TIA do SL250905) |
| 3 | Versões SIMOVE Carrier Control e ANS+ | Biblioteca **LSimoveC** está no programa (4 blocos citados, com 10 avisos de biblioteca). ANS+ executa na CPU e é acessado por interface web. Versões não encontradas | Notas PLCSIM; manual 3.10.1 e 6.4 | parcial |
| 4 | Fabricante e modelo do PGV | **Não identificado.** Manual descreve leitura de linha de navegação e códigos Data Matrix (DMC), com sensores frontal e traseiro, coordenadas X, Y e A | Manual 4.6 | **aberto** |
| 5 | Dispositivos de indução e frequências | **Não aparece no manual.** O PGV lê "linha" e DMC; indução por frequência não foi encontrada. Hipótese: o AMR não usa indução | Manual 4.6, 5.7 | **aberto (hipótese)** |
| 6 | Formato do modelo 3D | **GLB**, 70 MB. Hierarquia e escala ainda não verificadas | listagem de pasta | parcial |
| 7 | Software dos diagramas | PDF com código `E250905.AGV.001`. Formato nativo não encontrado | listagem de pasta | parcial |
| 8 | Interfaces com S7-1500 / PLCSIM | **PLCSIM V20 funcionou** na cópia `_V20_2` (com 2 ressalvas: 4 blocos LSimoveC desligados da biblioteca e módulo CAN com bloco substituto não validado). Existe também um leitor offline do AutoTIA | Notas PLCSIM | parcial |
| 9 | Licença e reuso do código-fonte | Bloco FB1515 da Siemens tem proteção de know-how, sem senha. Direitos sobre o código do cliente **não definidos** | Notas PLCSIM | **aberto (jurídico)** |
| 10 | SO e distribuição do ESA | Computador do usuário é Windows. Decisão de distribuição (desktop ou web) não tomada | — | **aberto (decisão)** |

## 4. Fatos técnicos confirmados no manual (Rev25)

- **CLP:** CPU Open Controller (6ES7677-2SB43-0GB1). Ela executa a aplicação, o **ANS+** e a comunicação com o Fleet Manager (chamado Master Control, MC).
- **I/O (ET 200SP):** F-DI 8x24VDC HF, F-DQ 8x24VDC/0,5A HF, DI 16x24VDC ST, DQ 16x24VDC/0,5A ST e **CM CAN**.
- **IHM:** SIMATIC HMI MTP400 Unified Basic Panel. Telas: inicial, bateria, navegação, ANS, PGV, rota, exclusão, carregador, manual, segurança, elevação, status CAN, sistema, alarmes e histórico.
- **Scanner de segurança e navegação:** SICK microScan3.
- **Rede:** PROFINET; WLAN com SCALANCE WUM763-1 e módulo de licença SCALANCE W700.
- **Modos:** Manual (joystick, seletora física; scanner laser desabilitado) e Automático (missões do MC).
- **Funções do equipamento:** mesa elevatória, carregamento de bateria, parada precisa, referenciamento dos motores, LOTO, hibernação, lista de falhas com glossário (seções 7 e 9).

## 5. Lacunas e riscos

1. Projeto TIA, PDF elétrico e GLB só foram listados. Faltam abrir, contar blocos, tags, páginas e peças.
2. Pastas Inversor-Drive, Rede, Scanner, Tabela de Interlocks e AFD parecem vazias. Sem a lista de interlocks, a máquina de estados terá que ser extraída do código.
3. A cópia de simulação tem blocos alterados (LSimoveC, FB1515 e FB162 substituídos). **Nunca usar a cópia como fonte de verdade nem carregar no AGV.** Usar o projeto original para a extração.
4. O manual de operação é gerado (inclui rascunhos Rev03–24): tratar como documentação do cliente, não como especificação do ESA.
5. Dados de cliente (Mercedes / Dürr): definir com a NEMS o que pode ser reaproveitado no ESA antes de publicar qualquer trecho.

## 6. Próximos passos sugeridos

1. Usuário confirma que SL250905 é o AMR de referência (e o PGV, se souber).
2. Abrir o PDF elétrico e extrair lista de componentes, BOM e folhas (responde 4, 5 e 7).
3. Inspecionar o GLB: nós, hierarquia, escala e peso (responde 6 e RNF-05).
4. Exportar do projeto TIA original (somente leitura): blocos, tags, estados e alarmes (responde 2, 3 e 8).
5. Montar a primeira versão da matriz de rastreabilidade (Apêndice A do RoadMap).

## 7. Informações de outros projetos do usuário (relatos, não verificados)

- **Alarmes ANS+:** o projeto SIEMENS tem `alarmes_ANS_revisado.tsv` (~178 linhas; colunas ID, CL, descrição EN/PT, possíveis falhas e sugestão de correção) e uma versão por tópico em `ans-alarmes/final/`. Candidato a base da base de falhas (seção 13 do RoadMap). Também há o manual de sistema ANS+ V2.20 e a descrição do sistema SIMOVE v3.0 (ajudam na pendência 3).
- **Manual de outro AMR (Scania, E231012.AMR.001):** lista a mesma CPU 1515SP PC2 F (6ES7677-2SB43-0GB1). É outro modelo, serve só como comparação.
- **REA 7.1.0:** servidor MCP no PC do usuário, voltado a binários e apps. Não trata GLB nem PDF elétrico; para esses dois usar scripts comuns.

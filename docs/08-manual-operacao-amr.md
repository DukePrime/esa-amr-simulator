# 08 — Manual de Operação do AMR (ficha)

Data: 27/12/2026 · Status: **Em revisão** (leitura pelo Claude; falta conferência do usuário)

## Origem
- Arquivo: `Manual_de_Operacao_AGVs_Logistico_Onibus_MBB_Durr_v1.0_22122026_pt.pdf`, 248 páginas, versão 1.0 de 22/12/2026, em português. Autor nos metadados: Eduardo Nagabe. Enviado pelo usuário em 27/12/2026.
- Documento do integrador/cliente (Selettra, Dürr Brasil, Mercedes-Benz do Brasil). **Não vai para o GitHub.** O original, o texto extraído para busca e esta ficha ficam em `07_Operacao/Manuais_Operador/` nos arquivos do projeto (`esa-estrutura/`). Este arquivo é só a ficha, sem dados pessoais.
- Os blocos de aprovação e contatos das páginas 2 e 3 não foram copiados para o repositório.

## Conteúdo (capítulos e páginas do PDF)
| Cap. | Tema | Páginas |
|---|---|---|
| 1–2 | Geral, avisos de segurança, objetivo | 10–19 |
| 3 | Visão geral: topologia, PROFINET, vistas do AMR, CLP, expansões, IHM, scanner, W-LAN, BMS, PGV, sensor de frequência, switch, drives, encoders | 20–44 |
| 4 | IHM: layout e telas (inicial, bateria, navegação, ANS, PGV, rota, exclusão, carregador, manual, segurança, elevação, status CAN, sistema, alarmes, histórico) | 45–92 |
| 5 | Procedimentos: modos manual e automático, scanner, sinalização, navegação (ANS+, frequência, PGV), rearme de falha, hibernação, mesa elevatória, carregamento, LOTO, referenciamento dos motores, parada precisa | 93–124 |
| 6 | Configurações: raio de curva N-Pivot, velocidades, áreas de segurança, navegação | 125–129 |
| 7 | Lista de falhas numerada por classe (ANS, bateria/BMS, disjuntores, CANopen, painéis, célula de carga, PGV, emergência, scanner, drives de direção, tração e elevação, PROFINET, VDA 5050, controlador mestre) | 130–240 |
| 8–10 | Consulta ao projeto elétrico e à manutenção, glossário das falhas, anotações | 241–247 |

## Uso no ESA (proposto, ainda não decidido)
- **Alarme e exercício:** o cap. 7 traz, para cada falha, número, classe, causa, ação do operador e ação da manutenção. É a fonte natural da entidade "alarme" do componente (CLAUDE.md) e de exercícios de diagnóstico.
- **Modos de operação e rearme:** cap. 5 (manual, automático, rearme de falha, hibernação, parada precisa) alimenta o comportamento simulado e os exercícios. Conferir contra o programa TIA original, que é a referência.
- **Telas da IHM:** cap. 4 documenta as telas reais; serve de base para o painel do Godot, identificando o que é dado real e o que é simulado.

## Informação confirmada pelo manual (origem: glossário, p. 245–246)
- Drives de tração TL1/TL3 e de direção TL2/TL4 e elevação TL5–TL8: MOONS MBDV (coerente com o que já está no projeto).
- Encoders absolutos CANopen de direção (BS1, BS4) e de elevação (BS2, BS3, BS5, BS6): TZBOT.
- **PGV (BY1 dianteiro, BY2 traseiro): Pepperl+Fuchs PGV100, via PROFINET.** Isto responde a pendência "PGV: fabricante e modelo a confirmar" do `CLAUDE.md`, mas a origem é um manual escrito pelo integrador. **Em revisão:** conferir no projeto elétrico (BOM) antes de tratar como confirmado.
- Scanners de segurança (FQ1, FQ2): SICK microScan3. Cliente W-LAN XF3: Siemens Scalance WUM763-1. Sensor de frequência: Götting HG G-19370Y0B.
- Divergência já registrada no próprio manual: na planilha de alarmes, "Steering Front: TL1 Motor Over Temperature" cita TL1, mas o driver de direção dianteiro é o TL2 (confirmada pelo usuário).

## Pendências
1. Usuário conferir a ficha e dizer se o manual v1.0 substitui o Rev25 (MD) citado em `01-inventario.md`.
2. Cruzar as falhas do cap. 7 com a lista de alarmes da IHM e com o projeto TIA (nenhuma falha foi atribuída a componente do ESA ainda).
3. Conferir PGV100 contra a BOM do projeto elétrico.

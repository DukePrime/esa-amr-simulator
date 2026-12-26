// Gera bridge/plc/Drives_Real.scl (DB + FC) e Main_real.s7dcl para o mapa real, 4 drives (TL1–TL4 = M1–M4).
// Uso: node scripts/gen-plc-scl.mjs
import { writeFileSync } from 'node:fs';

// v4 (26/12/2026): controle de ângulo da direção (TL2 dianteira e TL4 traseira). O encoder simulado vem em %IB49..52 (TL2) e %IB53..56 (TL4), 6004 U32, centro 32768, 1440 graus em 65536 (DECISÃO DE PROJETO).
//     Malha proporcional como no AMR real (LSimoveC SteeringControl): RPM = kP x (alvo - ângulo), limitado por RpmMax; kP, RpmMax e zona morta são ESTIMADOS (os do AMR real não foram lidos). O drive segue em modo velocidade (3), como no AMR real.
// v3 (26/12/2026): contador de vida da ponte em %IB63 (recurso só do simulador, fora do mapa real dos drives): se parar de mudar por 1 s -> Erro 5 / Estado 90 nos drives em operação e partida bloqueada.
// v2 (26/12/2026): em Estado 40, se o drive sair de operação habilitada -> Erro 4, Estado 90 (comando e velocidade a zero). Não religa sozinho: exige ReconhecerFalha e nova borda de Iniciar.
const DB = 'DB_Drives_Real';
const lines = [];
const L = (s = '') => lines.push(s);

L(`DATA_BLOCK "${DB}"`);
L(`{ S7_Optimized_Access := 'FALSE' }`);
L('VERSION : 0.1');
L('NON_RETAIN');
L('   STRUCT');
L('      Ponte_Contador : Byte;         // lido de %IB63 (contador de vida da ponte; SÓ SIMULADOR, não existe no AMR real)');
L('      Ponte_ContadorAnt : Byte;      // uso interno');
L('      Ponte_Ok : Bool;               // TRUE enquanto o contador da ponte muda (tolerância 1 s)');
L('      Ponte_Tempo : TON_TIME;        // uso interno');
for (let d = 1; d <= 4; d++) {
  const p = `TL${d}_`;
  L(`      ${p}Iniciar : Bool;            // COMANDO: inicia a partida (0006, 0007, 000F)`);
  L(`      ${p}IniciarAnt : Bool;         // uso interno: detecta nova borda de Iniciar`);
  L(`      ${p}Parar : Bool;              // COMANDO: desliga a operação (controlword 0000)`);
  L(`      ${p}ReconhecerFalha : Bool;    // COMANDO: reset de falha (0080)`);
  L(`      ${p}VelocidadeRpm : Int;       // COMANDO: velocidade desejada em rpm (só vale em operação)`);
  L(`      ${p}PulsosPorVolta : DInt := 10000;  // ESTIMADO (PulsesPerRevolution do AMR real NÃO lido)`);
  L(`      ${p}AceleracaoPps : UDInt := 50000;  // ESTIMADO, pulsos/s2 (ProfileAcceleration 6083)`);
  L(`      ${p}DesaceleracaoPps : UDInt := 50000; // ESTIMADO, pulsos/s2 (ProfileDeceleration 6084)`);
  L(`      ${p}Estado : Int;              // 0 parado, 10 pronto, 20 ligar, 30 habilitar, 40 operando, 90 erro`);
  L(`      ${p}Erro : Int;                // 0 sem erro, 1 tempo esgotado, 2 drive em falha, 3 sem resposta (statusword 0000), 4 drive saiu de operação, 5 ponte sem vida (v3)`);
  L(`      ${p}ControlWord : Word;        // enviado ao drive`);
  L(`      ${p}StatusWord : Word;         // lido do drive`);
  L(`      ${p}VelocidadePps : DInt;      // enviada ao drive (pulsos/s)`);
  L(`      ${p}VelocidadeRealPps : DInt;  // lida do drive (pulsos/s)`);
  L(`      ${p}CodigoErro : Word;         // ErrorCode do drive (603F)`);
  if (d === 2 || d === 4) {
    L(`      ${p}ControleAngulo : Bool;     // COMANDO (v4): TRUE = o PLC calcula VelocidadeRpm para levar a roda ao AnguloAlvoGraus`);
    L(`      ${p}AnguloAlvoGraus : Real;    // COMANDO (v4): ângulo pedido da roda, graus (limitado a +-90)`);
    L(`      ${p}AnguloGraus : Real;        // lido do encoder simulado, graus da roda`);
    L(`      ${p}AnguloRaw : UDInt;         // 6004 Position Value do encoder simulado (centro 32768)`);
    L(`      ${p}ErroAnguloGraus : Real;    // alvo - ângulo`);
    L(`      ${p}KpRpmPorGrau : Real := 20.0;  // ESTIMADO (kP do AMR real NÃO lido)`);
    L(`      ${p}RpmMax : Int := 200;       // ESTIMADO (omegaMax do AMR real NÃO lido)`);
    L(`      ${p}ZonaMortaGraus : Real := 0.2; // ESTIMADO`);
  }
  L(`      ${p}EstadoAnt : Int;           // uso interno`);
  L(`      ${p}Tempo : TON_TIME;          // uso interno: tempo limite de cada passo`);
}
L('   END_STRUCT;');
L('BEGIN');
L('END_DATA_BLOCK');
L();
L('FUNCTION "FC_Drives_Real" : Void');
L(`{ S7_Optimized_Access := 'TRUE' }`);
L('VERSION : 0.1');
L('BEGIN');
L('   // Partida CiA 402 e velocidade dos 4 drives no MAPA REAL do AMR (didático, ESA). Chame a cada ciclo no OB Main.');
L('   // Módulo de teste: byte 0 = Manager; drive n: saída %QB(1+16*(n-1)).. (16 B), entrada %IB(1+12*(n-1)).. (12 B).');
L('   // Inteiros em ordem CANopen (byte menos significativo primeiro). Modo 3 = Profile Velocity, copiado também no byte Reserved.');
L();
L('   // Vigilância da ponte: o contador em %IB63 muda a cada ~100 ms enquanto a ponte vive.');
L(`   "${DB}".Ponte_Contador := %IB63;`);
L(`   IF "${DB}".Ponte_Contador <> "${DB}".Ponte_ContadorAnt THEN`);
L(`      "${DB}".Ponte_ContadorAnt := "${DB}".Ponte_Contador;`);
L(`      "${DB}".Ponte_Tempo(IN := FALSE, PT := T#1s);`);
L('   ELSE');
L(`      "${DB}".Ponte_Tempo(IN := TRUE, PT := T#1s);`);
L('   END_IF;');
L(`   "${DB}".Ponte_Ok := NOT "${DB}".Ponte_Tempo.Q;`);
for (let d = 1; d <= 4; d++) {
  const q = 1 + 16 * (d - 1), i = 1 + 12 * (d - 1);
  const S = (f) => `"${DB}".TL${d}_${f}`;
  L();
  L(`   // ===== TL${d} (M${d}, Node ID ${d + 1}): saída %QB${q}..%QB${q + 15}, entrada %IB${i}..%IB${i + 11} =====`);
  L(`   ${S('StatusWord')} := SHL(IN := BYTE_TO_WORD(%IB${i + 1}), N := 8) OR BYTE_TO_WORD(%IB${i});`);
  L(`   ${S('VelocidadeRealPps')} := DWORD_TO_DINT(SHL(IN := BYTE_TO_DWORD(%IB${i + 5}), N := 24) OR SHL(IN := BYTE_TO_DWORD(%IB${i + 4}), N := 16) OR SHL(IN := BYTE_TO_DWORD(%IB${i + 3}), N := 8) OR BYTE_TO_DWORD(%IB${i + 2}));`);
  L(`   ${S('CodigoErro')} := SHL(IN := BYTE_TO_WORD(%IB${i + 7}), N := 8) OR BYTE_TO_WORD(%IB${i + 6});`);
  L();
  L(`   IF ${S('Estado')} <> ${S('EstadoAnt')} THEN`);
  L(`      ${S('EstadoAnt')} := ${S('Estado')};`);
  L(`      ${S('Tempo')}(IN := FALSE, PT := T#3s);`);
  L('   ELSE');
  L(`      ${S('Tempo')}(IN := (${S('Estado')} = 10) OR (${S('Estado')} = 20) OR (${S('Estado')} = 30), PT := T#3s);`);
  L('   END_IF;');
  L();
  L(`   IF (${S('Estado')} >= 10) AND (${S('Estado')} < 90) THEN`);
  L(`      IF NOT "${DB}".Ponte_Ok THEN`);
  L(`         ${S('Erro')} := 5; ${S('Estado')} := 90;           // ponte sem vida (contador %IB63 parado)`);
  L(`      ELSIF ${S('StatusWord')} = 16#0000 THEN`);
  L(`         ${S('Erro')} := 3; ${S('Estado')} := 90;           // sem resposta`);
  L(`      ELSIF (${S('StatusWord')} AND 16#004F) = 16#0008 THEN`);
  L(`         ${S('Erro')} := 2; ${S('Estado')} := 90;           // drive em falha`);
  L(`      ELSIF ${S('Tempo')}.Q THEN`);
  L(`         ${S('Erro')} := 1; ${S('Estado')} := 90;           // tempo esgotado`);
  L('      END_IF;');
  L('   END_IF;');
  L();
  L(`   CASE ${S('Estado')} OF`);
  L('      0:');
  L(`         ${S('ControlWord')} := 16#0000;`);
  L(`         IF ${S('Iniciar')} AND (NOT ${S('IniciarAnt')}) AND (NOT ${S('Parar')}) AND (${S('Erro')} = 0) AND "${DB}".Ponte_Ok THEN ${S('Estado')} := 10; END_IF;   // só parte em nova borda de Iniciar`);
  L('      10:');
  L(`         ${S('ControlWord')} := 16#0006;`);
  L(`         IF (${S('StatusWord')} AND 16#006F) = 16#0021 THEN ${S('Estado')} := 20; END_IF;`);
  L('      20:');
  L(`         ${S('ControlWord')} := 16#0007;`);
  L(`         IF (${S('StatusWord')} AND 16#006F) = 16#0023 THEN ${S('Estado')} := 30; END_IF;`);
  L('      30:');
  L(`         ${S('ControlWord')} := 16#000F;`);
  L(`         IF (${S('StatusWord')} AND 16#006F) = 16#0027 THEN ${S('Estado')} := 40; END_IF;`);
  L('      40:');
  L(`         ${S('ControlWord')} := 16#000F;`);
  L(`         IF ${S('Parar')} THEN`);
  L(`            ${S('Estado')} := 0;`);
  L(`         ELSIF (${S('StatusWord')} AND 16#006F) <> 16#0027 THEN`);
  L(`            ${S('Erro')} := 4; ${S('Estado')} := 90;   // drive saiu de operação habilitada: falha, comando e velocidade a zero; NÃO religa sozinho`);
  L('         END_IF;');
  L('      90:');
  L(`         IF ${S('ReconhecerFalha')} THEN`);
  L(`            ${S('ControlWord')} := 16#0080;   // reset de falha do drive`);
  L(`            IF "${DB}".Ponte_Ok AND (${S('StatusWord')} <> 16#0000) AND ((${S('StatusWord')} AND 16#004F) <> 16#0008) THEN ${S('Erro')} := 0; ${S('Estado')} := 0; END_IF;   // só limpa depois do reconhecimento`);
  L('         ELSE');
  L(`            ${S('ControlWord')} := 16#0000;`);
  L('         END_IF;');
  L('   ELSE');
  L(`      ${S('Estado')} := 0;`);
  L('   END_CASE;');
  L();
  L(`   ${S('IniciarAnt')} := ${S('Iniciar')};`);
  if (d === 2 || d === 4) {
    const e = d === 2 ? 49 : 53;
    L(`   // Encoder simulado %IB${e}..%IB${e + 3} (6004 U32, centro 32768, 1440 graus em 65536) e malha proporcional de ângulo (v4)`);
    L(`   ${S('AnguloRaw')} := DWORD_TO_UDINT(SHL(IN := BYTE_TO_DWORD(%IB${e + 3}), N := 24) OR SHL(IN := BYTE_TO_DWORD(%IB${e + 2}), N := 16) OR SHL(IN := BYTE_TO_DWORD(%IB${e + 1}), N := 8) OR BYTE_TO_DWORD(%IB${e}));`);
    L(`   ${S('AnguloGraus')} := (UDINT_TO_REAL(${S('AnguloRaw')}) - 32768.0) * 1440.0 / 65536.0;`);
    L(`   IF ${S('AnguloAlvoGraus')} > 90.0 THEN ${S('AnguloAlvoGraus')} := 90.0; END_IF;`);
    L(`   IF ${S('AnguloAlvoGraus')} < -90.0 THEN ${S('AnguloAlvoGraus')} := -90.0; END_IF;`);
    L(`   ${S('ErroAnguloGraus')} := ${S('AnguloAlvoGraus')} - ${S('AnguloGraus')};`);
    L(`   IF ${S('ControleAngulo')} AND (${S('Estado')} = 40) THEN`);
    L(`      IF ABS(${S('ErroAnguloGraus')}) < ${S('ZonaMortaGraus')} THEN`);
    L(`         ${S('VelocidadeRpm')} := 0;`);
    L('      ELSE');
    L(`         ${S('VelocidadeRpm')} := REAL_TO_INT(${S('KpRpmPorGrau')} * ${S('ErroAnguloGraus')});`);
    L(`         IF ${S('VelocidadeRpm')} > ${S('RpmMax')} THEN ${S('VelocidadeRpm')} := ${S('RpmMax')}; END_IF;`);
    L(`         IF ${S('VelocidadeRpm')} < -${S('RpmMax')} THEN ${S('VelocidadeRpm')} := -${S('RpmMax')}; END_IF;`);
    L('      END_IF;');
    L('   END_IF;');
    L();
  }
  L('   // Velocidade: rpm -> pulsos/s (rpm x PulsosPorVolta / 60), só em operação');
  L(`   IF ${S('Estado')} = 40 THEN`);
  L(`      ${S('VelocidadePps')} := LREAL_TO_DINT(INT_TO_LREAL(${S('VelocidadeRpm')}) * DINT_TO_LREAL(${S('PulsosPorVolta')}) / 60.0);`);
  L('   ELSE');
  L(`      ${S('VelocidadePps')} := 0;`);
  L('   END_IF;');
  L();
  L('   // Saída para o drive (16 B, ordem CANopen)');
  L(`   %QB${q} := WORD_TO_BYTE(${S('ControlWord')});`);
  L(`   %QB${q + 1} := WORD_TO_BYTE(SHR(IN := ${S('ControlWord')}, N := 8));`);
  for (let k = 0; k < 4; k++) L(`   %QB${q + 2 + k} := DWORD_TO_BYTE(SHR(IN := DINT_TO_DWORD(${S('VelocidadePps')}), N := ${8 * k}));`);
  L(`   %QB${q + 6} := 16#03;   // ModesOfOperation = 3 (Profile Velocity)`);
  L(`   %QB${q + 7} := 16#03;   // Reserved = cópia do modo (como no PLC do AMR)`);
  for (let k = 0; k < 4; k++) L(`   %QB${q + 8 + k} := DWORD_TO_BYTE(SHR(IN := UDINT_TO_DWORD(${S('AceleracaoPps')}), N := ${8 * k}));`);
  for (let k = 0; k < 4; k++) L(`   %QB${q + 12 + k} := DWORD_TO_BYTE(SHR(IN := UDINT_TO_DWORD(${S('DesaceleracaoPps')}), N := ${8 * k}));`);
}
L('END_FUNCTION');
writeFileSync(new URL('../bridge/plc/Drives_Real.scl', import.meta.url), lines.join('\n') + '\n');
writeFileSync(new URL('../bridge/plc/Main_real.s7dcl', import.meta.url), `{ S7_Optimized := "TRUE"; S7_PreferredLanguage := "LAD"; S7_Version := "0.1" }
ORGANIZATION_BLOCK "Main"
    { S7_Language := "SCL" }
    NETWORK
        "FC_Drives_Real"();
    END_NETWORK
END_ORGANIZATION_BLOCK
`);
console.log('gerado: Drives_Real.scl,', lines.length, 'linhas');

# Progreso: Sharp MZ-700 para la familia MiST

Organización: rwmist-devel. Origen: teiram/calypso-ports (commit 10a7fa0, 19/12/2026),
sharpmz700 v0.1; submódulos T80@f7f776b (teiram), mist-modules@d239442.

## Hecho
- Estructura del repo (como Altair8800_MiST). PLL 35,45/70,91 MHz desde 50 MHz; desde 27 MHz Quartus da 35,44/70,88 (21/16).
- Top de placa con macros; SDRAM_CLK invertido (DDIO) y captura en bajada; refresco a 70,9 MHz.
- Sin la opción Tape Input (no hay entrada de audio): la cinta viene del fichero.
- sim/run.sh (modelo CL2 a 70,9 MHz): 0 errores.

- 20/12: compilan las cuatro placas y cumplen tiempos (~6,5k LE, 150 kbit). RBF en
  releases/ (Quartus 17.0.2; MiST con 13.1.4).

- 20/12 (tarde): la primera versión de rtl/sdram.sv añadía un ciclo de latencia por un error
  del modelo de SDRAM del banco de pruebas (sacaba el dato un ciclo tarde). Corregido el
  modelo (CL2: dato tAC tras el 1.er flanco; retardos de pines 3/1 ns), la buena es captura
  en bajada y registro en subida sin ciclo extra. Recompiladas las cuatro placas.

- 20/12: HDMI en SiDi128 (IT6613, lo configura el ARM por I2C; FEATURES bit 14; i2c_master en
  el reloj de user_io). rtl/hdmi_sidi128.sv: segundo mist_video siempre a 31 kHz con
  VIDEO_CLEANER, HDMI_PCLK = reloj de vídeo invertido por DDIO, HDMI_RST fijo a 1, audio I2S
  copiado a los pines HDMI. hdmi_wait: reset de 2,5 s solo al encender. Reloj HDMI: 35,45 MHz (clk_sys), doblada, ce_divider 0. El vídeo no tiene reset.

## Pendiente
- Pruebas en placa.

## 21/12/2026: Quick Disk (versión 0.2 de Calypso, commits 824ecd9 y 6422a69)
- Traído: unidad MZ-1F11 e interfaz MZ-1E14 (rtl/quickdisk.sv de common/quickdisk, ROM
  rom/mz1e14.hex), opción OA y S0 "Mount Quick Disk" (imagen QD por user_io), reset al
  conectar la interfaz. Discos BASIC/GAMES/TOOLS/EMPTY.QD en releases/, quickdisk/mkqd.py y
  autorun.py.
- No traído: el SDRAM_CLK 2 ns adelantado de Calypso (aquí SDRAM_CLK invertido + captura en
  bajada, como antes).

## 22/12/2026: MZ-1500 y MZ-700 japonés (versión 0.3 de Calypso, commits a1ce13c y e02f3a4)
- Traído tal cual: machine, keyboard, tape, video, sn76489 (nuevo) y z80pio (nuevo), ROM
  cgrom_j, monitor_j y mz1500, mkqd.py, BASIC1500.QD y GAMES/TOOLS.QD nuevos. Rutas de
  $readmemh con ../../. Opción OBC "Model" (status[12:11]), que reinicia.
- VGA: mist_video a clk_sdram (70,9 MHz), ce_divider 7 en PAL y 4 en NTSC, como Calypso.
- HDMI (SiDi128): sigue a clk_sys (35,45 MHz), ce_divider 3 en PAL (igual que antes) y 4 en
  NTSC: una muestra por punto. Simulado (video.sv + mist_video con VIDEO_CLEANER): PAL 1136 x
  624, DE 640 x 400; NTSC 1129 x 524, DE 800 x 400, líneas todas iguales. En NTSC el punto
  mide 2 o 3 ciclos, alternos. Al cambiar entre PAL y NTSC la tele resincroniza una vez.
  Verilator reinicia los "integer pos = 0" de s_fix (video_cleaner.v): para simular hay que
  sacarlos fuera del always; en Quartus es correcto.
- Audio en estéreo (dos SN76489): I2S y dos dac sigma-delta en MiST/SiDi.
- sharpmz700.sdc: get_collection_size en vez de llength (el if del HDMI se cumplía siempre).
- M9K: 65 de 66 en MiST y SiDi. No cabe casi nada más de memoria en esas dos.
- MiST 8.440 LE, setup 3,04 / hold 0,13; SiDi 8.365, 2,44 / 0,14; SiDi128 9.674, 1,99 / 0,13;
  Poseidon 8.486, 2,40 / 0,12. RBF 20261222.
- Simulado con el banco de teiram: los tres modelos arrancan; MZ-1500 con BASIC1500.QD:
  PRINT 6*7 = 42.

## 25/12/2026: disqueteras (versión 0.4 de Calypso, commits c6ef215, 6e12024 y 49cb0d8)
- Traído tal cual: machine.sv, sd_mux.sv, rom/mz1e05.hex y common/floppy/floppy.sv; OSD S1/S2
  (DSK, D88, D77) y OD Floppy Speed. Las ROM de las dos interfaces de disco van en lógica
  (romstyle), porque no quedan M9K.
- Simulado con el banco de teiram: la orden F del monitor lee el disquete (47 bloques de CPM.DSK del
  MZ-800, que en el MZ-700 se queda en la carga) y BASIC.QD sigue funcionando (PRINT 6*7 = 42).
- Compilación (25/12, Quartus 17.0.2; MiST con 13.1.4):

| | MiST | SiDi | SiDi128 | Poseidon |
|---|---|---|---|---|
| Elementos lógicos | 12.241 (50 %) | 12.137 (54 %) | 13.399 (11 %) | 12.245 (8 %) |
| Bloques de memoria M9K | 65 de 66 | 65 de 66 | 70 de 432 | 65 de 720 |
| Peor setup / hold | 2,25 / 0,13 ns | 2,58 / 0,14 ns | 1,80 / 0,13 ns | 2,19 / 0,07 ns |

## 31/12/2026: escrituras en la SD
- rtl/user_io_sd.v (el de SharpMZ800_MiST): fija la imagen y el bloque 3 relojes antes de dar la orden al ARM, convierte en
  lectura una escritura a una unidad sin fichero (el firmware escribiría en la propia tarjeta si es la 0) y anula la que
  esté esperando si cambia el disco.
- floppy.sv (el de SharpMZ800_MiST): si se cambia el disco en mitad de una escritura, el resto no va al nuevo.
- quickdisk.sv (el de SharpMZ800_MiST): lo mismo para el Quick Disk.
- Simulado: sim/sd.sh, 3 semillas y 587 cambios de disco sin escrituras indebidas.
- Compilación (31/12, Quartus 17.0.2; MiST con 13.1.4):

| | MiST | SiDi | SiDi128 | Poseidon |
|---|---|---|---|---|
| Elementos lógicos | 12.316 (50 %) | 12.177 (55 %) | 13.493 (11 %) | 12.254 (8 %) |
| Bloques de memoria M9K | 65 de 66 | 65 de 66 | 70 de 432 | 65 de 720 |
| Peor setup / hold | 2,62 / 0,12 ns | 2,21 / 0,14 ns | 1,93 / 0,11 ns | 2,46 / 0,08 ns |

## 2/1/2027: user_io_sd.v, montaje justo antes de la escritura
- `rtl/user_io_sd.v` pasa a ser el mismo que el de los demás cores (QX10_MiST, 1/1/2027): anula también una escritura pedida
  en los tres relojes que siguen al montaje de otro disco, antes de que el core pueda saberlo. Es un caso muy improbable.
- `sim/sd.sh`, 3 semillas: 0 escrituras equivocadas.

- Compilación (2/1/2027, Quartus 17.0.2; MiST con 13.1.4):

| | MiST | SiDi | SiDi128 | Poseidon |
|---|---|---|---|---|
| Elementos lógicos | 12.319 (50 %) | 12.225 (55 %) | 13.508 (11 %) | 12.253 (8 %) |
| Bloques de memoria M9K | 65 de 66 | 65 de 66 | 70 de 432 | 65 de 720 |
| Peor setup / hold | 2,47 / 0,14 ns | 2,26 / 0,15 ns | 3,09 / 0,13 ns | 2,39 / 0,11 ns |

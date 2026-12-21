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

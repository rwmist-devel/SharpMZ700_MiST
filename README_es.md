# Sharp MZ-700 para MiST, SiDi, SiDi128 y Poseidon

[English version](README.md)

El Sharp MZ-700 de 1982, europeo y japonés, y el MZ-1500 de 1984, con 64 KB de RAM, el
casete, el Quick Disk, dos disqueteras, los joysticks MZ-1X03 y el generador de caracteres PCG-700, para las
placas de la familia MiST.

Es el core para Calypso de Manuel Teira
([teiram/calypso-ports](https://github.com/teiram/calypso-ports/tree/master/sharpmz700),
versión 0.4).

| | Poseidon | SiDi128 | MiST | SiDi |
|---|---|---|---|---|
| FPGA | EP4CGX150 | 10CL120 | EP3C25 | EP4CE22 |
| Vídeo | VGA 6 bits | VGA 8 bits | VGA 6 bits | VGA 6 bits |
| Audio | I2S | I2S | sigma-delta | sigma-delta |
| HDMI | – | sí, con sonido | – | – |

El vídeo es de 15 kHz, PAL a 50 Hz en el modelo europeo y NTSC a 60 Hz en los japoneses, y
pasa por el scandoubler (31 kHz) salvo que se desactive en la
configuración del firmware.

## HDMI (SiDi128)

En la SiDi128 el core también saca vídeo y sonido por el conector HDMI (transmisor
ITE IT6613). La imagen va siempre doblada, con las scanlines del OSD, y su reloj de píxel es
siempre el de 35,45 MHz del core: 1136 ciclos por 624 líneas a 50 Hz en el modelo europeo, y
1129 por 524 a 60 Hz en los japoneses, donde un punto ocupa 2 o 3 ciclos, alternándose.

- El ARM de la placa configura el transmisor por I2C 1 o 2 s después de cargar el core.
  El core espera en reset 2,5 s al encender (no tras el reset del OSD), para que su
  primera pantalla se vea en la tele.
- La salida HDMI tiene su propia cadena de vídeo (`rtl/hdmi_sidi128.sv`): siempre es de
  31 kHz, sea cual sea la opción 15/31 kHz de la salida VGA, su reloj de píxel es una
  salida fija de la PLL y la temporización del core sigue funcionando durante los
  resets, así que la tele no pierde el sincronismo al hacer reset ni al cambiar el OSD.
  Solo *Model* la hace sincronizar de nuevo, una vez, al pasar de 50 a 60 Hz o al revés.
  La FPGA nunca resetea el transmisor, porque se perdería la configuración del ARM.

## Estado

Compila y cumple tiempos en las cuatro placas (MiST con Quartus 13.1, las demás con 17.0):

| | MiST | SiDi | SiDi128 | Poseidon |
|---|---|---|---|---|
| Elementos lógicos | 12.316 (50 %) | 12.177 (55 %) | 13.493 (11 %) | 12.254 (8 %) |
| Bloques de memoria M9K | 65 de 66 | 65 de 66 | 70 de 432 | 65 de 720 |
| Peor setup / hold | 2,62 / 0,12 ns | 2,21 / 0,14 ns | 1,93 / 0,11 ns | 2,46 / 0,08 ns |

En simulación arrancan los tres modelos, el BASIC funciona desde el Quick Disk y el MZ-700 carga un
programa de un disquete. Falta probarlo en las placas: se agradecen los informes.

## Uso

No hace falta ningún fichero de ROM. El ordenador se elige con *Model*, que lo reinicia:

- **MZ-700**: el modelo europeo. Arranca en su monitor, 1Z-013A. Los programas y lenguajes,
  también el BASIC, se cargan de cinta o del Quick Disk.
- **MZ-700 Japan**: el monitor 1Z-009B, los caracteres y el teclado japoneses y una imagen de
  60 Hz, para los programas japoneses.
- **MZ-1500**: su sucesor, vendido en Japón. Añade 1024 caracteres de 8 colores, una paleta,
  dos chips de sonido en estéreo y el Quick Disk dentro. Ejecuta la mayoría de los programas
  del MZ-700.

El MZ-1500 arranca el Quick Disk. Sin disco muestra un menú: Q para el Quick Disk, C para la
cinta y M para el monitor (F, la disquetera, no está en el core). Su BASIC es otra versión,
MZ-5Z001, en `BASIC1500.QD`.

### Cintas

Elige un fichero MZF, M12 o MZT con *Load Tape* y escribe `L` y Enter en el monitor. Los
programas cargan a la velocidad original, unos 1200 baudios, y la mayoría arrancan solos.
El ordenador pone en marcha y para la cinta. Con *Rewind Tape* vuelve al principio. Con
*Tape Audio* en On se oye el sonido de la cinta.

El core de Calypso también puede tomar la cinta de la entrada de audio de la placa; estas
placas no la tienen, así que la cinta siempre viene del fichero.

### Quick Disk

La unidad MZ-1F11 con su interfaz, la MZ-1E14. Se conecta con *Quick Disk*, que reinicia el
ordenador (el MZ-1500 la lleva siempre), y el disco (un fichero QD) se elige con *Mount Quick Disk*. El primer programa
del disco arranca solo. Sin disco, o manteniendo pulsada la M tras el reset, sale el
monitor de la interfaz, 9Z-503M: `QD` lista el disco y `QL` con el nombre carga un programa.
También tiene los comandos de la cinta.

Un disco tiene hasta 64 KB y se lee a la velocidad original, 8 segundos como mucho. En
`releases/` están:

- `BASIC.QD`: BASIC MZ-5Z008, el del Quick Disk, con sitio para programas:
  `SAVE "NOMBRE"`, `LOAD "NOMBRE"` y `DIR`. Al arrancar, BASIC ejecuta el programa
  `AUTO RUN`, que aquí define las teclas de función y muestra una ayuda. Sin `AUTO RUN`,
  BASIC arranca con `File not found error`, y es normal.
- `BASIC1500.QD`: BASIC MZ-5Z001, el del MZ-1500, con los comandos para sus caracteres, la
  paleta y los chips de sonido.
- `GAMES.QD`: un menú con algunos juegos.
- `TOOLS.QD`: las utilidades de Sharp: `DELETE` borra ficheros, `QDCOPY` formatea y copia
  discos y `TRANS` convierte ficheros.
- `EMPTY.QD`: un disco sin programas.

BASIC no puede borrar ni sustituir ficheros en un Quick Disk; lo hace `DELETE`. Se arranca
desde `TOOLS.QD`, se monta el disco con los ficheros con *Mount Quick Disk* y se pulsa
Espacio. En la lista, Y marca un fichero para borrar y N lo deja. F1 carga los ficheros que
se quedan y, al pedir el disco de destino, otra vez F1 escribe el disco sin los marcados.

`quickdisk/mkqd.py` crea discos a partir de ficheros MZF, con menú si se quiere, extrae
ficheros y convierte los QDF de los emuladores.

### Disquetes

Dos unidades con su interfaz, la MZ-1E05, para los dos modelos del MZ-700. La interfaz está conectada
mientras haya un disco en alguna de las unidades. Se elige un fichero DSK, D88 o D77 con *Floppy
Drive 1* y se escribe `F` y Enter en el monitor: el disco arranca. Si también está conectado el Quick
Disk, arranca solo después de un reset. Los programas pueden escribir en los discos, pero no
formatearlos.

## Teclado

Las letras son mayúsculas sin Shift. Los símbolos están en el sitio de un teclado de EE. UU.

| Tecla | MZ-700 |
|---|---|
| Enter | CR |
| Esc | BREAK, con Shift para parar programas |
| Tab, F6 | ALPHA |
| Alt izquierda, F7 | GRAPH |
| Retroceso, Supr | DEL, con Shift HOME |
| Insert | INST, con Shift CLR |
| Fin | Libra |
| F1 a F5 | F1 a F5 |
| Bloq Mayús | Invierte Shift |

Los modelos japoneses tienen algunas diferencias:

| Tecla | MZ-700 Japan, MZ-1500 |
|---|---|
| Tab, F6 | Letras |
| Alt izquierda, F7 | Katakana |
| F8 | Gráficos |
| Barra invertida | Yen |
| ~ | Flecha abajo |

En ellos los programas europeos, también `BASIC.QD`, muestran katakana en lugar de las
minúsculas y tienen algunos símbolos en otras teclas: en el MZ-1500 hay que usar
`BASIC1500.QD`.

## OSD

| Opción | Notas |
|---|---|
| Load Tape | el fichero de cinta (`.MZF`, `.M12`, `.MZT`) |
| Rewind Tape | vuelve al principio del fichero |
| Tape Audio | se oye el sonido de la cinta |
| Model | MZ-700, MZ-700 Japan o MZ-1500 (reinicia el ordenador) |
| Quick Disk | conecta la interfaz y la unidad (reinicia el ordenador) |
| Mount Quick Disk | el disco (`.QD`) |
| Floppy Drive 1, 2 | los disquetes (`.DSK`, `.D88`, `.D77`), solo en el MZ-700 |
| Floppy Speed | la original, u 8 veces más rápida |
| Scanlines | oscurece las líneas alternas de la imagen |
| PCG-700 | conecta el generador de caracteres programable (solo en los MZ-700) |
| Joystick | MZ-1X03, o Cursor Keys (con el botón como Espacio) para los programas que no usan los joysticks |
| Reset | reinicia el ordenador y rebobina la cinta |

El LED se enciende mientras se carga un fichero o gira el motor del casete o el de las disqueteras. `MZ700.info` (en
`releases/`) es el fichero de información para el firmware.

## Cambios respecto al core de Calypso

- Escritura segura en la SD (`rtl/user_io_sd.v`): ninguna escritura va a una unidad sin imagen, y la que esté esperando al
  cambiar de disco no se hace en el nuevo.
- Salida HDMI en la SiDi128 (`rtl/hdmi_sidi128.sv`, ver arriba).
- Top de placa (`rtl/sharpmz700_mist_top.sv`) para las cuatro placas, elegidas con una macro
  en cada `.qsf`: reloj de 27 o 50 MHz, VGA de 6 u 8 bits, audio I2S o sigma-delta. El PLL da
  35,45 MHz como en Calypso desde 50 MHz, y 35,44 MHz desde 27 MHz (MiST, SiDi).
- Sin la opción *Tape Input*: estas placas no tienen entrada de audio.
- `SDRAM_CLK` es el reloj de memoria invertido en el registro DDIO del pin; el controlador de
  SDRAM (`rtl/sdram.sv`) toma el dato leído en el flanco de bajada y lo registra en el siguiente de subida, donde
  el core de Calypso tomaba los pines (sin latencia añadida).
  `sim/run.sh` lo prueba contra un modelo del chip (Icarus Verilog).

## Compilar

```
git clone --recursive https://github.com/rwmist-devel/SharpMZ700_MiST.git
```

Cada placa tiene su proyecto en `boards/<placa>/` (`sharpmz700_<placa>.qpf`):

- Poseidon, SiDi128, SiDi: Quartus Prime Lite 17.0.
- MiST: Quartus II 13.1 (el último con Cyclone III).

Los PLL (`pll.v` de cada placa: 35,45 MHz para el core, 70,91 MHz para la SDRAM) y los
`.qsf` los genera `tools/mkboards.py`. Las restricciones de tiempos son comunes a todas las
placas (`boards/sharpmz700.sdc`).

GitHub Actions (`.github/workflows/build.yml`) compila las cuatro placas y guarda los `.rbf`
como artefacto; una etiqueta `v*` crea además una release.

## Créditos

- **Manuel Teira (teiram)**: el core Sharp MZ-700.
- **Daniel Wallner y otros**: el T80.
- **mist-devel**: mist-modules y el firmware de MiST.

## Agradecimientos

- Al **[Retro-Wiki](https://www.retrowiki.es) FPGA-dev Team**.
- A **Ron (RetroCripta)**, por sus ideas y por probar las versiones.

## Ayuda de IA y recursos

Partes de este port se han desarrollado con la ayuda de Claude (Anthropic): código,
simulación y documentación. El acceso lo ha proporcionado
[Advanced Computer Trading, S.L.](https://www.actsl.com), que ha autorizado su publicación.
Las decisiones de diseño, la integración, las pruebas en hardware y la revisión final son
del autor.

## Licencia

Este programa es software libre: puedes redistribuirlo y/o modificarlo bajo los términos de
la Licencia Pública General GNU publicada por la Free Software Foundation, en su versión 3 o
(a tu elección) cualquier versión posterior. Ver [LICENSE](LICENSE).

Hace falta la versión 3 porque los ficheros de mist-modules son GPL v3 o posterior. El top del core
de Calypso es GPL v2 o posterior; sus demás ficheros no llevan aviso (calypso-ports no
tiene fichero LICENSE), y los de terceros mantienen sus propios avisos.
Las ROM de los ordenadores, en `rom/`, pertenecen a sus dueños.

## Exención de responsabilidad

Este proyecto se ofrece "tal cual", sin garantía de ningún tipo. Los autores no serán
responsables de ningún daño derivado de su uso; úsalo bajo tu propia responsabilidad.

---

Port de Shaeon (Carlos Palmero).

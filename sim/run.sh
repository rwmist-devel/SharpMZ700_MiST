#!/bin/sh
# Simulates rtl/sdram.sv with SDRAM_CLK inverted against a CL2 SDRAM model (Icarus Verilog).
# iverilog does not take "inout reg", so a copy with the bus driven by a reg is made first.
cd "$(dirname "$0")"
python3 - <<'P'
import re
s=open('../rtl/sdram.sv').read()
s=s.replace('inout  reg [15:0] SDRAM_DQ,','inout      [15:0] SDRAM_DQ,')
s=s.replace('assign SDRAM_nCS  = command[3];',"reg [15:0] dq_o = 16'hzzzz;\nassign SDRAM_DQ = dq_o;\nassign SDRAM_nCS  = command[3];")
s=re.sub(r'(\t+)SDRAM_DQ(\s*)<=',r'\1dq_o\2<=',s)
open('/tmp/sdram_sim.sv','w').write(s)
P
iverilog -g2012 -o /tmp/tb_sdram tb_sdram.sv /tmp/sdram_sim.sv && vvp -n /tmp/tb_sdram

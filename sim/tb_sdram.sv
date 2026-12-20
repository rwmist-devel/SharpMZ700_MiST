// Testbench for rtl/sdram.sv with SDRAM_CLK = clk inverted and a simple
// SDRAM model (CL 2, tAC 6 ns, tOH 2.7 ns): writes then reads back bytes.
`timescale 1ns/1ps
module tb;
reg clk = 0; always #7.051 clk = ~clk;          // 70.9 MHz
parameter real D = 7.051;            // delay of the chip clock: half a period = SDRAM_CLK inverted
reg sdclk = 0; always @(clk) sdclk <= #(D) clk;   // transport delay
wire [15:0] DQ; wire [12:0] A; wire [1:0] BA; wire nCS,nWE,nRAS,nCAS,CKE,DQML,DQMH;
reg init=1; reg [22:0] addr; reg [15:0] din; reg we=0, rd=0; wire [15:0] dout; wire ready;
sdram dut(.SDRAM_DQ(DQ),.SDRAM_A(A),.SDRAM_DQML(DQML),.SDRAM_DQMH(DQMH),.SDRAM_BA(BA),.SDRAM_nCS(nCS),
  .SDRAM_nWE(nWE),.SDRAM_nRAS(nRAS),.SDRAM_nCAS(nCAS),.SDRAM_CKE(CKE),.init(init),.clk(clk),
  .wtbt(2'b00),.addr(addr),.dout(dout),.din(din),.we(we),.rd(rd),.ready(ready));
// model: CL2, data tAC=6 ns after the 1st edge after READ, held until tOH=2.7 ns after the 2nd
reg [15:0] mem [0:65535]; reg [12:0] row; reg [15:0] q = 16'hxxxx; reg qen=0;
assign DQ = qen ? q : 16'hzzzz;
integer i;
localparam real T = 14.103;
// the chip sees the outputs of the FPGA TCO after they leave, and the FPGA sees the
// data of the chip TPD after it leaves
parameter real TCO = 3.0;
parameter real TPD = 1.0;
wire [12:0] A_c; wire nCS_c, nRAS_c, nCAS_c, nWE_c, DQML_c, DQMH_c; wire [15:0] DQ_c;
assign #(TCO) {A_c, nCS_c, nRAS_c, nCAS_c, nWE_c, DQML_c, DQMH_c} = {A, nCS, nRAS, nCAS, nWE, DQML, DQMH};
assign #(TCO) DQ_c = DQ;
always @(posedge sdclk) begin
  if (!nCS_c) case ({nRAS_c,nCAS_c,nWE_c})
    3'b011: row <= A_c;
    3'b101: begin   // CL 2: data tAC after the first edge, held tOH after the second
      q <= #(T+6.0+TPD) mem[{row[6:0],A_c[8:0]}];
      qen <= #(T+6.0+TPD) 1'b1;
      qen <= #(2*T+2.7+TPD) 1'b0;
    end
    3'b100: begin
      if (!DQML_c) mem[{row[6:0],A_c[8:0]}][7:0]  <= DQ_c[7:0];
      if (!DQMH_c) mem[{row[6:0],A_c[8:0]}][15:8] <= DQ_c[15:8];
    end
  endcase
end
initial for (i=0;i<65536;i=i+1) mem[i]=16'hxxxx;
integer errs=0, n;
reg [7:0] exp [0:255];
task wr(input [15:0] a, input [7:0] d); begin
  @(posedge clk); addr<=a; din<={8'h00,d}; we<=1; repeat(40) @(posedge clk); we<=0; repeat(10) @(posedge clk); end endtask
task rdchk(input [15:0] a); begin
  @(posedge clk); addr<=a; rd<=1; repeat(40) @(posedge clk);
  if (dout[7:0] !== exp[a[7:0]]) begin errs=errs+1; $display("ERR %h: %h != %h", a, dout[7:0], exp[a[7:0]]); end
  rd<=0; repeat(10) @(posedge clk); end endtask
initial begin
  repeat(5) @(posedge clk); init=0;
  wait(dut.refresh_count==0); repeat(20000) @(posedge clk);
  for (n=0;n<256;n=n+1) begin exp[n]=$random; wr(n*257, exp[n]); end
  for (n=0;n<256;n=n+1) rdchk(n*257);
  $display("done, %0d errors", errs); $finish;
end
endmodule

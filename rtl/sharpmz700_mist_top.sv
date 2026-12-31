//============================================================================
//  Sharp MZ-700 for the MiST family of boards (MiST, SiDi, SiDi128, Poseidon).
//
//  From the Calypso core by Manuel Teira (teiram/calypso-ports, sharpmz700).
//  Adapted to these boards by Shaeon (Carlos Palmero).
//
//  This program is free software; you can redistribute it and/or modify it
//  under the terms of the GNU General Public License as published by the Free
//  Software Foundation; either version 2 of the License, or (at your option)
//  any later version.
//
//  This program is distributed in the hope that it will be useful, but WITHOUT
//  ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
//  FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
//  more details.
//
//  You should have received a copy of the GNU General Public License along
//  with this program; if not, write to the Free Software Foundation, Inc.,
//  51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
//============================================================================
`default_nettype none

// The board is chosen with a macro in its .qsf: MIST, SIDI, SIDI128 or POSEIDON.
//   - MiST and SiDi: 27 MHz clock, 6-bit VGA, sigma-delta audio.
//   - SiDi128: 50 MHz, 8-bit VGA, I2S.
//   - Poseidon: 50 MHz, 6-bit VGA, I2S.
`ifdef MIST
`define CLOCK_IN_27
`endif
`ifdef SIDI
`define CLOCK_IN_27
`endif

module sharpmz700_mist_top(
`ifdef CLOCK_IN_27
    input CLOCK_27,
`else
    input CLOCK_50,
`endif

    output LED,
    output [VGA_BITS-1:0] VGA_R,
    output [VGA_BITS-1:0] VGA_G,
    output [VGA_BITS-1:0] VGA_B,
    output VGA_HS,
    output VGA_VS,

    input SPI_SCK,
    inout SPI_DO,
    input SPI_DI,
    input SPI_SS2,
    input SPI_SS3,
    input CONF_DATA0,

`ifdef I2S_AUDIO
    output I2S_BCK,
    output I2S_LRCK,
    output I2S_DATA,
`endif
`ifdef USE_HDMI
    output HDMI_RST,
    output [7:0] HDMI_R,
    output [7:0] HDMI_G,
    output [7:0] HDMI_B,
    output HDMI_HS,
    output HDMI_VS,
    output HDMI_DE,
    output HDMI_PCLK,
    inout HDMI_SDA,
    inout HDMI_SCL,
    output HDMI_MCLK,
    output HDMI_BCK,
    output HDMI_LRCK,
    output HDMI_SDATA,
`endif
`ifdef DELTASIGMA_AUDIO
    output AUDIO_L,
    output AUDIO_R,
`endif

    output [12:0] SDRAM_A,
    inout [15:0] SDRAM_DQ,
    output SDRAM_DQML,
    output SDRAM_DQMH,
    output SDRAM_nWE,
    output SDRAM_nCAS,
    output SDRAM_nRAS,
    output SDRAM_nCS,
    output [1:0] SDRAM_BA,
    output SDRAM_CLK,
    output SDRAM_CKE
);



`ifdef VGA_8BIT
localparam VGA_BITS = 8;
`else
localparam VGA_BITS = 6;
`endif

`ifdef CLOCK_IN_27
wire clk_in = CLOCK_27;
`else
wire clk_in = CLOCK_50;
`endif


`ifdef BIG_OSD
localparam bit BIG_OSD = 1;
`define SEP "-;",
`else
localparam bit BIG_OSD = 0;
`define SEP
`endif

// SiDi128: HDMI through the IT6613, configured by the ARM (rtl/hdmi_sidi128.sv)
`ifdef USE_HDMI
localparam bit HDMI = 1;
`else
localparam bit HDMI = 0;
`endif

// These boards have no line input: tapes come from files
wire TAPE_SOUND = 1'b0;

// The LED lights while a file loads or the motor of the tape or of the floppy drives runs
assign LED = ~(ioctl_download | motor | floppy_motor);

`include "build_id.v"
localparam CONF_STR = {
    "MZ700;;",
    `SEP
    "F1,MZFM12MZT,Load Tape;",
    "T1,Rewind Tape;",
    "O4,Tape Audio,Off,On;",
    `SEP
    "OBC,Model,MZ-700,MZ-700 Japan,MZ-1500;",
    `SEP
    "OA,Quick Disk,Off,On;",
    "S0U,QD,Mount Quick Disk;",
    "S1U,DSKD88D77,Floppy Drive 1;",
    "S2U,DSKD88D77,Floppy Drive 2;",
    "OD,Floppy Speed,Original,Fast;",
    `SEP
    "O56,Scanlines,Off,25%,50%,75%;",
    "O7,PCG-700,Off,On;",
    "O89,Joystick,None,MZ-1X03,Cursor Keys;",
    `SEP
    "T0,Reset;",
    "V,v",`BUILD_DATE
};

/////////////////  CLOCKS  ////////////////////////

wire clk_sys; // 35.45 MHz, 10 times the CPU and 4 times the dot clock
wire clk_sdram; // 70.91 MHz
wire pll_locked;

pll pll(
    .inclk0(clk_in),
    .c0(clk_sys),
    .c1(clk_sdram),
    .locked(pll_locked)
);

/////////////////  IO  ///////////////////////////

wire [31:0] status;
wire [1:0] buttons;

wire [31:0] joy0;
wire [31:0] joy1;

wire ioctl_download;
wire [7:0] ioctl_index;
wire ioctl_wr;
wire [7:0] ioctl_dout;
wire scandoubler_disable;
wire no_csync;
wire ypbpr;

wire key_pressed;
wire [7:0] key_code;
wire key_strobe;
wire key_extended;

`ifdef USE_HDMI
wire i2c_start;
wire i2c_read;
wire [6:0] i2c_addr;
wire [7:0] i2c_subaddr;
wire [7:0] i2c_dout;
wire [7:0] i2c_din;
wire i2c_ack;
wire i2c_end;
`endif

// Disk images in the SD card: the Quick Disk (0) and the floppy drives (1 and 2)
wire [31:0] sd_lba;
wire [2:0] sd_rd;
wire [2:0] sd_wr;
wire sd_ack;
wire [8:0] sd_buff_addr;
wire [7:0] sd_buff_dout;
wire [7:0] sd_buff_din;
wire sd_buff_wr;
wire [2:0] img_mounted;
wire [63:0] img_size;

user_io_sd #(
    .STRLEN($size(CONF_STR)>>3),
    .SD_IMAGES(3),
    .FEATURES(32'h0 | (BIG_OSD << 13) | (HDMI << 14)))
user_io(
`ifdef USE_HDMI
    .i2c_start(i2c_start),
    .i2c_read(i2c_read),
    .i2c_addr(i2c_addr),
    .i2c_subaddr(i2c_subaddr),
    .i2c_dout(i2c_dout),
    .i2c_din(i2c_din),
    .i2c_ack(i2c_ack),
    .i2c_end(i2c_end),
`endif
    .clk_sys(clk_sys),
    .clk_sd(clk_sys),
    .SPI_SS_IO(CONF_DATA0),
    .SPI_CLK(SPI_SCK),
    .SPI_MOSI(SPI_DI),
    .SPI_MISO(SPI_DO),

    .conf_str(CONF_STR),
    .status(status),
    .scandoubler_disable(scandoubler_disable),
    .ypbpr(ypbpr),
    .no_csync(no_csync),
    .buttons(buttons),

    .sd_conf(1'b0),
    .sd_sdhc(1'b1),
    .sd_lba(sd_lba),
    .sd_rd(sd_rd),
    .sd_wr(sd_wr),
    .sd_ack(sd_ack),
    .sd_buff_addr(sd_buff_addr),
    .sd_dout(sd_buff_dout),
    .sd_din(sd_buff_din),
    .sd_dout_strobe(sd_buff_wr),

    .img_mounted(img_mounted),
    .img_size(img_size),

    .key_strobe(key_strobe),
    .key_code(key_code),
    .key_pressed(key_pressed),
    .key_extended(key_extended),

    .joystick_0(joy0),
    .joystick_1(joy1)
);

data_io data_io(
    .clk_sys(clk_sys),
    .SPI_SCK(SPI_SCK),
    .SPI_SS2(SPI_SS2),

    .SPI_SS4(1'b1),

    .SPI_DI(SPI_DI),
    .SPI_DO(SPI_DO),

    .clkref_n(1'b0),
    .ioctl_download(ioctl_download),
    .ioctl_index(ioctl_index),
    .ioctl_wr(ioctl_wr),
    .ioctl_dout(ioctl_dout)
);

/////////////////  DISKS  /////////////////////////

wire [31:0] qd_lba;
wire [31:0] fd_lba;
wire qd_rd;
wire qd_wr;
wire qd_ack;
wire [1:0] fd_rd;
wire [1:0] fd_wr;
wire fd_ack;
wire [7:0] qd_din;
wire [7:0] fd_din;
wire floppy_motor;
reg [1:0] floppy_in = 2'd0;

always @(posedge clk_sys) begin
    if (img_mounted[1])
        floppy_in[0] <= |img_size;
    if (img_mounted[2])
        floppy_in[1] <= |img_size;
end

sd_mux sd_mux(
    .clk(clk_sys),
    .qd_lba(qd_lba),
    .qd_rd(qd_rd),
    .qd_wr(qd_wr),
    .qd_din(qd_din),
    .qd_ack(qd_ack),
    .fd_lba(fd_lba),
    .fd_rd(fd_rd),
    .fd_wr(fd_wr),
    .fd_din(fd_din),
    .fd_ack(fd_ack),
    .sd_lba(sd_lba),
    .sd_rd(sd_rd),
    .sd_wr(sd_wr),
    .sd_din(sd_buff_din),
    .sd_ack(sd_ack)
);

/////////////////  RESET  /////////////////////////

`ifdef USE_HDMI
wire hdmi_busy;
hdmi_wait #(32'd88_636_363) hdmi_wait(  // 2.5 s at 35.45 MHz
    .clk(clk_sys),
    .locked(pll_locked),
    .busy(hdmi_busy)
);
`else
wire hdmi_busy = 1'b0;
`endif

// The computer starts again with another model or when the interface of the Quick Disk is connected
reg [2:0] config_now = 3'd0;
reg [7:0] config_change = 8'd0;
wire [2:0] config_osd = {&status[12:11] ? 2'd0 : status[12:11], status[10]};
wire [1:0] model = config_now[2:1];
wire qd_on = config_now[0];
wire ntsc = |model;

always @(posedge clk_sys) begin
    config_now <= config_osd;
    if (config_now != config_osd)
        config_change <= 8'hff;
    else if (|config_change)
        config_change <= config_change - 8'd1;
end

wire reset = status[0] | buttons[1] | ~pll_locked | hdmi_busy | |config_change;

/////////////////  MEMORY  ////////////////////////

wire [22:0] sdram_addr;
wire [15:0] sdram_dout;
wire [7:0] sdram_din;
wire sdram_rd;
wire sdram_we;
wire sdram_ready;

// SDRAM_CLK is clk_sdram inverted, from the DDIO register of the pin: the chip
// takes commands and data half a cycle after they leave (rtl/sdram.sv)
altddio_out #(
    .extend_oe_disable("OFF"),
    .invert_output("OFF"),
    .lpm_hint("UNUSED"),
    .lpm_type("altddio_out"),
    .oe_reg("UNREGISTERED"),
    .power_up_high("OFF"),
    .width(1))
sdramclk_ddr(
    .datain_h(1'b0),
    .datain_l(1'b1),
    .outclock(clk_sdram),
    .dataout(SDRAM_CLK),
    .aclr(1'b0),
    .aset(1'b0),
    .oe(1'b1),
    .outclocken(1'b1),
    .sclr(1'b0),
    .sset(1'b0)
);

sdram sdram(
    .SDRAM_DQ(SDRAM_DQ),
    .SDRAM_A(SDRAM_A),
    .SDRAM_DQML(SDRAM_DQML),
    .SDRAM_DQMH(SDRAM_DQMH),
    .SDRAM_BA(SDRAM_BA),
    .SDRAM_nCS(SDRAM_nCS),
    .SDRAM_nWE(SDRAM_nWE),
    .SDRAM_nRAS(SDRAM_nRAS),
    .SDRAM_nCAS(SDRAM_nCAS),
    .SDRAM_CKE(SDRAM_CKE),

    .init(~pll_locked),
    .clk(clk_sdram),

    .wtbt(2'b00),
    .addr(sdram_addr),
    .rd(sdram_rd),
    .dout(sdram_dout),
    .din({8'd0, sdram_din}),
    .we(sdram_we),
    .ready(sdram_ready)
);

wire mem_rd;
wire mem_wr;
wire [15:0] mem_addr;
wire [7:0] mem_din;
wire [7:0] mem_dout;
wire mem_free;
wire tape_rd;
wire [22:0] tape_addr;
wire [7:0] tape_dout;
wire tape_valid;
wire tape_wr;
wire [22:0] tape_waddr;
wire [7:0] tape_din;

memory memory(
    .clk(clk_sys),
    .reset(~pll_locked),

    .cpu_rd(mem_rd),
    .cpu_wr(mem_wr),
    .cpu_addr(mem_addr),
    .cpu_din(mem_din),
    .cpu_dout(mem_dout),

    .free(mem_free),

    .tape_rd(tape_rd),
    .tape_addr(tape_addr),
    .tape_dout(tape_dout),
    .tape_valid(tape_valid),

    .load_wr(tape_wr),
    .load_addr(tape_waddr),
    .load_din(tape_din),

    .sdram_addr(sdram_addr),
    .sdram_din(sdram_din),
    .sdram_dout(sdram_dout[7:0]),
    .sdram_rd(sdram_rd),
    .sdram_we(sdram_we),
    .sdram_ready(sdram_ready)
);

/////////////////  TAPE  //////////////////////////

wire tape_load = ioctl_download & ioctl_index[5:0] == 6'd1;
wire tape_playing;
wire tape_data;
wire tape_out;
wire motor;
reg [2:0] line;

always @(posedge clk_sys)
    line <= {line[1:0], TAPE_SOUND ^ status[3]};

tape tape(
    .clk(clk_sys),
    .reset(reset),

    .download(tape_load),
    .wr(ioctl_wr),
    .din(ioctl_dout),

    .rewind(status[1]),
    .motor(motor),

    .load_wr(tape_wr),
    .load_addr(tape_waddr),
    .load_din(tape_din),

    .mem_rd(tape_rd),
    .mem_addr(tape_addr),
    .mem_dout(tape_dout),
    .mem_valid(tape_valid),

    .playing(tape_playing),
    .data(tape_data)
);

///////////////////   CORE   ///////////////////

wire [3:0] kb_row;
wire [7:0] kb_keys;

// CTRL can be down during a reset, so it does not clear the keys
keyboard keyboard(
    .clk(clk_sys),
    .reset(~pll_locked),
    .japan(ntsc),

    .key_strobe(key_strobe),
    .key_pressed(key_pressed),
    .key_extended(key_extended),
    .key_code(key_code),

    .row(kb_row),
    .keys(kb_keys)
);

// the cursor keys and the space
wire [5:0] pads = joy0[5:0] | joy1[5:0];
wire [7:0] joy_keys = ~status[9] ? 8'd0 :
                      kb_row == 4'd7 ? {2'd0, pads[3:2], pads[0], pads[1], 2'd0} :
                      kb_row == 4'd6 ? {3'd0, |pads[5:4], 4'd0} : 8'd0;

wire sound;
wire [13:0] psg_l;
wire [13:0] psg_r;
wire hsync;
wire vsync;
wire hblank;
wire vblank;
wire red;
wire green;
wire blue;

machine machine(
    .clk(clk_sys),
    .reset(reset),
    .pause(tape_load),
    .model(model),

    .mem_rd(mem_rd),
    .mem_wr(mem_wr),
    .addr(mem_addr),
    .mem_din(mem_din),
    .mem_dout(mem_dout),
    .mem_free(mem_free),

    .kb_row(kb_row),
    .kb_keys(kb_keys & ~joy_keys),

    .tape_in(status[3:2] == 2'd0 ? tape_data : line[2]),
    .motor(motor),
    .tape_out(tape_out),

    .joy_on(status[8]),
    .joy_a(joy0[5:0]),
    .joy_b(joy1[5:0]),

    .pcg_on(status[7]),

    .qd_on(qd_on),
    .qd_mounted(img_mounted[0]),
    .qd_size(img_size),
    .sd_lba(qd_lba),
    .sd_rd(qd_rd),
    .sd_wr(qd_wr),
    .sd_ack(qd_ack),
    .sd_buff_addr(sd_buff_addr),
    .sd_buff_dout(sd_buff_dout),
    .sd_buff_din(qd_din),
    .sd_buff_wr(sd_buff_wr),

    .fd_on(|floppy_in),
    .fd_fast(status[13]),
    .fd_mounted(img_mounted[2:1]),
    .fd_size(img_size),
    .fd_lba(fd_lba),
    .fd_rd(fd_rd),
    .fd_wr(fd_wr),
    .fd_ack(fd_ack),
    .fd_buff_din(fd_din),
    .fd_motor(floppy_motor),

    .sound(sound),
    .psg_l(psg_l),
    .psg_r(psg_r),

    .hs(hsync),
    .vs(vsync),
    .hb(hblank),
    .vb(vblank),
    .r(red),
    .g(green),
    .b(blue)
);

///////////////////   VIDEO   ///////////////////

// At twice the clock, for the dots of 5 clocks of the NTSC models: two samples of each dot, one in PAL
mist_video #(
    .COLOR_DEPTH(1),
    .SD_HCNT_WIDTH(10),
    .USE_BLANKS(1'b1),
    .OSD_COLOR(3'b001),
    .OUT_COLOR_DEPTH(VGA_BITS),
    .BIG_OSD(BIG_OSD))
mist_video(
    .clk_sys(clk_sdram),
    .SPI_SCK(SPI_SCK),
    .SPI_SS3(SPI_SS3),
    .SPI_DI(SPI_DI),

    .R(red),
    .G(green),
    .B(blue),
    .HBlank(hblank),
    .VBlank(vblank),
    .HSync(hsync),
    .VSync(vsync),

    .VGA_R(VGA_R),
    .VGA_G(VGA_G),
    .VGA_B(VGA_B),
    .VGA_VS(VGA_VS),
    .VGA_HS(VGA_HS),

    .ce_divider(ntsc ? 3'd4 : 3'd7),
    .scandoubler_disable(scandoubler_disable),
    .no_csync(no_csync),
    .scanlines(status[6:5]),
    .ypbpr(ypbpr)
);

// HDMI: always scandoubled at clk_sys, whatever the 15/31 kHz option of the VGA output is.
// PAL: 1136 clocks x 624 lines, 50 Hz, a dot is 2 clocks. NTSC (Japanese models): 1129 x 524,
// 60 Hz, a dot is 2 or 3 clocks. One sample of each dot in both
`ifdef USE_HDMI
hdmi_sidi128 #(
    .COLOR_DEPTH(1),
    .SD_HCNT_WIDTH(10),
    .USE_BLANKS(1'b1),
    .OSD_COLOR(3'b001),
    .BIG_OSD(BIG_OSD),
    .IO_CLK_FREQ(35_454_545))
hdmi(
    .clk_io(clk_sys),
    .i2c_start(i2c_start),
    .i2c_read(i2c_read),
    .i2c_addr(i2c_addr),
    .i2c_subaddr(i2c_subaddr),
    .i2c_dout(i2c_dout),
    .i2c_din(i2c_din),
    .i2c_ack(i2c_ack),
    .i2c_end(i2c_end),

    .clk_vid(clk_sys),
    .SPI_SCK(SPI_SCK),
    .SPI_SS3(SPI_SS3),
    .SPI_DI(SPI_DI),
    .scanlines(status[6:5]),
    .ce_divider(ntsc ? 3'd4 : 3'd3),
    .scandoubler_disable(1'b0),
    .R(red),
    .G(green),
    .B(blue),
    .HBlank(hblank),
    .VBlank(vblank),
    .HSync(hsync),
    .VSync(vsync),

    .i2s_bck(I2S_BCK),
    .i2s_lrck(I2S_LRCK),
    .i2s_data(I2S_DATA),

    .HDMI_RST(HDMI_RST),
    .HDMI_R(HDMI_R),
    .HDMI_G(HDMI_G),
    .HDMI_B(HDMI_B),
    .HDMI_HS(HDMI_HS),
    .HDMI_VS(HDMI_VS),
    .HDMI_DE(HDMI_DE),
    .HDMI_PCLK(HDMI_PCLK),
    .HDMI_SDA(HDMI_SDA),
    .HDMI_SCL(HDMI_SCL),
    .HDMI_MCLK(HDMI_MCLK),
    .HDMI_BCK(HDMI_BCK),
    .HDMI_LRCK(HDMI_LRCK),
    .HDMI_SDATA(HDMI_SDATA)
);
`endif

///////////////////   AUDIO   ///////////////////

wire tape_sound = status[4] & motor & (tape_out ^ (tape_playing & tape_data));
wire [15:0] beeper = {2'b00, sound & ~model[1], sound & model[1], 12'd0} + {3'b000, tape_sound, 12'd0};
wire [15:0] audio_l = beeper + {2'b00, psg_l};
wire [15:0] audio_r = beeper + {2'b00, psg_r};

`ifdef I2S_AUDIO

i2s i2s(
    .reset(1'b0),
    .clk(clk_sys),
    .clk_rate(32'd35_454_545),

    .sclk(I2S_BCK),
    .lrclk(I2S_LRCK),
    .sdata(I2S_DATA),

    .left_chan(audio_l),
    .right_chan(audio_r)
);
`endif

`ifdef DELTASIGMA_AUDIO
dac #(.C_bits(16)) dac_l(
    .clk_i(clk_sys),
    .res_n_i(1'b1),
    .dac_i({~audio_l[15], audio_l[14:0]}),
    .dac_o(AUDIO_L)
);
dac #(.C_bits(16)) dac_r(
    .clk_i(clk_sys),
    .res_n_i(1'b1),
    .dac_i({~audio_r[15], audio_r[14:0]}),
    .dac_o(AUDIO_R)
);
`endif

endmodule

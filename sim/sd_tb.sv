module sd_tb(input clk, input reset, input qsel, input fsel, input [2:0] addr, input rd, input wr, input [7:0] din, output [7:0] fdout,
  input ss, input sck, input mosi, output miso, output [2:0] rq_wr, output ack, output [2:0] mounts, output wg);
 wire [31:0] ql, fl, lba; wire qr, qw, qr2, qw2, qa, fa; wire [1:0] fr, fw; wire [7:0] qq, fq, bq, bd; wire [2:0] sr, sw, im; wire [63:0] sz; wire sa, bw; wire [8:0] ba;
 assign rq_wr = sw, ack = sa, mounts = im, wg = q.write_gate;
 user_io_sd #(.STRLEN(8), .SD_IMAGES(3)) u(.clk_sys(clk), .clk_sd(clk), .conf_str(64'd0), .SPI_CLK(sck), .SPI_SS_IO(ss), .SPI_MISO(miso), .SPI_MOSI(mosi),
  .sd_lba(lba), .sd_rd(sr), .sd_wr(sw), .sd_ack(sa), .sd_conf(1'b0), .sd_sdhc(1'b1), .sd_dout(bd), .sd_dout_strobe(bw), .sd_din(bq), .sd_buff_addr(ba), .img_mounted(im), .img_size(sz));
 quickdisk #(.CLK_HZ(2000000), .LEAD_MS(1)) q(.clk(clk), .cen(1'b1), .reset(reset), .sel(qsel), .addr({2'b01, addr[1:0]}), .rd(rd), .wr(wr), .din(din), .dout(),
  .img_mounted({1'b0, im[0]}), .img_size(sz), .sd_lba(ql), .sd_rd({qr2, qr}), .sd_wr({qw2, qw}), .sd_ack(qa), .sd_buff_addr(ba), .sd_buff_dout(bd), .sd_buff_din(qq), .sd_buff_wr(bw));
 floppy #(.CLK_HZ(2000000)) f(.clk(clk), .reset(reset), .fast(1'b1), .sel(fsel), .addr(addr), .rd(rd), .wr(wr), .din(din), .dout(fdout), .int_n(), .drq(), .intrq(), .motor(),
  .img_mounted(im[2:1]), .img_size(sz), .sd_lba(fl), .sd_rd(fr), .sd_wr(fw), .sd_ack(fa), .sd_buff_addr(ba), .sd_buff_dout(bd), .sd_buff_din(fq), .sd_buff_wr(bw));
 sd_mux m(.clk(clk), .qd_lba(ql), .qd_rd(qr), .qd_wr(qw), .qd_din(qq), .qd_ack(qa), .fd_lba(fl), .fd_rd(fr), .fd_wr(fw), .fd_din(fq), .fd_ack(fa),
  .sd_lba(lba), .sd_rd(sr), .sd_wr(sw), .sd_din(bq), .sd_ack(sa));
endmodule

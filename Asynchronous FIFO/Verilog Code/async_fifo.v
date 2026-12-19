`timescale 1ns/1ps
module async_fifo #(
parameter DATA_WIDTH = 8,   // DATA WIDTH
parameter ADDR_WIDTH = 4    // DEPTH = 2**ADDR_WIDTH
) (
input wclk, wrst_n, wr_en,
input [DATA_WIDTH-1:0] wdata,
input rclk, rrst_n, rd_en,
output [DATA_WIDTH-1:0]rdata,
output rempty, wfull
);
wire [ADDR_WIDTH-1:0] waddr, raddr;
wire [ADDR_WIDTH:0]   wptr, rptr, wq2_rptr, rq2_wptr;
sync_2ff #(.WIDTH(ADDR_WIDTH+1)) sync_r2w (.clk(wclk), .rst_n(wrst_n), .d(rptr), .q(wq2_rptr));
sync_2ff #(.WIDTH(ADDR_WIDTH+1)) sync_w2r (.clk(rclk), .rst_n(rrst_n), .d(wptr), .q(rq2_wptr));
fifo_mem #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) mem (.wclk(wclk), .wr_en(wr_en & ~wfull), .waddr(waddr), .wdata(wdata),.raddr(raddr), .rdata(rdata));
wptr_full #(.ADDR_WIDTH(ADDR_WIDTH)) wptr_handler (.wclk(wclk), .wrst_n(wrst_n), .wr_en(wr_en), .wq2_rptr(wq2_rptr),.wfull(wfull), .waddr(waddr), .wptr(wptr));
rptr_empty #(.ADDR_WIDTH(ADDR_WIDTH)) rptr_handler (.rclk(rclk), .rrst_n(rrst_n), .rd_en(rd_en), .rq2_wptr(rq2_wptr),.rempty(rempty), .raddr(raddr), .rptr(rptr));
endmodule
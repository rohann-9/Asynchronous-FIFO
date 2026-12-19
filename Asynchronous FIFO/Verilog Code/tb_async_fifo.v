`timescale 1ns/1ps
//
module tb_async_fifo;
parameter DATA_WIDTH = 8;
parameter ADDR_WIDTH = 4;
parameter real WCLK = 5.0;    // 5ns time period - 200MHz frequency
parameter real RCLK = 10;    // 10ns time period - 100MHz frequency
//
localparam DEPTH = 1 << ADDR_WIDTH;
//
reg wclk = 0, rclk = 0;
reg wrst_n = 0, rrst_n = 0;  
reg wr_en = 0, rd_en = 0;
reg [DATA_WIDTH-1:0] wdata = 0;
wire [DATA_WIDTH-1:0] rdata;
wire wfull, rempty;
//
always #(WCLK/2) wclk = ~wclk;
always #(RCLK/2) rclk = ~rclk;
//
async_fifo #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) dut (
.wclk(wclk), .wrst_n(wrst_n), .wr_en(wr_en), .wdata(wdata), .wfull(wfull),
.rclk(rclk), .rrst_n(rrst_n), .rd_en(rd_en), .rdata(rdata), .rempty(rempty)
);
//
integer i, j;
initial begin
// Reset
#1;
wrst_n = 0;
rrst_n = 0;
#20;
wrst_n = 1;
rrst_n = 1;
//
for (i = 0; i < DEPTH; i = i + 1) begin
    @(negedge wclk);
    wr_en = 1;
    wdata = i;
end
@(negedge wclk);
wr_en = 0;
//  
@(posedge rclk);
//
for (j = 0; j < DEPTH; j = j + 1) begin
    @(negedge rclk);
    while (rempty) begin
        rd_en = 0;
    @(negedge rclk);
    end
    rd_en = 1;
end
@(negedge rclk);
rd_en = 0;
#40;
$finish;
end
endmodule
`timescale 1ns/1ps
module fifo_mem #(
parameter DATA_WIDTH = 8,
parameter ADDR_WIDTH = 4
) (
input wclk,
input wr_en,
input [ADDR_WIDTH-1:0]waddr,raddr,
input [DATA_WIDTH-1:0]wdata,
output [DATA_WIDTH-1:0]rdata
);
localparam DEPTH = 1 << ADDR_WIDTH;
reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];
always @(posedge wclk)begin
    if (wr_en) 
        mem[waddr] <= wdata;
end
assign rdata = mem[raddr];
endmodule
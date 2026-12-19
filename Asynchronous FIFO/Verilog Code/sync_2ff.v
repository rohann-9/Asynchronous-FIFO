`timescale 1ns/1ps
// Two-flop synchronizer for Gray-coded bits.
module sync_2ff #(
parameter WIDTH = 1
) (
input clk, rst_n,   
input [WIDTH-1:0] d,
output reg  [WIDTH-1:0] q // second stage : synchronized
);
reg [WIDTH-1:0] meta;   // first stage: may go metastable
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        meta <= {WIDTH{1'b0}};
        q <= {WIDTH{1'b0}};
    end else begin
        meta <= d;
        q <= meta;
    end
end
endmodule
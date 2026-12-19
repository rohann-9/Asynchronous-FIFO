`timescale 1ns/1ps
// Write pointer handler
module wptr_full #(
parameter ADDR_WIDTH = 4
) (
input wclk, wrst_n, wr_en,
input [ADDR_WIDTH:0]wq2_rptr,   // synchronized read pointer (Gray)
output reg wfull,
output [ADDR_WIDTH-1:0]waddr,
output reg [ADDR_WIDTH:0]wptr   // write pointer (Gray)
);
reg  [ADDR_WIDTH:0] wbin;
wire [ADDR_WIDTH:0] wbin_next  = wbin + {{ADDR_WIDTH{1'b0}}, (wr_en & ~wfull)};
wire [ADDR_WIDTH:0] wgray_next = (wbin_next >> 1) ^ wbin_next;
// Full: next Gray write ptr equals sync'd read ptr with its two MSBs inverted
wire full_next = (wgray_next == {~wq2_rptr[ADDR_WIDTH:ADDR_WIDTH-1],wq2_rptr[ADDR_WIDTH-2:0]});
always @(posedge wclk or negedge wrst_n) begin
    if (!wrst_n) begin
        wbin <= {(ADDR_WIDTH+1){1'b0}};
        wptr <= {(ADDR_WIDTH+1){1'b0}};
        wfull <= 1'b0;
    end else begin
        wbin <= wbin_next;
        wptr <= wgray_next;
        wfull <= full_next;
    end
end
assign waddr = wbin[ADDR_WIDTH-1:0];
endmodule
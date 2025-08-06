`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 27.07.2025 09:16:18
// Design Name: 
// Module Name: FIFO_
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module FIFO_(clk, rst, wr_en, rd_en, full, empty, data_in, count, data_out);

parameter data_size = 8;
parameter word_size = 16;
parameter pointer_size = 4;
parameter count_size = 5;

input clk, rst;
input full, empty;
input wr_en, rd_en;
input [data_size-1:0] data_in;
output reg [data_size-1:0] data_out;
output [count_size-1:0] count;

reg [pointer_size-1:0] wr_ptr;
reg [pointer_size-1:0] rd_ptr;
reg [count_size-1:0] fifo_count;
reg [data_size-1:0] mem[0:word_size-1];

assign full = (count==15);
assign empty = (count==0);
assign count = fifo_count;

parameter count_minus = 1, count_plus = 2, no_count = 3; 


always@(posedge clk, posedge rst) begin
    if(rst) begin
        data_out = 8'h00;
        rd_ptr = 0;
        wr_ptr = 0;
        fifo_count = 0;
        end
    else begin
        if(rd_en && !empty) begin
            rd_ptr = rd_ptr +1;
            data_out = mem[rd_ptr];
            end
        else if(wr_en && !full) begin
            wr_ptr = wr_ptr + 1;
            mem[wr_ptr] = data_in;
            end
      
        case({(wr_en && !full),(rd_en && !empty)})
            count_minus: fifo_count = fifo_count -1;      
            count_plus: fifo_count = fifo_count + 1;
            no_count: fifo_count = fifo_count;       
            default:;
        endcase
    end
end
endmodule

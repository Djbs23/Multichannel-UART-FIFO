`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 21.07.2025 21:13:16
// Design Name: 
// Module Name: Uart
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


module Uart(clk,rst,rd_uart,wr_uart,rx,w_data,dvsr,tx_full,rx_empty,tx,r_data);

parameter DBIT = 8; // data bits
parameter SB_Tick = 16; // 16 ticks for 1 stop bits; if 2 stop bits there will be 32 ticks
parameter FIFO_W = 2;

input clk, rst;
input rd_uart, wr_uart, rx;
input [7:0] w_data;
input [10:0] dvsr;
output tx_full, rx_empty, tx;
output [7:0] r_data;

wire tick, rx_done_s, tx_done_tick;
wire tx_empty, tx_fifo_not_empty;
reg [7:0] tx_fifo_out, rx_data_out;

//body 
// Baud rate generator (unchanged from your original)
 baud_gen baud_gen_unit(.clk(clk), .reset(rst), .dvsr(dvsr), .tick(tick));
// UART receiver (unchanged from your original)
uart_rx #(.DBIT(DBIT), .SB_TICK(SB_Tick)) uart_rx_unit(.clk(clk), .rst(rst), .rx(rx),
          .s_tick(tick), .rx_done_tick(rx_done_s), .dout(rx_data_out));
    
 // UART transmitter (unchanged from your original)
uart_tx #(.DBIT(DBIT), .SB_TICK(SB_Tick)) uart_tx_unit(.clk(clk), .rst(rst), 
.tx_start(tx_fifo_not_empty), .s_tick(tick), .din(tx_fifo_out), .tx_done_tick(tx_done_tick), .tx(tx));
//uart_tx (units) uart_tx_unit();
//fifo (units) fifo_rx_unit();
//fifo (units) fifo_tx_unit();

assign tx_fifo_not_empty = ~tx_empty;
endmodule


module baud_gen(clk,rst,dvsr,tick);

input clk,rst;
input [10:0] dvsr;
output tick;

reg [10:0] r_reg;
wire [10:0] r_next;

//body
//register

always@(posedge clk, posedge rst) begin
    if(rst) begin
        r_reg <=0;
        end
    else begin 
        r_reg<= r_next;
        end
        end
assign r_next = (r_reg==dvsr) ? 0 : r_reg +1;
assign tick = (r_reg==1);
endmodule

//Receiver
module uart_rx(clk, rst, rx, s_tick, rx_done_tick, dout);

parameter DBIT = 8; //data bits
parameter SB_Tick = 16; //ticks for stop bits

input clk, rst;
input rx, s_tick;
output reg rx_done_tick;
output [7:0] dout;

//fsm state type
parameter idle =0, start=1,data=2,stop=3;

//signal declaration
reg [1:0] state_reg, state_next;
reg [3:0] s_reg, s_next; //sample tick
reg [2:0] n_reg, n_next; //data count
reg [7:0] b_reg, b_next; //data buffer reg

//body
//FSMD state & data registers
always@(posedge clk, posedge rst) begin
    if(rst) begin
        state_reg <= idle;
        s_reg <= 0;
        n_reg <= 0;
        b_reg <= 0;
        end
    else begin
        state_reg <= state_next;
        s_reg <= s_next;
        n_reg <=  n_next;
        b_reg <= b_next;
        end
        end
   
//FSMD next_state logic
always@(*)begin
    state_next = state_reg;
    rx_done_tick = 1'b0;
    s_next = s_reg;
    n_next = n_reg;
    b_next = b_reg;
    
    case(state_reg)
        idle:
            if(~rx) begin
                state_next = start;
                s_next =0;
                end
        start:
            if(s_tick)begin
                if(s_reg==7) begin
                    state_next = data;
                    s_next =0;
                    n_next=0;
                    end
                else begin
                    s_next = s_reg +1;
                    end
            end
                    
        data:
            if(s_tick)begin
                if(s_reg==15) begin
                    s_next =0;
                    b_next = {rx,b_reg[7:1]};
                    if(n_reg == (DBIT-1))begin
                        state_next =stop;
                    end
                    else begin
                        n_next = n_reg +1;
                    end
                end
                else begin
                    s_next =s_reg +1;
                    end
            end
             
        stop:
            if(s_tick) begin
                if(s_reg==SB_Tick-1)begin
                    state_next = idle;
                    rx_done_tick = 1'b1;
                end
                else begin
                    s_next = s_reg +1;
                end   
            end
    endcase    
end
//output
assign dout = b_reg;

endmodule

//uart transmitter
module uart_tx(clk, rst, tx_start, s_tick, din, tx_done_tick, tx); 

parameter DBIT =8; //data bits
parameter SB_Tick =16; //ticks for stop bits

input clk, rst;
input tx_start, s_tick;
input [7:0] din;
output reg tx_done_tick;
output tx;

//symbolic state declaration
parameter idle = 0, start = 1, data = 2, stop =3;

//signal declaration
reg [1:0] state_reg, state_next;
reg [3:0] s_reg, s_next; //sample tick
reg [2:0] n_reg, n_next; //data count
reg [7:0] b_reg, b_next; //data buffer reg
reg tx_reg,tx_next;

//body
//FSMD state & data register

always@(posedge clk, posedge rst) begin
    if(rst)begin
        state_reg <= idle;
        s_reg <= 0;
        n_reg <= 0;
        b_reg <= 0;
        tx_reg <= 0;
        end
    else begin
        state_reg <= state_next;
        s_reg <= s_next;
        n_reg <= n_next;
        b_reg <= b_next;
        tx_reg <= tx_next;
        end
end

//FSMD next-state logic and functional units

always@(*) begin

state_next = state_reg;
tx_done_tick =1'b0;
s_next = s_reg;
n_next = n_reg;
b_next = b_reg;
tx_next = tx_reg;

case(state_reg)
    idle:
        begin
            tx_next = 1;
            if(tx_start) begin
                state_next = start;
                s_next = 0;
                b_next = din;
            end
        end
    start:
        begin
            tx_next = 0;
            if(s_tick) begin
                if(s_reg == 15) begin
                    state_next = data;
                    s_next = 0;
                    n_next = 0;
                end
                else begin
                    s_next = s_reg +1;
                end
            end
        end
    data:
        begin
            tx_next = b_reg[0];
            if(s_tick) begin
                if(s_reg==15)begin
                    s_next = 0;
                    b_next = b_reg>>1;
                    if(n_reg == (DBIT-1))begin
                        state_next = stop;
                    end
                    else begin
                        n_next = n_reg + 1;
                    end
                end 
                else begin
                    s_next = s_reg + 1;
                end
             end
        end

    stop: 
        begin
            if(s_tick)begin
                if(s_reg ==(SB_Tick-1))begin
                    state_next = idle;
                    tx_done_tick = 1'b1;
                end
                else begin
                    s_next = n_reg + 1;
                end
            end
        end
endcase
end

//output 
assign tx = tx_reg;

endmodule
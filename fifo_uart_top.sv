`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 18:52:07
// Design Name: 
// Module Name: fifo_uart_top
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



module fifo_uart_top (
    input  logic        clk,
    input  logic        reset,
    input  logic        event_valid,
    input  logic [55:0] event_data,

    output logic        uart_tx_out,
    output logic        fifo_full,
    output logic        fifo_empty,
    output logic [4:0]  fifo_count,
    output logic        uart_busy,
    output logic        uart_done
);

    logic [55:0] fifo_dout;
    logic [7:0] tx_data;

    logic fifo_rd_en;
    logic tx_start;
    logic baud_tick;

    logic tx_busy_internal;
    logic tx_done_internal;

    assign uart_busy = tx_busy_internal;
    assign uart_done = tx_done_internal;

    event_fifo #(
        .DATA_WIDTH(56),
        .DEPTH(16),
        .ADDR_WIDTH(4)
    ) fifo_inst (
        .clk(clk),
        .rst(reset),
        .wr_en(event_valid),
        .rd_en(fifo_rd_en),
        .din(event_data),
        .dout(fifo_dout),
        .full(fifo_full),
        .empty(fifo_empty),
        .count(fifo_count)
    );

    baud_generator baud_inst (
        .clk(clk),
        .reset(reset),
        .baud_tick(baud_tick)
    );

    fifo_uart_controller controller_inst (
        .clk(clk),
        .reset(reset),
        .fifo_dout(fifo_dout),
        .fifo_empty(fifo_empty),
        .fifo_rd_en(fifo_rd_en),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_busy(tx_busy_internal),
        .tx_done(tx_done_internal)
    );

    uart_tx uart_inst (
        .clk(clk),
        .reset(reset),
        .baud_tick(baud_tick),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx(uart_tx_out),
        .tx_busy(tx_busy_internal),
        .tx_done(tx_done_internal)
    );

endmodule


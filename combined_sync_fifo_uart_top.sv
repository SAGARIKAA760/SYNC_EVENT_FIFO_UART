`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 18:52:33
// Design Name: 
// Module Name: combined_sync_fifo_uart_top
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



module combined_sync_fifo_uart_top (
    input  logic        CLK100MHZ,
    input  logic        CPU_RESETN,
    input  logic        BTNU,
    input  logic        BTND,

    output logic [15:0] LED,
    output logic [6:0]  SEG,
    output logic        DP,
    output logic [3:0]  AN,

    output logic        UART_TX
);

    logic reset;

    logic event_pulse;
    logic sync_pulse;

    logic [15:0] sync_number;
    logic [31:0] timestamp_counter;

    logic [15:0] event_sync_value;
    logic [31:0] event_timestamp_value;

    logic [49:0] event_word;
    logic [55:0] uart_event_data;

    logic fifo_full;
    logic fifo_empty;
    logic [4:0] fifo_count;

    logic uart_busy;
    logic uart_done;

    logic [31:0] lost_event_count;

    assign reset = ~CPU_RESETN;

    // Button conditioning
    button_conditioner event_button (
        .clk(CLK100MHZ),
        .reset(reset),
        .button_in(BTNU),
        .press_pulse(event_pulse)
    );

    button_conditioner sync_button (
        .clk(CLK100MHZ),
        .reset(reset),
        .button_in(BTND),
        .press_pulse(sync_pulse)
    );

    // Sync number and timestamp generation
    always_ff @(posedge CLK100MHZ or posedge reset) begin
        if (reset) begin
            sync_number <= 0;
            timestamp_counter <= 0;
        end
        else begin
            if (sync_pulse) begin
                sync_number <= sync_number + 1'b1;
                timestamp_counter <= 0;
            end
            else begin
                timestamp_counter <= timestamp_counter + 1'b1;
            end
        end
    end

    // Capture the correct sync number and timestamp
    assign event_sync_value =
        sync_pulse ? sync_number + 1'b1 : sync_number;

    assign event_timestamp_value =
        sync_pulse ? 32'd0 : timestamp_counter + 1'b1;

    // 50-bit event word
    assign event_word = {
        2'b00,
        event_sync_value,
        event_timestamp_value
    };

    // Convert 50-bit event into 56-bit UART data
    assign uart_event_data = {
        6'b000000,
        event_word
    };

    // Count events lost when FIFO is full
    always_ff @(posedge CLK100MHZ or posedge reset) begin
        if (reset)
            lost_event_count <= 0;
        else if (event_pulse && fifo_full)
            lost_event_count <= lost_event_count + 1'b1;
    end

    // FIFO and UART system
    fifo_uart_top uart_system (
        .clk(CLK100MHZ),
        .reset(reset),

        .event_valid(event_pulse && !fifo_full),
        .event_data(uart_event_data),

        .uart_tx_out(UART_TX),
        .fifo_full(fifo_full),
        .fifo_empty(fifo_empty),
        .fifo_count(fifo_count),

        .uart_busy(uart_busy),
        .uart_done(uart_done)
    );

    // Status LEDs
    assign LED[15] = fifo_full;
    assign LED[14] = fifo_empty;
    assign LED[13] = uart_busy;
    assign LED[12] = uart_done;
    assign LED[11:8] = fifo_count[3:0];
    assign LED[7:0] = sync_number[7:0];

    // Seven-segment display disabled in this UART integration version
    assign SEG = 7'b1111111;
    assign DP  = 1'b1;
    assign AN  = 4'b1111;

endmodule


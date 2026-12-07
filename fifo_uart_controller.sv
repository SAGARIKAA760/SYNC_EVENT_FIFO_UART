`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 18:51:42
// Design Name: 
// Module Name: fifo_uart_controller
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



module fifo_uart_controller (
    input  logic        clk,
    input  logic        reset,

    input  logic [55:0] fifo_dout,
    input  logic        fifo_empty,
    output logic        fifo_rd_en,

    output logic        tx_start,
    output logic [7:0]  tx_data,
    input  logic        tx_busy,
    input  logic        tx_done
);

    typedef enum logic [2:0] {
        IDLE,
        FIFO_READ,
        FIFO_WAIT,
        FIFO_CAPTURE,
        BYTE_SEND,
        BYTE_WAIT
    } state_t;

    state_t state;

    logic [55:0] event_reg;
    logic [2:0] byte_count;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state      <= IDLE;
            fifo_rd_en <= 0;
            tx_start   <= 0;
            tx_data    <= 0;
            event_reg  <= 0;
            byte_count <= 0;
        end
        else begin
            fifo_rd_en <= 0;
            tx_start   <= 0;

            case (state)

                IDLE: begin
                    if (!fifo_empty)
                        state <= FIFO_READ;
                end

                FIFO_READ: begin
                    fifo_rd_en <= 1;
                    state <= FIFO_WAIT;
                end

                FIFO_WAIT: begin
                    state <= FIFO_CAPTURE;
                end

                FIFO_CAPTURE: begin
                    event_reg <= fifo_dout;
                    byte_count <= 0;
                    state <= BYTE_SEND;
                end

                BYTE_SEND: begin
                    if (!tx_busy) begin
                        case (byte_count)
                            0: tx_data <= event_reg[7:0];
                            1: tx_data <= event_reg[15:8];
                            2: tx_data <= event_reg[23:16];
                            3: tx_data <= event_reg[31:24];
                            4: tx_data <= event_reg[39:32];
                            5: tx_data <= event_reg[47:40];
                            6: tx_data <= event_reg[55:48];
                            default: tx_data <= 8'h00;
                        endcase

                        tx_start <= 1;
                        state <= BYTE_WAIT;
                    end
                end

                BYTE_WAIT: begin
                    if (tx_done) begin
                        if (byte_count == 6)
                            state <= IDLE;
                        else begin
                            byte_count <= byte_count + 1'b1;
                            state <= BYTE_SEND;
                        end
                    end
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

endmodule


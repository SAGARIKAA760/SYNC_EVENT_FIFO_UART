`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 18:51:02
// Design Name: 
// Module Name: baud_generator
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



module baud_generator #(
    parameter CLK_FREQ = 100_000_000,
    parameter BAUD_RATE = 9600
)(
    input  logic clk,
    input  logic reset,
    output logic baud_tick
);

    localparam CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;

    logic [31:0] baud_count;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            baud_count <= 0;
            baud_tick <= 0;
        end
        else begin
            baud_tick <= 0;

            if (baud_count == CLKS_PER_BIT - 1) begin
                baud_count <= 0;
                baud_tick <= 1;
            end
            else begin
                baud_count <= baud_count + 1'b1;
            end
        end
    end

endmodule

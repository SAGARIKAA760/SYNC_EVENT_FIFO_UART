`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 18:50:40
// Design Name: 
// Module Name: button_conditioner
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



module button_conditioner #(
    parameter DEBOUNCE_CYCLES = 1000000
)(
    input  logic clk,
    input  logic reset,
    input  logic button_in,
    output logic press_pulse
);

    logic sync_ff1;
    logic sync_ff2;
    logic stable_state;
    logic [31:0] debounce_count;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            sync_ff1 <= 0;
            sync_ff2 <= 0;
        end
        else begin
            sync_ff1 <= button_in;
            sync_ff2 <= sync_ff1;
        end
    end

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            stable_state <= 0;
            debounce_count <= 0;
            press_pulse <= 0;
        end
        else begin
            press_pulse <= 0;

            if (sync_ff2 == stable_state) begin
                debounce_count <= 0;
            end
            else begin
                if (debounce_count >= DEBOUNCE_CYCLES - 1) begin
                    stable_state <= sync_ff2;
                    debounce_count <= 0;

                    if (sync_ff2)
                        press_pulse <= 1;
                end
                else begin
                    debounce_count <= debounce_count + 1'b1;
                end
            end
        end
    end

endmodule

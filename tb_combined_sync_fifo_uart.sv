`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 19:04:17
// Design Name: 
// Module Name: tb_combined_sync_fifo_uart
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


module tb_combined_sync_fifo_uart;

    logic CLK100MHZ;
    logic CPU_RESETN;
    logic BTNU;
    logic BTND;

    logic [15:0] LED;
    logic [6:0] SEG;
    logic DP;
    logic [3:0] AN;
    logic UART_TX;

    localparam integer BIT_PERIOD = 104170;

    logic [7:0] received_byte;

    logic [55:0] expected_event [0:1];
    logic [7:0] received_bytes [0:13];

    integer received_count;
    integer captured_count;
    integer error_count;
    integer compare_errors;
    integer i;
    integer event_index;
    integer byte_index;

    logic [55:0] reconstructed_event;


    // DUT
    combined_sync_fifo_uart_top dut (
        .CLK100MHZ(CLK100MHZ),
        .CPU_RESETN(CPU_RESETN),
        .BTNU(BTNU),
        .BTND(BTND),
        .LED(LED),
        .SEG(SEG),
        .DP(DP),
        .AN(AN),
        .UART_TX(UART_TX)
    );


    // 100 MHz clock
    initial CLK100MHZ = 0;
    always #5 CLK100MHZ = ~CLK100MHZ;


    // Capture original event words
    always @(posedge CLK100MHZ) begin
        if (CPU_RESETN && dut.event_pulse) begin
            if (captured_count < 2) begin

                expected_event[captured_count] <=
                    dut.uart_event_data;

                $display("Captured Event %0d = %014h",
                         captured_count + 1,
                         dut.uart_event_data);

                captured_count <= captured_count + 1;

            end
        end
    end


    // UART receiver
    task automatic uart_receive_byte(output logic [7:0] rx_byte);

        integer j;

        begin

            // Wait for start bit
            @(negedge UART_TX);

            // Check start bit
            #(BIT_PERIOD/2);

            if (UART_TX !== 1'b0) begin
                $display("ERROR: Invalid start bit");
                error_count = error_count + 1;
            end

            // Receive 8 data bits
            for (j = 0; j < 8; j = j + 1) begin
                #(BIT_PERIOD);
                rx_byte[j] = UART_TX;
            end

            // Check stop bit
            #(BIT_PERIOD);

            if (UART_TX !== 1'b1) begin
                $display("ERROR: Invalid stop bit");
                error_count = error_count + 1;
            end

            received_bytes[received_count] = rx_byte;

            received_count = received_count + 1;

            $display("Received Byte %0d = %02h",
                     received_count, rx_byte);

        end

    endtask


    // Event button press
    task press_event;

        begin
            BTNU = 1'b1;
            repeat (1100000) @(posedge CLK100MHZ);

            BTNU = 1'b0;
            repeat (1100000) @(posedge CLK100MHZ);
        end

    endtask


    // Sync button press
    task press_sync;

        begin
            BTND = 1'b1;
            repeat (1100000) @(posedge CLK100MHZ);

            BTND = 1'b0;
            repeat (1100000) @(posedge CLK100MHZ);
        end

    endtask


    // Main stimulus
    initial begin

        CPU_RESETN = 1'b0;
        BTNU = 1'b0;
        BTND = 1'b0;

        received_count = 0;
        captured_count = 0;
        error_count = 0;
        compare_errors = 0;

        // Initialize arrays
        for (i = 0; i < 14; i = i + 1)
            received_bytes[i] = 8'h00;

        for (i = 0; i < 2; i = i + 1)
            expected_event[i] = 56'h0;

        // Reset
        repeat (10) @(posedge CLK100MHZ);
        CPU_RESETN = 1'b1;

        // Generate sync
        $display("Generating SYNC pulse...");
        press_sync();

        // Generate first event
        $display("Generating EVENT 1...");
        press_event();

        // Generate second event
        $display("Generating EVENT 2...");
        press_event();

        $display("Waiting for UART transmission...");

        // Wait maximum 100 ms
        repeat (10000000) @(posedge CLK100MHZ);


        // Reconstruct and compare received events
        $display("--------------------------------");
        $display("EVENT DATA COMPARISON");

        if (captured_count != 2) begin
            $display("ERROR: Expected 2 events, captured %0d",
                     captured_count);
            compare_errors = compare_errors + 1;
        end

        if (received_count != 14) begin
            $display("ERROR: Expected 14 bytes, received %0d",
                     received_count);
            compare_errors = compare_errors + 1;
        end

        if (captured_count == 2 && received_count == 14) begin

            for (event_index = 0;
                 event_index < 2;
                 event_index = event_index + 1) begin

                reconstructed_event = 56'h0;

                // Reconstruct 56-bit event from 7 bytes
                for (byte_index = 0;
                     byte_index < 7;
                     byte_index = byte_index + 1) begin

                    reconstructed_event[byte_index*8 +: 8] =
                        received_bytes[event_index*7 + byte_index];

                end

                $display("Expected Event %0d = %014h",
                         event_index + 1,
                         expected_event[event_index]);

                $display("Received Event %0d = %014h",
                         event_index + 1,
                         reconstructed_event);

                if (reconstructed_event !==
                    expected_event[event_index]) begin

                    $display("EVENT %0d DATA MISMATCH",
                             event_index + 1);

                    compare_errors = compare_errors + 1;

                end
                else begin

                    $display("EVENT %0d DATA MATCH",
                             event_index + 1);

                end

            end

        end


        // Final results
        $display("--------------------------------");
        $display("FINAL SIMULATION RESULTS");

        $display("Sync number = %0d", dut.sync_number);
        $display("Captured events = %0d", captured_count);
        $display("Received UART bytes = %0d", received_count);
        $display("UART framing errors = %0d", error_count);
        $display("Data comparison errors = %0d", compare_errors);
        $display("FIFO count = %0d", dut.fifo_count);
        $display("Lost events = %0d", dut.lost_event_count);

        if ((captured_count == 2) &&
            (received_count == 14) &&
            (error_count == 0) &&
            (compare_errors == 0) &&
            (dut.fifo_count == 0) &&
            (dut.lost_event_count == 0)) begin

            $display("COMPLETE UART EVENT DATA TEST PASSED");

        end
        else begin

            $display("COMPLETE UART EVENT DATA TEST FAILED");

        end

        $display("--------------------------------");

        $finish;

    end


    // Independent UART receiver
    initial begin

        wait (CPU_RESETN == 1'b1);

        repeat (14) begin
            uart_receive_byte(received_byte);
        end

    end

endmodule





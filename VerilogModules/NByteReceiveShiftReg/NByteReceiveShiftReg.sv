/*
 * TCES 330
 * Landon Wardle
 * 12/29/2026
 * N-byte shift register
*/ 

/*
 * An N-byte shift register that holds the last N bytes received.
 * Each new byte enters at Q[7:0] and pushes the older bytes toward the top of Q.
 *
 * N is the number of bytes to store
 *
 * Clk is the clock signal board's clock signal
 * Enable shifts in the byte on ShiftIn at the next clock edge, otherwise Q holds its value
 * ShiftIn is an 8-bit bus of the data being shifted in
 * ResetN is a low-driven clear signal
 * Q is the current state of the shift register
 */
module NByteReceiveShiftReg(Clk, Enable, ShiftIn, ResetN, Q);
    input Clk, Enable, ResetN;
    input [7:0] ShiftIn;

    parameter N = 6;
    localparam N_LOG = $clog2(N * 8);

    output logic [(N * 8 - 1):0] Q;

    always_ff @( negedge ResetN, posedge Clk ) begin
        if (!ResetN) begin
            Q <= (N_LOG)'(0); // Set Q to 0 to reset
        end else if (Enable) begin
            Q <= {Q[(((N - 1) * 8) - 1):0], ShiftIn}; // Shift the register
        end else begin
            Q <= Q; // Hold value
        end
    end
endmodule

/*
 * Testbench for the above module.
 * Shifts in a sequence of different bytes, then resets the register.
 */
module NByteReceiveShiftReg_tb();
    logic Clk, Enable, ResetN;
    logic [7:0] ShiftIn;

    // The value of the parameter N to test with
    localparam N_TEST = 6;
    localparam CLK_CYCLE_TIME = 20;

    logic [(N_TEST * 8 - 1):0] Q;

    // Initialize the clock
    always begin
        Clk = 0; #(CLK_CYCLE_TIME/2);
        Clk = 1; #(CLK_CYCLE_TIME/2);
    end

    // Wait n clock cycles
	task automatic WaitCycles(input [31:0] n);
		repeat (n) begin
			@(negedge Clk);
		end
	endtask

    NByteReceiveShiftReg #(.N(N_TEST)) DUT (Clk, Enable, ShiftIn, ResetN, Q);

    initial begin
        // Set up monitor
        $timeformat(-12, 0, "", 5);
		$display("time\tClk\tEnable\ShiftIn\tResetN\tQ");
		$monitor("%t\t%b\t%b\t%b\t%b\t%d", $time, Clk, Enable, ShiftIn, ResetN, Q);

        // Reset reg to predictable state
        Enable = 0;
        ResetN = 0;
        ShiftIn = 8'h00;

        // Enable reg
        WaitCycles(1);
        Enable = 1;
        ResetN = 1;

        WaitCycles(10);

        ShiftIn = 8'h67;

        WaitCycles(1);

        ShiftIn = 8'h68;

        WaitCycles(1);

        ShiftIn = 8'h69;

        WaitCycles(1);

        ShiftIn = 8'h70;

        WaitCycles(1);

        ShiftIn = 8'h71;

        WaitCycles(1);

        ShiftIn = 8'h72;

        WaitCycles(1);

        ShiftIn = 8'h73;

        WaitCycles(1);

        ShiftIn = 8'h00;

        WaitCycles(6);

        Enable = 0;
        ResetN = 0;

        WaitCycles(6);

        $stop;
    end
endmodule
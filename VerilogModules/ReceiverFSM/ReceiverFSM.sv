/*
 * TCES 330
 * Landon Wardle
 * 12/29/2026
 * UART Reception Driver
 */ 

typedef enum logic [2:0] 
{ 
	DriverInit,
	Poll,
	PopQueue,
	LatchByte 
} receiverState;


/*
 * The FSM for the UART buffer receiver.
 * Waits for the RS232 module to receive a byte, then latches it and removes it from the queue.
 *
 * PHRASE_SIZE is currently unused
 * Clk is the system clock
 * ResetN is the active-low reset, forces the FSM back to DriverInit
 * UARTValid is asserted by the RS232 module while a received byte is available on its data output
 * UARTReady tells the RS232 module to discard the current byte and expose the next one (pop internal queue)
 * LatchShiftReg enables an NByteReceiveShiftReg to latch the current byte, on the same clock edge that it is popped
 * CurrentState_out exposes the FSM's current state for observation/debug
 * NextState_out exposes the FSM's next state for observation/debug
 */
module ReceiverFSM #(
	parameter int PHRASE_SIZE = 16
) (
	Clk, 
	ResetN,
	UARTValid,
	UARTReady,
	LatchShiftReg,
	CurrentState_out,
	NextState_out);

	input Clk, ResetN, UARTValid;
	output logic UARTReady, LatchShiftReg;
	output receiverState CurrentState_out, NextState_out;

	receiverState CurrentState, NextState;

	assign CurrentState_out = CurrentState;
	assign NextState_out = NextState;

	always_comb begin
		// Default signal values
		UARTReady = 1'b0;
		LatchShiftReg = 1'b0;

		case(CurrentState)
			DriverInit: begin
				// No signals
			end
			Poll: begin
				// No signals, waiting on UARTValid
			end
			PopQueue: begin
				UARTReady = 1'b1;
				LatchShiftReg = 1'b1;
			end
			LatchByte: begin
				// No signals, gives UARTValid a cycle to update
			end
			default: begin
				// Nothing
			end
		endcase
	end

	// Combinational portion
	always_comb begin
		if (ResetN) begin
			case(CurrentState)
			DriverInit: NextState = Poll;
			Poll: begin
				if (UARTValid) begin
					NextState = PopQueue;
				end else begin
					NextState = Poll;
				end
			end
			PopQueue: NextState = LatchByte;
			LatchByte: NextState = Poll;
			default: NextState = DriverInit;
			endcase
		end else begin
			NextState = DriverInit;
		end
	end

	// Sequential portion
	always_ff @( posedge Clk ) begin
		CurrentState <= NextState;
	end
endmodule

/*
 * Testbench for the above module.
 * Simulates the RS232 module receiving a byte, then resets the FSM during a second one.
 */
module ReceiverFSM_tb();
	logic Clk, ResetN, UARTValid;
	logic UARTReady, LatchShiftReg;
	receiverState CurrentState, NextState;

    localparam CLK_CYCLE_TIME = 20;

    // Initialize the clock
	always begin
		#(CLK_CYCLE_TIME / 2) Clk = 0;
		#(CLK_CYCLE_TIME / 2) Clk = 1;
	end

	ReceiverFSM DUT (
		Clk, 
		ResetN,
		UARTValid,
		UARTReady,
		LatchShiftReg,
		CurrentState,
		NextState
	);

	// Wait n clock cycles
	task automatic WaitCycles(input [31:0] n);
		repeat (n) begin
			@(negedge Clk);
		end
	endtask

	// Resets the FSM
	task automatic ResetFSM();
		ResetN = 0;

		WaitCycles(1);

		ResetN = 1;

		WaitCycles(1);
	endtask

	initial begin
		$timeformat(-12, 0, "", 5);
		$display("Time\tClk\tResetN\tUARTValid\tUARTReady\tLatchShiftReg\tCurrentState\tNextState");
		$monitor("%t\t%b\t%b\t%b\t%b\t%b\t%h\t%h",
		$realtime, 		
			Clk, 
			ResetN,
			UARTValid,
			UARTReady,
			LatchShiftReg,
			CurrentState,
			NextState);

		UARTValid = 1'b0;

		// Set FSM to predictable state.
		ResetFSM();

		// Let FSM spin until data is available
		WaitCycles(5);

		UARTValid = 1'b1;
		WaitCycles(1);
		
		UARTValid = 1'b0;

		WaitCycles(4);

		// Lead into reception and reset
		UARTValid = 1'b1;

		WaitCycles(1);
		UARTValid = 1'b0;
		// Set FSM to predictable state.
		ResetFSM();

		WaitCycles(10);

		$stop;
	end
endmodule
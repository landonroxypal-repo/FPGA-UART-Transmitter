/*
 * TCES 330
 * Landon Wardle
 * 12/28/2026
 * UART Driver ver 2
 */ 


/*
 * A modified FSM for the UART driver when interfacing with an RS232 receiver module.
 * Identical to the original version in interface, but contains different sequential logic.
 *
 * Clk is the system clock
 * ResetN is the active-low reset, forces the FSM back to DriverInit
 * XMitGo tells the transmitter FSM to begin transmitting the current byte
 * TxEmpty is asserted by the transmitter FSM when it is done transmitting the current byte
 * TimerEnable enables the 1-second timer while waiting after each transmitted byte
 * TimerPulse is asserted by the timer once the 1-second wait has elapsed
 * IncrementPtr increments the pointer into the phrase data
 * ResetPtr resets the pointer back to the start of the phrase data
 * Ptr is the current 8-bit pointer value into the phrase data, checked against PHRASE_SIZE
 * CurrentState_out exposes the FSM's current state for observation/debug
 * NextState_out exposes the FSM's next state for observation/debug
 */
module RS232DriverFSM #(
	parameter int PHRASE_SIZE = 16
) (
	Clk, 
	ResetN, 
	XMitGo,
	TxEmpty,
	TimerEnable,
	TimerPulse,
	IncrementPtr,
	ResetPtr,
	Ptr,
	CurrentState_out,
	NextState_out);

	typedef enum logic [2:0] 
	{ 
		DriverInit, 
		LoadData,
		XMitGoState,
		Transmit,
		IncPtr,
		Wait1s,
		ResetPtrState
	} RS232driverState;

	input Clk, ResetN, TxEmpty, TimerPulse;
	output logic TimerEnable, XMitGo, IncrementPtr, ResetPtr;
	input [7:0] Ptr;

	RS232driverState CurrentState, NextState;

	output RS232driverState CurrentState_out, NextState_out;

	assign CurrentState_out = CurrentState;
	assign NextState_out = NextState;

	always_comb begin
		// Default signal values
		TimerEnable = 0;
		XMitGo = 0;
		ResetPtr = 0;
		IncrementPtr = 0;

		case(CurrentState)
			DriverInit: begin
				// No signals
				ResetPtr = 1;
			end
			LoadData: begin
				// Wait for one cycle because of input being clocked
			end
			XMitGoState: begin
				XMitGo = 1;
			end
			Transmit: begin
				// No signals
			end
			IncPtr: begin
				// No signals
				IncrementPtr = 1;
			end
			Wait1s: begin
				TimerEnable = 1;
			end
			ResetPtrState: begin
				// No Signals
				ResetPtr = 1;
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
				DriverInit: begin
					NextState = LoadData;
				end
				LoadData: NextState = XMitGoState;
				XMitGoState: NextState = Transmit;
				Transmit: begin
					if (TxEmpty) begin
						NextState = Wait1s;
					end else begin
						NextState = Transmit;
					end
				end
				IncPtr: begin
					NextState = LoadData;
				end
				Wait1s: begin
					if (TimerPulse) begin
						if (Ptr < PHRASE_SIZE - 1) begin
							NextState = IncPtr;
						end else begin
							NextState = ResetPtrState;
						end
					end else begin
						NextState = Wait1s;
					end
				end
				ResetPtrState: begin
					NextState = LoadData;
				end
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
 * Simulates the transmitter and timer responses to step the FSM through
 * a full phrase, the wait after each byte, and a reset.
 */
module RS232DriverFSM_tb();
	typedef enum logic [2:0] 
	{ 
		DriverInit, 
		LoadData,
		XMitGoState,
		Transmit,
		IncPtr,
		Wait1s,
		ResetPtrState
	} RS232driverState;

	logic Clk, ResetN, XMitGo, TimerEnable;

	logic [7:0] Ptr = 8'd0;
	RS232driverState CurrentState, NextState;

	logic TxEmpty = 0;
	logic TimerPulse = 0;
	logic IncrementPtr = 0;
	logic ResetPtr = 0;

    localparam CLK_CYCLE_TIME = 20;

    // Initialize the clock
	always begin
		#(CLK_CYCLE_TIME / 2) Clk = 0;
		#(CLK_CYCLE_TIME / 2) Clk = 1;
	end

	RS232DriverFSM DUT (
		Clk, 
		ResetN, 
		XMitGo,
		TxEmpty,
		TimerEnable,
		TimerPulse,
		IncrementPtr,
		ResetPtr,
		Ptr,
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
		$display("Time\tClk\tResetN\tXMitGo\tTxEmpty\tTimerEnable\tTimerPulse\tPtr\tCurrentState\tNextState");
		$monitor("%t\t%b\t%b\t%b\t%b\t%b\t%b\t%h\t%h\t%h",
			$realtime, 		
			Clk, 
			ResetN, 
			XMitGo,
			TxEmpty,
			TimerEnable,
			TimerPulse,
			Ptr,
			CurrentState,
			NextState);

		// Set FSM to predictable state.
		ResetFSM();

		// Allow progression to transmit state
		WaitCycles(10);

		// Simulate transmission finishing
		TxEmpty = 1;

		WaitCycles(1);

		TxEmpty = 0;

		// Allow next transmission cycle to begin
		WaitCycles(10);

		ResetFSM();

		// Exhaust transmission cycle
		WaitCycles(1);

		for (int i = 0; i < 17; i++) begin
			WaitCycles(3);

			TxEmpty = 1;

			WaitCycles(1);

			TimerPulse = 1;

			WaitCycles(1);

			TxEmpty = 0;
		end

		Ptr = 8'd15;

		WaitCycles(10);

		TxEmpty = 1;

		WaitCycles(1);

		TimerPulse = 1;
		TxEmpty = 0;

		WaitCycles(1);

		TimerPulse = 0;

		WaitCycles(4);
		//  

		// assert(PC_clr) 
		// else $error("PC_clr not asserted when reset! Expected PC_clr = %b, got PC_clr = %b.", 1'b1, PC_clr);

		$stop;
	end
endmodule
/*
 * TCES 330
 * Landon Wardle
 * 9/21/2026
 * UART Transmitter
 */ 


/*
 * The FSM for the UART transmitter.
 *
 * Clk is the system clock
 * ResetN is the active-low reset, forces the FSM back to TransmitterInit
 * XMitGo is asserted by the driver FSM to start transmitting the current byte
 * TxEmpty is asserted while idle to tell the driver FSM a new byte can be loaded
 * TimerEnable enables the bit timer during the start bit, data bits, and stop bit
 * TimerPulse is asserted by the timer once the current bit period has elapsed
 * ShiftRegInput is the current data bit coming from the shift register
 * TxOut is the serial transmit line driven out to the UART
 * IncrementCounter increments the shift count after a data bit has been sent
 * ResetCounter resets the shift count back to zero
 * ShiftCount is the 3-bit count of data bits shifted out, used to detect the last bit
 * CurrentState_out exposes the FSM's current state for observation/debug
 * NextState_out exposes the FSM's next state for observation/debug
 */
module TransmitterFSM #(
	parameter int PHRASE_SIZE = 16
) (
	Clk, 
	ResetN, 
	XMitGo,
	TxEmpty,
	TimerEnable,
	TimerPulse,
	ShiftRegInput,
	TxOut,
	IncrementCounter,
	ResetCounter,
	ShiftCount,
	LatchShiftReg,
	EnableShiftReg,
	CurrentState_out,
	NextState_out);

	typedef enum logic [2:0] 
	{ 
		TransmitterInit, 
		Idle,
		StartBit,
		TransmitBit,
		PopQueue,
		StopBit,
		StartBuffer,
		StopBuffer
	} transmitterState;

	input Clk, ResetN, TimerPulse, ShiftRegInput, XMitGo;
	input [2:0] ShiftCount;
	output logic TimerEnable, TxOut, TxEmpty, IncrementCounter, ResetCounter, LatchShiftReg, EnableShiftReg;

	transmitterState CurrentState, NextState;

	output transmitterState CurrentState_out, NextState_out;

	assign CurrentState_out = CurrentState;
	assign NextState_out = NextState;

	always_comb begin
		// Default signal values
		TxEmpty = 0;
		TimerEnable = 0;
		TxOut = 1;
		ResetCounter = 0;
		IncrementCounter = 0;
		LatchShiftReg = 0;
		EnableShiftReg = 0;

		case(CurrentState)
			TransmitterInit: begin
				// No signals
				ResetCounter = 1;
			end
			Idle: begin
				TxEmpty = 1;
				ResetCounter = 1;
			end
			StartBit: begin
				TxOut = 0;
				TimerEnable = 1;
				LatchShiftReg = 1;
				EnableShiftReg = 1;
			end
			StartBuffer: begin
				TxOut = 0;
			end
			StopBuffer: begin
				TxOut = 1;
			end
			TransmitBit: begin
				TxOut = ShiftRegInput;
				TimerEnable = 1;
			end
			PopQueue: begin
				TxOut = ShiftRegInput;
				IncrementCounter = 1;
				EnableShiftReg = 1;
			end
			StopBit: begin
				TxOut = 1;
				TimerEnable = 1;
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
				TransmitterInit: NextState = Idle;
				StartBuffer: NextState = TransmitBit;
				StopBuffer: NextState = Idle;
				Idle: begin
					if (XMitGo) begin
						NextState = StartBit;
					end else begin
						NextState = Idle;
					end
				end
				StartBit: begin
					if (TimerPulse) begin
						NextState = StartBuffer;
					end else begin
						NextState = StartBit;
					end
				end
				TransmitBit: begin
					if (TimerPulse) begin
						NextState = PopQueue;
					end else begin
						NextState = TransmitBit;
					end	
				end
				PopQueue: begin
					if (ShiftCount >= 3'b111) begin
						NextState = StopBit;
					end else begin
						NextState = TransmitBit;
					end	
				end
				StopBit: begin
					if (TimerPulse) begin
						NextState = StopBuffer;
					end else begin
						NextState = StopBit;
					end
				end
				default: NextState = TransmitterInit;
			endcase
		end else begin
			NextState = TransmitterInit;
		end
	end

	// Sequential portion
	always_ff @( posedge Clk ) begin
		CurrentState <= NextState;
	end
endmodule

/*
 * Testbench for the above module.
 * Simulates the timer pulses and shift count to step the FSM through one data frame.
 */
module TransmitterFSM_tb();
	typedef enum logic [2:0] 
	{ 
		TransmitterInit, 
		Idle,
		StartBit,
		TransmitBit,
		PopQueue,
		StopBit,
		StartBuffer,
		StopBuffer
	} transmitterState;

	logic Clk, ResetN, TimerEnable, TxOut, IncrementCounter, ResetCounter, LatchShiftReg, EnableShiftReg;

	transmitterState CurrentState, NextState;

	logic TxEmpty = 0;
	logic TimerPulse = 0;
	logic ShiftRegInput = Clk;
	logic XMitGo = 0;

	logic [2:0] ShiftCount = 3'b000;

    localparam CLK_CYCLE_TIME = 20;

    // Initialize the clock
	always begin
		#(CLK_CYCLE_TIME / 2) Clk = 0;
		#(CLK_CYCLE_TIME / 2) Clk = 1;
	end

	always begin
		#(CLK_CYCLE_TIME) ShiftRegInput = 0;
		#(CLK_CYCLE_TIME) ShiftRegInput = 1;
	end

	TransmitterFSM DUT (
		Clk, 
		ResetN, 
		XMitGo,
		TxEmpty,
		TimerEnable,
		TimerPulse,
		ShiftRegInput,
		TxOut,
		IncrementCounter,
		ResetCounter,
		ShiftCount,
		LatchShiftReg,
		EnableShiftReg,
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
		$display("Time\tClk\tResetN\tTxEmpty\tTimerEnable\tTimerPulse\tShiftRegInput\tTxOut\tCurrentState\tNextState");
		$monitor("%t\t%b\t%b\t%b\t%b\t%b\t%b\t%b\t%h\t%h",
			$realtime, 		
			Clk, 
			ResetN, 
			XMitGo,
			TxEmpty,
			TimerEnable,
			TimerPulse,
			ShiftRegInput,
			TxOut,
			CurrentState,
			NextState);

		// Set FSM to predictable state.
		ResetFSM();

		// Let it run wild
		WaitCycles(3);

		// Trigger a transmission
		XMitGo = 1;

		WaitCycles(1);

		XMitGo = 0;

		for (int i = 0; i < 10; i++) begin
			WaitCycles(11);

			TimerPulse = 1;

			WaitCycles(1);

			TimerPulse = 0;
		end

		ShiftCount = 3'b111;

		WaitCycles(3);

		TimerPulse = 1;

		WaitCycles(1);

		TimerPulse = 0;

		WaitCycles(10);

		$stop;
	end
endmodule
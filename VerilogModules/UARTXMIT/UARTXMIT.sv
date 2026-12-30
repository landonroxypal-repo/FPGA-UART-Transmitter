/*
 * TCES 330
 * Landon Wardle
 * 12/27/2026
 * UART Driver
 */ 


/*
 * The UARTXMIT module
 * Serializes one byte at a time: a start bit, 8 data bits (LSB first), and a stop bit.
 *
 * BAUD_RATE is the normal transmit speed in bits per second
 * CLOCK_FREQ is the frequency of Clk in Hz
 * Clk is the system clock
 * ResetN is the active-low reset, forces the FSM back to Init
 * TxData is the 8 bits of the next data frame or the currently being transmitted data frame
 * XMitGo tells the transmitter FSM to begin transmitting the current byte
 * TxEmpty is asserted by the transmitter FSM when it is done transmitting the current byte
 * TxOut is the current bit out
 * UseSlowBaud transmits at 2 baud instead of BAUD_RATE when high, for observation/debug
 */

 `timescale 1 ps / 1 ps
module UARTXMIT #(
	parameter int BAUD_RATE = 38_400,
	parameter int CLOCK_FREQ = 50_000_000
) (
	Clk,
	ResetN,
	TxData,
	XMitGo,
	TxEmpty,
	TxOut,
	UseSlowBaud);

	input Clk, ResetN, XMitGo, UseSlowBaud;
	input [7:0] TxData;
	logic [7:0] QueueContents;

	output logic TxEmpty, TxOut;

	logic TimerEnable, SlowTimerPulse, TimerPulse, ShiftRegInput, LatchShiftReg, IncrementCounter, ResetCounter, EnableShiftReg, CurrentTimerPulse;

	logic [2:0] ShiftCount; 

	localparam baudTimerReloadValue = int'(CLOCK_FREQ/BAUD_RATE) - 1'b1;
	localparam slowBaudTimerReloadValue = int'(CLOCK_FREQ/2) - 1'b1;

	assign ChosenPulse = UseSlowBaud ? SlowTimerPulse : TimerPulse;

	TransmitterFSM FSM (
		.Clk(Clk), 
		.ResetN(ResetN), 
		.XMitGo(XMitGo),
		.TxEmpty(TxEmpty),
		.TimerEnable(TimerEnable),
		.TimerPulse(ChosenPulse),
		.ShiftRegInput(ShiftRegInput),
		.TxOut(TxOut),
		.IncrementCounter(IncrementCounter),
		.ResetCounter(ResetCounter),
		.ShiftCount(ShiftCount),
		.LatchShiftReg(LatchShiftReg),
		.EnableShiftReg(EnableShiftReg)
		//,
		// CurrentState_out,
		// NextState_out
	);

	nBitCounter #(.n(3)) shiftCounter (
		.Up(IncrementCounter), 
		.Clk(Clk), 
		.Clr(ResetCounter), 
		.Q(ShiftCount)
	);

	Timer #(.N(baudTimerReloadValue)) baudTimer (
		.Clk(Clk), 
		.Enable(TimerEnable), 
		.ClrN(ResetN && TimerEnable), 
		.Pulse(TimerPulse)
	);

	Timer #(.N(slowBaudTimerReloadValue)) slowBaudTimer (
		.Clk(Clk), 
		.Enable(TimerEnable), 
		.ClrN(ResetN && TimerEnable), 
		.Pulse(SlowTimerPulse)
	);

	ShiftReg bitQueue (
		.aclr(~ResetN),
		.clock(Clk),
		.data(TxData),
		.enable(EnableShiftReg),
		.load(LatchShiftReg),
		.shiftin(1'b0),
		.shiftout(ShiftRegInput),
		.q(QueueContents)
	);

endmodule

/*
 * Testbench for the above module.
 * Transmits several different bytes at a shortened baud period, including
 * a reset in the middle of a frame.
 */
module UARTXMIT_tb();
	logic XMitGo, Clk, ResetN, TxEmpty, TxOut;
	logic [7:0] TxData;

    localparam CLK_CYCLE_TIME = 20;
	localparam CYCLE_COUNT = 300;

    // Initialize the clock
	always begin
		#(CLK_CYCLE_TIME / 2) Clk = 0;
		#(CLK_CYCLE_TIME / 2) Clk = 1;
	end

	UARTXMIT #(.BAUD_RATE(2), .CLOCK_FREQ(10)) DUT (
		.Clk(Clk),
		.ResetN(ResetN),
		.TxData(TxData),
		.XMitGo(XMitGo),
		.TxEmpty(TxEmpty),
		.TxOut(TxOut)
	);

	// Wait n clock cycles
	task automatic WaitCycles(input [31:0] n);
		repeat (n) begin
			@(negedge Clk);
		end
	endtask

	initial begin
		$timeformat(-12, 0, "", 5);
		$display("Time\t\tClk\t\tResetN\t\tTxData\t\tXMitGo\t\tTxEmpty");
		$monitor("%t\t\t%b\t\t%b\t\t%h\t\t%b\t\t%b",
			$realtime, 		
			Clk,
			ResetN,
			TxData,
			XMitGo,
			TxEmpty);

		XMitGo = 0;
		TxData = 8'hA5;
		ResetN = 0;

		WaitCycles(1);

		ResetN = 1;
		XMitGo = 1;

		WaitCycles(3);
		XMitGo = 0;

		WaitCycles(55);

		XMitGo = 1;
		TxData = 8'h67;

		WaitCycles(1);

		XMitGo = 0;
		
		WaitCycles(55);

		XMitGo = 1;
		TxData = 8'h67;

		WaitCycles(1);

		XMitGo = 0;

		WaitCycles(55);

		XMitGo = 1;
		TxData = 8'h89;

		WaitCycles(1);

		XMitGo = 0;

		WaitCycles(55);

		XMitGo = 1;
		TxData = 8'h00;

		WaitCycles(1);

		XMitGo = 0;

		WaitCycles(55);

		XMitGo = 1;
		TxData = 8'hFF;

		WaitCycles(1);

		XMitGo = 0;

		WaitCycles(75);

		XMitGo = 1;
		TxData = 8'h67;

		WaitCycles(1);

		XMitGo = 0;

		WaitCycles(17);

		ResetN = 0;

		WaitCycles(20);

		ResetN = 1;

		WaitCycles(3);

		XMitGo = 1;
		TxData = 8'hFA;

		WaitCycles(1);

		XMitGo = 0;

		WaitCycles(CYCLE_COUNT);
		//  

		// assert(PC_clr) 
		// else $error("PC_clr not asserted when reset! Expected PC_clr = %b, got PC_clr = %b.", 1'b1, PC_clr);

		$stop;
	end
endmodule
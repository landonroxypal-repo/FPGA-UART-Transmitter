/*
 * TCES 330
 * Landon Wardle
 * 12/27/2026
 * UART Driver
 */ 


/*
 * The TXDriver module
 * Reads the phrase from ROM and hands it to the transmitter one byte at a time.
 *
 * PHRASE_SIZE is the number of bytes in the phrase
 * TIMER_RELOAD_VALUE is the length of the driver FSM's wait in clock cycles
 * USE_RS232_FSM selects the FSM: 1 waits after every byte (RS232DriverFSM), 0 waits after every phrase (DriverFSM)
 * Clk is the system clock
 * ResetN is the active-low reset, forces the FSM back to Init
 * TxData is the 8 bits of the next data frame or the currently being transmitted data frame
 * XMitGo tells the transmitter FSM to begin transmitting the current byte
 * TxEmpty is asserted by the transmitter FSM when it is done transmitting the current byte
 */

 `timescale 1 ps / 1 ps
module TXDriver #(
	parameter int PHRASE_SIZE = 16,
	parameter int TIMER_RELOAD_VALUE = 50_000_000,
	parameter int USE_RS232_FSM = 1'b0
) (
	Clk,
	ResetN,
	TxData,
	XMitGo,
	TxEmpty);

	input Clk, ResetN, TxEmpty;
	output logic XMitGo;
	output logic [7:0] TxData;

	logic [7:0] Address;
	logic TimerEnable, IncrementPtr, ResetPtr, TimerPulse;

	generate
		if (USE_RS232_FSM == 1'b1) begin : gen_RS232_FSM
			RS232DriverFSM #(.PHRASE_SIZE(PHRASE_SIZE)) RS232FSM (
				.Clk(Clk), 
				.ResetN(ResetN), 
				.XMitGo(XMitGo),
				.TxEmpty(TxEmpty),
				.TimerEnable(TimerEnable),
				.TimerPulse(TimerPulse),
				.IncrementPtr(IncrementPtr),
				.ResetPtr(ResetPtr),
				.Ptr(Address)//,
				// .CurrentState(),
				// .NextState()
			);
		end else begin : gen_normal_FSM
			DriverFSM #(.PHRASE_SIZE(PHRASE_SIZE)) FSM (
				.Clk(Clk), 
				.ResetN(ResetN), 
				.XMitGo(XMitGo),
				.TxEmpty(TxEmpty),
				.TimerEnable(TimerEnable),
				.TimerPulse(TimerPulse),
				.IncrementPtr(IncrementPtr),
				.ResetPtr(ResetPtr),
				.Ptr(Address)//,
				// .CurrentState(),
				// .NextState()
			);
		end
	endgenerate

	nBitCounter #(.n(8)) addressCounter (
		.Up(IncrementPtr), 
		.Clk(Clk), 
		.Clr(ResetPtr), 
		.Q(Address)
	);

	Timer #(.N(TIMER_RELOAD_VALUE)) oneSecondtimer (
		.Clk(Clk), 
		.Enable(TimerEnable), 
		.ClrN(ResetN), 
		.Pulse(TimerPulse)
	);

	ROM phraseMemory (
		.address(Address),
		.clock(Clk),
		.q(TxData)
	);
endmodule

/*
 * Testbench for the above module.
 * Runs the driver with a short timer and an always-ready transmitter to
 * observe the bytes read from ROM.
 */
module TXDriver_tb();
	logic XMitGo, Clk, ResetN, TxEmpty;
	logic [7:0] TxData;

    localparam CLK_CYCLE_TIME = 20;
	localparam CYCLE_COUNT = 500;

    // Initialize the clock
	always begin
		#(CLK_CYCLE_TIME / 2) Clk = 0;
		#(CLK_CYCLE_TIME / 2) Clk = 1;
	end

	TXDriver #(.TIMER_RELOAD_VALUE(10)) DUT (
		.Clk(Clk),
		.ResetN(ResetN),
		.TxData(TxData),
		.XMitGo(XMitGo),
		.TxEmpty(TxEmpty)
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

		ResetN = 0;
		TxEmpty = 1;

		WaitCycles(1);

		ResetN = 1;

		WaitCycles(CYCLE_COUNT);
		//  

		// assert(PC_clr) 
		// else $error("PC_clr not asserted when reset! Expected PC_clr = %b, got PC_clr = %b.", 1'b1, PC_clr);

		$stop;
	end
endmodule
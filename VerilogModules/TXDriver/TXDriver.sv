/*
 * TCES 330
 * Landon Wardle
 * 12/27/2026
 * UART Driver
 */ 


/*
 * The TXDriver module
 *
 * TBD
 */
module TXDriver #(
	parameter int PHRASE_SIZE = 16
) (
	Clk
	ResetN
	TxData
	XMitGo
	TxEmpty);

	input Clk, ResetN, TxEmpty
	output logic XMitGo;
	output logic [7:0] TxData;

	logic [7:0] Address;
	logic TimerEnable, IncrementPtr, ResetPtr, TimerPulse;

	DriverFSM FSM (
		.Clk(Clk), 
		.ResetN(ResetN), 
		.XMitGo(XMitGo),
		.TxEmpty(TxEmpty),
		.TimerEnable(TimerEnable),
		.TimerPulse(TimerPulse),
		.IncrementPtr(IncrementPtr),
		.ResetPtr(ResetPtr),
		.Ptr(Address),
	);

	nBitCounter #(.n(16)) addressCounter (
		.Up(IncrementPtr), 
		.Clk(Clk), 
		.Clr(ResetPtr), 
		.Q(Address)
	);

	Timer oneSecondtimer (
		.Clk(Clk), 
		.Enable(TimerEnable), 
		.ClrN(ResetN), 
		.Pulse(TimerPulse),
	);

	ROM phraseMemory (
		.address(Address),
		.clock(Clk),
		.q(TxData)
	);
endmodule

module TXDriver_tb();
	logic XMitGo, Clk, ResetN, TxEmpty;
	logic [7:0] TxData;

    localparam CLK_CYCLE_TIME = 20;

    // Initialize the clock
	always begin
		#(CLK_CYCLE_TIME / 2) Clk = 0;
		#(CLK_CYCLE_TIME / 2) Clk = 1;
	end

	DriverFSM DUT (
		Clk
		ResetN
		TxData
		XMitGo
		TxEmpty
	);

	// Wait n clock cycles
	task automatic WaitCycles(input [31:0] n);
		repeat (n) begin
			@(negedge Clk);
		end
	endtask

	initial begin
		$timeformat(-12, 0, "", 5);
		$display("Time\tClk\TxData\tXMitGo\tTxEmpty");
		$monitor("%t\t%b\t%b\t%b\t%b\t%b\t%b\t%h\t%h\t%h",
			$realtime, 		
			Clk,
			ResetN,
			TxData,
			XMitGo,
			TxEmpty);

		WaitCycles(500);
		//  

		// assert(PC_clr) 
		// else $error("PC_clr not asserted when reset! Expected PC_clr = %b, got PC_clr = %b.", 1'b1, PC_clr);

		$stop;
	end
endmodule
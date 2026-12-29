/*
 * TCES 330
 * Landon Wardle
 * 12/28/2026
 * UART Transmitter
 */ 

 /*
  * Comments here
  *
  *
  */
module UARTTransmitter(CLOCK_50, SW, LEDR, KEY0, GPIO);
    input [9:0] SW;
    output [1:1] GPIO;
	input KEY0;
	input CLOCK_50;

	output [0:0] LEDR;

    logic SyncWire, ResetN, Reset;
    logic XMitGo, TxEmpty, TxOut;
    logic [7:0] TxData;

    assign LEDR[0] = Reset;
    assign ResetN = ~Reset;

    ButtonSynchronizer sync (
        .Clk(CLOCK_50), 
        .bi(KEY0), 
        .bo(SyncWire) 
    );

    KeyFilter filter (
        .Clk(CLOCK_50), 
        .In(SyncWire), 
        .Out(Reset)
    );

    TXDriver #(
	    .PHRASE_SIZE(16),
	    .TIMER_RELOAD_VALUE(50) //50_000_000
    ) driver (
        .Clk(CLOCK_50),
        .ResetN(ResetN),
        .TxData(TxData),
        .XMitGo(XMitGo),
        .TxEmpty(TxEmpty)
    );

    UARTXMIT #(
        .BAUD_RATE(38_400),
        .CLOCK_FREQ(50_000_000)
    ) transmitter (
        .Clk(CLOCK_50),
        .ResetN(ResetN),
        .TxData(TxData),
        .XMitGo(XMitGo),
        .TxEmpty(TxEmpty),
        .TxOut(TxOut)
    );

    assign GPIO[1] = TxOut;
endmodule
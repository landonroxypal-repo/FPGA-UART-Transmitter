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
module UARTTransmitter(CLOCK_50, SW, LEDR, KEY0, GPIO, HEX6, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0);
    input [9:0] SW;
    output [3:1] GPIO;
    output [6:0] HEX6, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;
	input KEY0;
	input CLOCK_50;
	
	output [9:0] LEDR;

    assign LEDR = SW;

    logic SyncWire, ResetN, Reset;
    logic XMitGo, TxEmpty, TxOut;
    logic [7:0] TxData;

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
	    .TIMER_RELOAD_VALUE(50_000_000)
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
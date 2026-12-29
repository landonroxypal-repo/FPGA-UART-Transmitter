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
module UARTTransmitter(CLOCK_50, SW, LEDR, HEX6, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0, KEY0, GPIO);
    input [9:0] SW;
    output [35:0] GPIO;
	input KEY0;
	input CLOCK_50;
	
	output [9:0] LEDR;
	output [0:6] HEX6, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;

    assign LEDR = SW;

    logic SyncWire, ResetN;
    logic XMitGo, TxEmpty, TxOut;
    logic [7:0] TxData;

    ButtonSynchronizer sync (
        .Clk(CLOCK_50), 
        .bi(KEY0), 
        .bo(SyncWire) 
    );

    KeyFilter filter (
        .Clk(CLOCK_50), 
        .In(SyncWire), 
        .Out(ResetN)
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

    assign GPIO[0] = TxOut;
endmodule
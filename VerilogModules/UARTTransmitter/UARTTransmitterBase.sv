/*
 * TCES 330
 * Landon Wardle
 * 12/28/2026
 * UART Transmitter
 */ 

/*
 * The original transmit-only version of the top-level module, kept for reference.
 * Shares its module name with UARTTransmitter.sv, so only add one of them to a project.
 *
 * CLOCK_50 is the board's 50 MHz system clock
 * SW is unused
 * LEDR[0] shows the reset pulse, which is only one clock cycle long
 * KEY0 is the active-low reset button, the reset pulse fires when it is released
 * GPIO[1] is the serial transmit line, driven by the transmitter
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
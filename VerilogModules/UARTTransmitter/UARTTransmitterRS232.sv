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
	    .TIMER_RELOAD_VALUE(50_000_000),
        .USE_RS232_FSM(1'b1)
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

    RS232Uart Uart (
        .clk_clk            (CLOCK_50),
        .reset_reset_n      (~Reset),
        .rs232_0_address    (Address),
        .rs232_0_chipselect (ChipSelect),
        .rs232_0_byteenable (ByteEnable),
        .rs232_0_read       (Read),
        .rs232_0_write      (Write),
        .rs232_0_writedata  (WriteData),
        .rs232_0_readdata   (ReadData),
        .rs232_0_UART_RXD   (RXD),
        .rs232_0_UART_TXD   (TXD),
        .rs232_0_irq        (Irq)
    );

    assign GPIO[3] = TxOut;
endmodule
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
module UARTTransmitter(CLOCK_50, SW, LEDR, KEY0, GPIO, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0);
    input [9:0] SW;
    output [3:1] GPIO;
    output [6:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;
	input KEY0;
	input CLOCK_50;
	
	output [0:0] LEDR;

    logic SyncWire, ResetN, Reset;
    logic XMitGo, TxEmpty, TxOut;
    logic [7:0] TxData;

    assign LEDR[0] = Reset;
    assign ResetN = ~Reset;

    logic UARTValid, UARTReady, LatchShiftReg;
    logic [7:0] RS232Data;
    logic [47:0] DisplayBus;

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

    ReceiverFSM receiverFSM (
		.Clk(CLOCK_50), 
		.ResetN(ResetN),
		.UARTValid(UARTValid),
		.UARTReady(UARTReady),
		.LatchShiftReg(LatchShiftReg)
	);

    NByteReceiveShiftReg #(.N(6)) displayBuffer (
        .Clk(CLOCK_50), 
        .Enable(LatchShiftReg), 
        .ShiftIn(RS232Data), 
        .ResetN(ResetN), 
        .Q(DisplayBus)
    );

    RS232UART Uart (
		.clk_clk                 (CLOCK_50),                 //                                clk.clk
		.reset_reset_n           (ResetN),           //                              reset.reset_n
		.rs232_0_UART_RXD        (GPIO[3]),        //         rs232_0_external_interface.RXD
		.rs232_0_from_uart_ready (UARTReady), // rs232_0_avalon_data_receive_source.ready
		.rs232_0_from_uart_data  (RS232Data),  //                                   .data
		.rs232_0_from_uart_valid (UARTValid) //                                   .valid
    );

    assign GPIO[3] = TxOut;

    AsciiDecoder Decoder0 (
        .Char(DisplayBus[7:0]),
        .SEG(HEX5)
    );
    AsciiDecoder Decoder1 (
        .Char(DisplayBus[15:8]),
        .SEG(HEX4)
    );
    AsciiDecoder Decoder2 (
        .Char(DisplayBus[23:16]),
        .SEG(HEX3)
    );
    AsciiDecoder Decoder3 (
        .Char(DisplayBus[31:24]),
        .SEG(HEX2)
    );
    AsciiDecoder Decoder4 (
        .Char(DisplayBus[39:32]),
        .SEG(HEX1)
    );
    AsciiDecoder Decoder5 (
        .Char(DisplayBus[47:40]),
        .SEG(HEX0)
    );
endmodule
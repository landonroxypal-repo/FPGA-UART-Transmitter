/*
 * TCES 330
 * Landon Wardle
 * 12/28/2026
 * UART Transmitter
 */ 

/*
 * The top-level module for the UART transmitter and receiver.
 * Repeatedly transmits the phrase stored in ROM one byte at a time, and shows the
 * last six bytes received by the RS232 core as characters on the HEX displays.
 *
 * CLOCK_50 is the board's 50 MHz system clock
 * LEDR[0] is lit while KEY[0] is held down, LEDR[9] is lit while slow baud is selected, the rest are unused
 * KEY[0] is the active-low reset button, the reset pulse fires when it is released. KEY[3:1] are unused
 * SW[9] selects the transmit baud rate: 0 for 38,400 baud, 1 for 2 baud (for observation/debug).
 *     The receiver always runs at 38,400 baud, so it cannot decode the slow output
 * GPIO[1] is the serial transmit line, driven by the transmitter
 * GPIO[3] is the serial receive line, read by the RS232 core. GPIO[2] is unused
 * HEX5 to HEX0 are the active-low 7-segment displays (segments a to g), HEX0 shows the newest byte
 */
module UARTTransmitter(CLOCK_50, LEDR, KEY, SW, GPIO, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0);
    inout [3:1] GPIO;
    input [9:9] SW;
    output [0:6] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;
	input KEY[3:0];
	input CLOCK_50;
	
	output [9:0] LEDR;

    localparam PHRASE_LENGTH = 28; // Hello my name is Landon    

    logic SyncWire, ResetN, Reset, Rx;
    logic XMitGo, TxEmpty, TxOut;
    logic [7:0] TxData;

    assign ResetN = ~Reset;
    assign LEDR[0] = ~KEY[0];
    assign LEDR[9] = SW[9];
    assign Rx = GPIO[3];

    logic UARTValid, UARTReady, LatchShiftReg;
    logic [7:0] RS232Data;
    logic [47:0] DisplayBus;

    ButtonSynchronizer sync (
        .Clk(CLOCK_50), 
        .bi(KEY[0]), 
        .bo(SyncWire) 
    );

    KeyFilter filter (
        .Clk(CLOCK_50), 
        .In(SyncWire), 
        .Out(Reset)
    );

    TXDriver #(
	    .PHRASE_SIZE(PHRASE_LENGTH),
	    .TIMER_RELOAD_VALUE(50_000_000), // For debug: 50_000_000_000
        .USE_RS232_FSM(1'b1)
    ) driver (
        .Clk(CLOCK_50),
        .ResetN(ResetN),
        .TxData(TxData),
        .XMitGo(XMitGo),
        .TxEmpty(TxEmpty)
    );

    UARTXMIT #(
        .BAUD_RATE(38_400), // For debug: 2 
        .CLOCK_FREQ(50_000_000)
    ) transmitter (
        .Clk(CLOCK_50),
        .ResetN(ResetN),
        .TxData(TxData),
        .XMitGo(XMitGo),
        .TxEmpty(TxEmpty),
        .TxOut(TxOut),
        .UseSlowBaud(SW[9])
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
		.rs232_0_UART_RXD        (Rx),        //         rs232_0_external_interface.RXD
		.rs232_0_from_uart_ready (UARTReady), // rs232_0_avalon_data_receive_source.ready
		.rs232_0_from_uart_data  (RS232Data),  //                                   .data
		.rs232_0_from_uart_valid (UARTValid) //                                   .valid
    );

    AsciiDecoder Decoder0 (
        .Char(DisplayBus[7:0]),
        .SEG(HEX0)
    );
    AsciiDecoder Decoder1 (
        .Char(DisplayBus[15:8]),
        .SEG(HEX1)
    );
    AsciiDecoder Decoder2 (
        .Char(DisplayBus[23:16]),
        .SEG(HEX2)
    );
    AsciiDecoder Decoder3 (
        .Char(DisplayBus[31:24]),
        .SEG(HEX3)
    );
    AsciiDecoder Decoder4 (
        .Char(DisplayBus[39:32]),
        .SEG(HEX4)
    );
    AsciiDecoder Decoder5 (
        .Char(DisplayBus[47:40]),
        .SEG(HEX5)
    );
endmodule
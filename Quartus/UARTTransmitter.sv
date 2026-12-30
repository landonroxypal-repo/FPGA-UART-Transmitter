/*
 * TCES 330
 * Landon Wardle
 * 11/11/2026
 * UART Transmitter
 */ 

/*
 * An early, unfinished draft of the top-level module. Not part of the Quartus project,
 * see VerilogModules/UARTTransmitter/UARTTransmitter.sv for the current version.
 *
 * KEY[2] is the button used for reset, the other keys are unused
 * CLOCK_50 is the board's 50 MHz system clock
 */
 module UARTTransmitter(KEY, CLOCK_50);
    input CLOCK_50;
    input [3:0] KEY;

    logic KEY_2_OUT, KEY_2_OUT_FILTERED;
    logic XMitGo, TxEmpty, TimerEnable, TimerPulse;

    ButtonSynchronizer synch1 ( .Clk(CLOCK_50), .bi(KEY[2]), .bo(KEY_2_OUT), .StateOut());
	KeyFilter filter1 (.Clk(CLOCK_50), .In(KEY_2_OUT), .Out(KEY_2_OUT_FILTERED));

    DriverFSM driver (
        .Clk(CLOCK_50), 
        .ResetN(KEY_2_OUT_FILTERED), 
        .XMitGo(XMitGo),
        .TxEmpty(TxEmpty),
        .TimerEnable(TimerEnable),
        .TimerPulse(TimerPulse),
        IncrementPtr,
        ResetPtr,
        Ptr,
    );

    TransmitterFSM transmitter (
        .Clk(CLOCK_50), 
        .ResetN(KEY_2_OUT_FILTERED), 
        .XMitGo(XMitGo),
        .TxEmpty(TxEmpty),
        .TimerEnable(TimerEnable),
        .TimerPulse(TimerPulse),
        ShiftRegInput,
        TxOut,
        IncrementCounter,
        ResetCounter,
        ShiftCount,
    );
 endmodule
# FPGA UART Transmitter

A UART transmitter and receiver written in SystemVerilog for a Cyclone V FPGA. The design repeatedly transmits a message stored in ROM at 38,400 baud (8 data bits, no parity, 1 stop bit) and shows the last six characters received on the 7-segment displays.

## Architecture

```mermaid
flowchart LR
    TXDriver -->|byte| UARTXMIT
    UARTXMIT -->|"serial, GPIO[1] to GPIO[3]"| RS232UART
    RS232UART -->|byte valid| ReceiverFSM
    ReceiverFSM -->|latch| Buffer[NByteReceiveShiftReg]
    RS232UART -->|byte| Buffer
    Buffer --> AsciiDecoder --> HEX[HEX displays]
```

**Transmit**
- `TXDriver` reads the message from ROM and hands it to `UARTXMIT` one byte at a time, waiting one second between bytes.
- `UARTXMIT` serializes each byte into a start bit, eight data bits (LSB first), and a stop bit.

**Receive**
- `RS232UART`, an Intel/Altera IP core, deserializes incoming frames and queues the received bytes.
- `ReceiverFSM` waits for the core to signal a valid byte, then latches it into the shift buffer and removes it from the queue.
- `NByteReceiveShiftReg` holds the last six bytes, which `AsciiDecoder` converts for the displays.

The top-level module is [`UARTTransmitter.sv`](VerilogModules/UARTTransmitter/UARTTransmitter.sv).

## State Machines

| Module | Diagram | Purpose |
|---|---|---|
| `RS232DriverFSM` | [RS232Driver.svg](StateMachines/RS232Driver.svg) | Sends the message, pausing after each byte (used by default) |
| `DriverFSM` | [driver.svg](StateMachines/driver.svg) | Original driver, pauses after each full message |
| `TransmitterFSM` | [transmitter.svg](StateMachines/transmitter.svg) | Controls the UART frame inside `UARTXMIT` |

## Board I/O

| Pin | Function |
|---|---|
| `GPIO[1]` | Serial transmit |
| `GPIO[3]` | Serial receive (connect to `GPIO[1]` for loopback) |
| `KEY[0]` | Reset, on release |
| `SW[9]` | Slow 2 baud transmit for observation (the receiver stays at 38,400 baud) |
| `HEX5`-`HEX0` | Last six characters received, newest on `HEX0` |

## Building

Open `Quartus/UARTTransmitter.qpf` in Quartus Prime, compile, and program the board. To change the message, edit `Quartus/ROM.mif` and update `PHRASE_LENGTH` in the top-level module.

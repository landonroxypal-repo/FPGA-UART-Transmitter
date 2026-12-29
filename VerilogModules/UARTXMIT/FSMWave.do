onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate /UARTXMIT_tb/Clk
add wave -noupdate /UARTXMIT_tb/ResetN
add wave -noupdate -hex /UARTXMIT_tb/TxData
add wave -noupdate /UARTXMIT_tb/XMitGo
add wave -noupdate /UARTXMIT_tb/TxEmpty
add wave -noupdate /UARTXMIT_tb/TxOut
add wave -noupdate /UARTXMIT_tb/DUT/FSM/CurrentState_out
add wave -noupdate /UARTXMIT_tb/DUT/FSM/LatchShiftReg
add wave -noupdate -hex /UARTXMIT_tb/DUT/QueueContents
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 0
configure wave -namecolwidth 150
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ps
update
WaveRestoreZoom {0 ps} {1 ns}

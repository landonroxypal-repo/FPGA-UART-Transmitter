# ModelSim script for AsciiDecoder_tb: prints the whole 7-segment font as
# ASCII art in the transcript and cross-checks it against Decoder.
# From the ModelSim console:  cd <...>/FPGAsrc/display ; do AsciiDecoder.do

if {[file exists work]} { vdel -lib work -all }
vlib work
vlog -sv -work work Decoder.sv AsciiDecoder.sv
vsim work.AsciiDecoder_tb
run -all

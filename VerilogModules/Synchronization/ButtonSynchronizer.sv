/*
 * TCES 330
 * Robert Cromer, Landon Wardle, Jenny Sheng
 * 6/4/2026
 * Moore State Machine design of the Button Synchronizer
 * register continuous input to be one clock cycle
 * using enumeration. 
 *
 * NOTE: Does not invert the button logic! The output pulse is active high and
 * fires when bi goes from low to high, so an active-low button pulses on release.
 */ 

typedef enum logic [1:0] {A, B, C} stateType;

/*
 * Turns a level change on a button into a single one-cycle pulse.
 *
 * Clk is the system clock
 * bi is the raw button input
 * bo is high for one clock cycle after bi goes from low to high
 * StateOut exposes the FSM's current state for observation/debug
 */
module ButtonSynchronizer( Clk, bi, bo, StateOut);
  input Clk, bi;        
  output bo;  
  output stateType StateOut; 

  stateType State, NextState;
  

  assign StateOut = State; 
  assign bo = (State == B);

  //CombLogic (use blocking assigns)
  //describe state transition
  //of a Moore machine
  always_comb begin
    case (State)
      A: begin
        if (bi) NextState = B; 
        else NextState = A;
      end  
      
      B: begin
        if (bi) NextState = C; 
        else NextState = A;
      end  
      
      C: begin
        if (bi) NextState = C; 
        else NextState = A;
       end
      
      default: begin
        NextState = A;
      end
    endcase 
  end 

  always_ff @(posedge Clk) begin
      State <= NextState;   // go to the state we described above
  end 
endmodule

/*
 * Testbench for the above module.
 * Drives bi high and then low so the output pulse can be checked on the waveform.
 */
module ButtonSynchronizer_tb;
  logic Clk, bi;        // system clock
  logic bo;             // system output 
  stateType StateOut; 
  	
  ButtonSynchronizer DUT( Clk, bi, bo, StateOut);
	
  always begin  // 50 MHz Clock
	  Clk = 1'b0; #10;
	  Clk = 1'b1; #10;
	end
  
  initial begin
    bi=1'b0; #25;//rest active
    assert(StateOut == A) $display("Start!");

    @(negedge Clk) bi=1'b1; #80;
    @(negedge Clk) bi=1'b0; #40;

    $stop;
  end
endmodule


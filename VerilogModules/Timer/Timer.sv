/*
 * TCES 330
 * Landon Wardle
 * 5/10/2026
 * Lab 6, Part 1
*/ 

/*
 * Frequency divider module to power other modules.
 *
 * Clk is the clock signal board's clock signal
 * Enable is the enable signal for the counter
 * ClrN is a low-driven clear signal
 * Pulse is the output pulse signal
 */
module Timer(Clk, Enable, ClrN, Pulse);
    input Clk, Enable, ClrN;
    output Pulse;

    parameter N = 50_000_000;
    localparam N_LOG = $clog2(N);

    logic [(N_LOG - 1):0] Q;

    always_ff @( negedge ClrN, posedge Clk ) begin
        if (!ClrN) begin
            Q <= (N_LOG)'(0); // Set Q to 0 to reset
        end else if (Enable) begin
            if (Q >= (N - 1)) begin
                Q <= (N_LOG)'(0); // Set Q to 0 to reset
            end else begin
                Q <= Q + 1'b1; // Increment Q by 1
            end
        end else begin
            Q <= Q; // Hold value
        end
    end

    // Only output 1 when counter is at maximum value
    assign Pulse = (Q == N - 1);
endmodule

/*
 * Testbench for the above module.
 * Checks that Pulse is only asserted on the last count of each timer cycle.
 */
module Timer_tb();
    logic Clk, Enable, ClrN, Pulse;

    // The value of the parameter N to test with
    localparam N_TEST = 10;
    // How many cycles to test for
    localparam TEST_CYCLES = 3;
    // The duration of an entire clock cycle
    localparam CLK_CYCLE_TIME = 10;

    localparam string ASSERT_MESSAGE = "Incorrect pulse output! Expected Pulse = %1b, got Pulse = %1b.";

    // Initialize the clock
    always begin
        Clk = 0; #(CLK_CYCLE_TIME/2);
        Clk = 1; #(CLK_CYCLE_TIME/2);
    end

    Timer #(.N(N_TEST)) DUT (Clk, Enable, ClrN, Pulse);

    initial begin
        // Set up monitor
        $timeformat(-12, 0, "", 5);
		$display("time\tClk\tEnable\tClrN\tPulse\tQ");
		$monitor("%t\t%b\t%b\t%b\t%b\t%d", $time, Clk, Enable, ClrN, Pulse, DUT.Q);

        // Reset counter to predictable state
        Enable = 0;
        ClrN = 0;

        // Enable counter
        @(negedge Clk); 
        Enable = 1;
        ClrN = 1;

        for (int cycle = 0; cycle < TEST_CYCLES; cycle++) begin
            $display("Test Cycle %d...", cycle + 1);

            for (int i = 0; i < N_TEST - 1; i++) begin
                assert(~Pulse) else $error({"Error counting up. ", ASSERT_MESSAGE}, 1'b0, Pulse);
                @(negedge Clk); 
            end

            assert(Pulse) else $error({"Error sending out pulse after counting. ", ASSERT_MESSAGE}, 1'b0, Pulse);
            @(negedge Clk);
        end

        $stop;
    end
endmodule
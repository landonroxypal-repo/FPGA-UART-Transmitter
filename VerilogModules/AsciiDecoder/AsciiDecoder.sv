// TCES 420
// Landon Wardle
// 12/16/2026
// AsciiDecoder: an 8-bit ASCII character onto a 7-segment display (best effort).
//
// Same output format as Decoder: SEG[0:6] = segments a..g, active-low.
//
//      a
//     ---
//  f |   | b
//     -g-
//  e |   | c
//     ---
//      d
//
// Letters use whichever case looks best on 7 segments (e.g. 'A' and 'a' both
// show A, 'B' and 'b' both show b). c, h, i, o, u keep separate lower-case forms.
// Characters with no reasonable glyph show the MARKER, which is blank.
//
// Char is the 8-bit ASCII character to display
// SEG is the active-low segment output, SEG[0] = a through SEG[6] = g

module AsciiDecoder (
    input  logic [7:0] Char,
    output logic [0:6] SEG
);

    // Glyphs are written active-HIGH as {a,b,c,d,e,f,g}, then inverted
    localparam logic [0:6] MARKER = 7'b0000000;   // blank, all segments off

    logic [7:0] Upper;
    logic [0:6] On;

    // Fold lower case to upper case
    assign Upper = (Char >= "a" && Char <= "z") ? Char - 8'h20 : Char;

    always_comb begin
        case (Char)
            // Lower-case letters that have their own (better) shape
            "c": On = 7'b0001101;
            "h": On = 7'b0010111;
            "i": On = 7'b0010000;
            "o": On = 7'b0011101;
            "u": On = 7'b0011100;

            default: begin
                case (Upper)
                    // Digits (identical to Decoder)
                    "0": On = 7'b1111110;
                    "1": On = 7'b0110000;
                    "2": On = 7'b1101101;
                    "3": On = 7'b1111001;
                    "4": On = 7'b0110011;
                    "5": On = 7'b1011011;
                    "6": On = 7'b1011111;
                    "7": On = 7'b1110000;
                    "8": On = 7'b1111111;
                    "9": On = 7'b1111011;

                    // Letters
                    "A": On = 7'b1110111;   // A
                    "B": On = 7'b0011111;   // b
                    "C": On = 7'b1001110;   // C
                    "D": On = 7'b0111101;   // d
                    "E": On = 7'b1001111;   // E
                    "F": On = 7'b1000111;   // F
                    "G": On = 7'b1011110;   // G
                    "H": On = 7'b0110111;   // H
                    "I": On = 7'b0000110;   // I (left side, so it differs from 1)
                    "J": On = 7'b0111100;   // J
                    "K": On = 7'b1010111;   // approximation
                    "L": On = 7'b0001110;   // L
                    "M": On = 7'b1010101;   // n with a top bar
                    "N": On = 7'b0010101;   // n
                    "O": On = 7'b1111110;   // O (same as zero)
                    "P": On = 7'b1100111;   // P
                    "Q": On = 7'b1110011;   // q
                    "R": On = 7'b0000101;   // r
                    "S": On = 7'b1011011;   // S (same as 5)
                    "T": On = 7'b0001111;   // t
                    "U": On = 7'b0111110;   // U
                    "V": On = 7'b0011100;   // u (approximation)
                    "W": On = 7'b1011100;   // u with a top bar
                    "X": On = 7'b0110111;   // H (approximation)
                    "Y": On = 7'b0111011;   // y
                    "Z": On = 7'b1101101;   // Z (same as 2)

                    // Punctuation
                    " ":  On = 7'b0000000;
                    "-":  On = 7'b0000001;
                    "_":  On = 7'b0001000;
                    "=":  On = 7'b0001001;
                    // Quote, apostrophe and backslash as hex codes: Quartus
                    // does not accept escaped characters in string literals
                    8'h22: On = 7'b0100010;   // "
                    8'h27: On = 7'b0100000;   // '
                    "[", "(": On = 7'b1001110;
                    "]", ")": On = 7'b1111000;
                    "?":  On = 7'b1100101;
                    "^":  On = 7'b1100010;
                    "|":  On = 7'b0000110;
                    "/":  On = 7'b0100101;
                    8'h5C: On = 7'b0010011;   // backslash

                    default: On = MARKER;
                endcase
            end
        endcase
    end

    assign SEG = ~On;   // active-low

endmodule


// synthesis translate_off
// =============================================================================
// Testbench: draws every printable character as 7-segment ASCII art so the font
// can be reviewed in the transcript, and cross-checks digits and A-F against
// the hex Decoder.
// =============================================================================
module AsciiDecoder_tb;

    logic [7:0] Char;
    logic [0:6] SEG;
    logic [3:0] BCD;
    logic [0:6] HexSEG;
    logic [0:6] Saved;
    int errors = 0;

    AsciiDecoder DUT (Char, SEG);
    Decoder      REF (BCD, HexSEG);

    // Draw a row of characters (up to 16) as 3 lines of ASCII art
    task automatic draw_row(input logic [7:0] first, input int count);
        string label = "", l1 = "", l2 = "", l3 = "";
        logic [0:6] s;
        for (int i = 0; i < count; i++) begin
            Char = first + i; #1;
            s = ~SEG;   // active-high: s[0]=a ... s[6]=g
            label = {label, (Char == 8'h20) ? "sp  " : $sformatf(" %s  ", Char)};
            l1 = {l1, s[0] ? " _  " : "    "};
            l2 = {l2, s[5] ? "|" : " ", s[6] ? "_" : " ", s[1] ? "|" : " ", " "};
            l3 = {l3, s[4] ? "|" : " ", s[3] ? "_" : " ", s[2] ? "|" : " ", " "};
        end
        $display("%s\n%s\n%s\n%s\n", label, l1, l2, l3);
    endtask

    task automatic expect_hex(input logic [7:0] c, input logic [3:0] digit);
        Char = c; BCD = digit; #1;
        if (SEG !== HexSEG) begin
            $error("'%s' = %b, but Decoder(%h) = %b", c, SEG, digit, HexSEG);
            errors++;
        end
    endtask

    initial begin
        // Font sheet: printable ASCII 0x20..0x7E
        for (int row = 8'h20; row < 8'h7F; row += 16)
            draw_row(row, (8'h7F - row < 16) ? 8'h7F - row : 16);

        // Digits and A-F must match the hex Decoder
        for (int d = 0; d < 10; d++) expect_hex("0" + d, d);
        expect_hex("A", 10); expect_hex("B", 11); expect_hex("C", 12);
        expect_hex("D", 13); expect_hex("E", 14); expect_hex("F", 15);

        // Non-printable bytes show the marker (blank)
        Char = 8'h01; #1;
        if (SEG !== ~7'b0000000) begin $error("0x01 is not the marker"); errors++; end
        Char = 8'h0A; #1;
        if (SEG !== ~7'b0000000) begin $error("0x0A is not the marker"); errors++; end

        // Case folding: 'a' == 'A', but 'c' != 'C'
        Char = "a"; #1; Saved = SEG; Char = "A"; #1;
        if (Saved !== SEG) begin $error("'a' and 'A' differ"); errors++; end
        Char = "c"; #1; Saved = SEG; Char = "C"; #1;
        if (Saved === SEG) begin $error("'c' and 'C' should differ"); errors++; end

        if (errors == 0) $display("*** ALL TESTS PASSED ***");
        else             $display("*** %0d ERROR(S) ***", errors);
        $stop;
    end

endmodule
// synthesis translate_on

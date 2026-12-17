`default_nettype none
`timescale 1ns/1ns

module beta_leak_unit (
    input  wire [3:0] beta,        // 4-bit decay factor (valid: 0..8; >8 clamped to 8)
    input  wire [7:0] potential,   // 8-bit previous membrane potential
    output reg  [7:0] leaked_pot   // 8-bit decayed membrane potential
);

    wire [3:0] beta_safe;
    assign beta_safe = (beta > 4'd8) ? 4'd8 : beta;

    always @(*) begin
        case (beta_safe)
            4'd0:    leaked_pot = 8'd0;
            4'd1:    leaked_pot = (potential >> 3);
            4'd2:    leaked_pot = (potential >> 2);
            4'd3:    leaked_pot = (potential >> 2) + (potential >> 3);
            4'd4:    leaked_pot = (potential >> 1);
            4'd5:    leaked_pot = (potential >> 1) + (potential >> 3);
            4'd6:    leaked_pot = (potential >> 1) + (potential >> 2);
            4'd7:    leaked_pot = (potential >> 1) + (potential >> 2) + (potential >> 3);
            4'd8:    leaked_pot = potential;
            default: leaked_pot = potential; // Safe fallback, zero X-propagation
        endcase
    end

endmodule
`default_nettype wire

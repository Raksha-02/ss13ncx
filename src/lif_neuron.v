`default_nettype none
`timescale 1ns/1ns

module lif_neuron (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       en,             // Cluster activity enable
    input  wire       load_en,        // Latch leaked previous potential
    input  wire [7:0] leaked_pot,     // From beta_leak_unit
    input  wire [7:0] acc_pot,        // From synapse_accumulator
    input  wire       spkblty_in,     // Hysteresis eligibility state in
    input  wire [7:0] thresh_high,    // Programmable upper threshold (default 230)
    input  wire [7:0] thresh_low,     // Programmable lower threshold (default 200)
    output wire [7:0] integrated_pot, // Pre-reset integrated potential
    output wire [7:0] next_pot,       // Post-reset potential for SRAM writeback
    output wire       spk,            // Output spike
    output wire       spkblty_out     // Updated hysteresis state
);

    reg [7:0] prev_pot_reg;

    always @(posedge clk) begin
        if (!rst_n) begin
            prev_pot_reg <= 8'd0;
        end else if (en && load_en) begin
            prev_pot_reg <= leaked_pot;
        end
    end

    // 9-bit unsigned addition with saturation at 255
    wire [8:0] sum_pot;
    assign sum_pot        = {1'b0, prev_pot_reg} + {1'b0, acc_pot};
    assign integrated_pot = sum_pot[8] ? 8'd255 : sum_pot[7:0];

    // Programmable Schmitt-trigger hysteresis firing
    assign spk         = spkblty_in && (integrated_pot > thresh_high);
    assign spkblty_out = (!spk) && (integrated_pot < thresh_low);

    // Hard reset to 0 on spike
    assign next_pot    = spk ? 8'd0 : integrated_pot;

endmodule
`default_nettype wire

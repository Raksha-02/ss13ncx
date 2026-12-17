`default_nettype none
`timescale 1ns/1ns

module synapse_accumulator (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       en,          // Cluster / lane activity enable
    input  wire       clear,       // Synchronous clear at start of layer/step
    input  wire [1:0] w_read,      // 2 binary synaptic weights
    input  wire [1:0] spk_in,      // 2 incoming binary spikes
    output wire [7:0] acc_potential
);

    wire [1:0] synapse_hit;
    wire [8:0] sum_next;
    reg  [7:0] acc_reg;

    assign synapse_hit[0] = w_read[0] & spk_in[0];
    assign synapse_hit[1] = w_read[1] & spk_in[1];
    assign sum_next       = {1'b0, acc_reg} + {7'd0, synapse_hit[0]} + {7'd0, synapse_hit[1]};

    always @(posedge clk) begin
        if (!rst_n) begin
            acc_reg <= 8'd0;
        end else if (clear) begin
            acc_reg <= 8'd0;
        end else if (en) begin
            acc_reg <= sum_next[8] ? 8'd255 : sum_next[7:0];
        end
    end

    assign acc_potential = acc_reg;

endmodule
`default_nettype wire

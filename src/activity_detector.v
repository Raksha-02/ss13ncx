`default_nettype none
`timescale 1ns/1ns

module activity_detector (
    input  wire [63:0]  in_spk,          // 64 incoming spikes for this cluster
    input  wire [511:0] prev_pot,        // 64 x 8-bit previous membrane potentials
    input  wire [255:0] beta,            // 64 x 4-bit decay parameters
    input  wire         pending_update,  // External/controller forced update flag
    output wire         active_flag,     // 1 = cluster requires compute/memory update
    output wire         wake_req         // 1 = wake cluster from idle state
);

    wire        has_incoming_spike;
    wire [63:0] lane_has_decay;
    wire        has_residual_decay;

    assign has_incoming_spike = |in_spk;

    genvar i;
    generate
        for (i = 0; i < 64; i = i + 1) begin : gen_decay_check
            wire [7:0] pot_lane  = prev_pot[(i*8)+7 : i*8];
            wire [3:0] beta_lane = beta[(i*4)+3 : i*4];
            // Needs update if potential is non-zero AND beta != 8 (i.e., decays or resets)
            assign lane_has_decay[i] = (pot_lane != 8'd0) && (beta_lane != 4'd8);
        end
    endgenerate

    assign has_residual_decay = |lane_has_decay;
    assign active_flag        = has_incoming_spike || has_residual_decay || pending_update;
    assign wake_req           = active_flag;

endmodule
`default_nettype wire

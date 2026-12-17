`default_nettype none
`timescale 1ns/1ns

module snn_cluster (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         cluster_en,      // Top-level scheduler enable for this cluster
    input  wire         clear_acc,       // Clear accumulators at start of timestep/layer
    input  wire         load_pot_en,     // Latch leaked potential into LIF neurons
    input  wire         out_select,      // 1 = drive valid outputs; 0 = zero-mask outputs
    input  wire         pending_update,  // Force active flag when controller requires sync

    input  wire [63:0]  in_spk,          // 64 input spikes (1 per lane)
    input  wire [127:0] weights,         // 64 x 2-bit synaptic weights
    input  wire [511:0] prev_pot,        // 64 x 8-bit previous potentials
    input  wire [255:0] beta,            // 64 x 4-bit decay factors
    input  wire [63:0]  spkblty_in,      // 64 hysteresis eligibility bits
    input  wire [7:0]   thresh_high,     // Programmable firing threshold
    input  wire [7:0]   thresh_low,      // Programmable hysteresis reset threshold

    output wire [63:0]  out_spikes,      // 64 generated output spikes
    output wire [511:0] next_pot,        // 64 x 8-bit post-reset potentials for SRAM
    output wire [63:0]  spkblty_out,     // 64 updated eligibility bits
    output wire         active_flag,     // Activity detector output to cluster_scheduler
    output wire         wake_req         // Wake request signal
);

    wire compute_en;
    wire load_en;

    // Gate synaptic accumulation when cluster is idle; always allow explicit potential load
    assign compute_en = cluster_en && active_flag;
    assign load_en    = cluster_en;

    // 1. Safe Activity Detector
    activity_detector u_act_det (
        .in_spk         (in_spk),
        .prev_pot       (prev_pot),
        .beta           (beta),
        .pending_update (pending_update),
        .active_flag    (active_flag),
        .wake_req       (wake_req)
    );

    // Internal unmasked buses
    wire [63:0]  raw_out_spikes;
    wire [511:0] raw_next_pot;
    wire [63:0]  raw_spkblty_out;

    // 2. 64 Parallel LIF Compute Lanes
    genvar lane;
    generate
        for (lane = 0; lane < 16; lane = lane + 1) begin : gen_neuron_lanes
            wire [7:0] lane_leaked_pot;
            wire [7:0] lane_acc_pot;
            wire [7:0] lane_int_pot;
            wire [1:0] lane_spk_pair = {in_spk[lane], in_spk[lane]};

            beta_leak_unit u_beta (
                .beta       (beta[(lane*4)+3 : lane*4]),
                .potential  (prev_pot[(lane*8)+7 : lane*8]),
                .leaked_pot (lane_leaked_pot)
            );

            synapse_accumulator u_accum (
                .clk           (clk),
                .rst_n         (rst_n),
                .en            (compute_en),
                .clear         (clear_acc),
                .w_read        (weights[(lane*2)+1 : lane*2]),
                .spk_in        (lane_spk_pair),
                .acc_potential (lane_acc_pot)
            );

            lif_neuron u_lif (
                .clk            (clk),
                .rst_n          (rst_n),
                .en             (load_en),
                .load_en        (load_pot_en),
                .leaked_pot     (lane_leaked_pot),
                .acc_pot        (lane_acc_pot),
                .spkblty_in     (spkblty_in[lane]),
                .thresh_high    (thresh_high),
                .thresh_low     (thresh_low),
                .integrated_pot (lane_int_pot),
                .next_pot       (raw_next_pot[(lane*8)+7 : lane*8]),
                .spk            (raw_out_spikes[lane]),
                .spkblty_out    (raw_spkblty_out[lane])
            );
        end
    endgenerate

    // Tie off unused upper lanes (16..63) when scaled for 2x2 Tiny Tapeout tiles
    assign raw_out_spikes[63:16]  = 48'd0;
    assign raw_next_pot[511:128]  = 384'd0;
    assign raw_spkblty_out[63:16] = 48'd0;

    // 3. Deterministic Zero-Masked Outputs (Eliminates 128'bx / 512'bx hazards)
    assign out_spikes  = out_select ? raw_out_spikes  : 64'd0;
    assign next_pot    = out_select ? raw_next_pot    : 512'd0;
    assign spkblty_out = out_select ? raw_spkblty_out : 64'd0;

endmodule
`default_nettype wire

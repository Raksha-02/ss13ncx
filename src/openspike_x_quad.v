`default_nettype none
`timescale 1ns/1ns

module openspike_x_quad (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [3:0]  cluster_en,
    input  wire        clear_acc,
    input  wire        load_pot_en,
    input  wire        out_select,
    input  wire [3:0]  pending_update,

    input  wire [7:0]  in_spk_byte,
    input  wire [15:0] weights_word,
    input  wire [31:0] prev_pot_word,
    input  wire [15:0] beta_word,
    input  wire [7:0]  spkblty_byte,
    input  wire [7:0]  thresh_high,
    input  wire [7:0]  thresh_low,

    output wire [3:0]  out_spikes_folded,
    output wire [31:0] next_pot_folded,
    output wire [3:0]  spkblty_out_folded,
    output wire [3:0]  active_flag,
    output wire [3:0]  wake_req
);

    wire [63:0]  in_spk_wide     = {8{in_spk_byte}};
    wire [127:0] weights_wide    = {8{weights_word}};
    wire [511:0] prev_pot_wide   = {16{prev_pot_word}};
    wire [255:0] beta_wide       = {16{beta_word}};
    wire [63:0]  spkblty_in_wide = {8{spkblty_byte}};

    wire [63:0]  out_spk_bus  [0:3];
    wire [511:0] next_pot_bus [0:3];
    wire [63:0]  spkblty_bus  [0:3];

    genvar c;
    generate
        for (c = 0; c < 4; c = c + 1) begin : gen_quad_clusters
            snn_cluster u_cluster (
                .clk            (clk),
                .rst_n          (rst_n),
                .cluster_en     (cluster_en[c]),
                .clear_acc      (clear_acc),
                .load_pot_en    (load_pot_en),
                .out_select     (out_select),
                .pending_update (pending_update[c]),
                .in_spk         (in_spk_wide),
                .weights        (weights_wide),
                .prev_pot       (prev_pot_wide),
                .beta           (beta_wide),
                .spkblty_in     (spkblty_in_wide),
                .thresh_high    (thresh_high),
                .thresh_low     (thresh_low),
                .out_spikes     (out_spk_bus[c]),
                .next_pot       (next_pot_bus[c]),
                .spkblty_out    (spkblty_bus[c]),
                .active_flag    (active_flag[c]),
                .wake_req       (wake_req[c])
            );

            assign out_spikes_folded[c]  = ^out_spk_bus[c];
            assign spkblty_out_folded[c] = ^spkblty_bus[c];
        end
    endgenerate

    wire [511:0] pot_xor_all = next_pot_bus[0] ^ next_pot_bus[1] ^ next_pot_bus[2] ^ next_pot_bus[3];
    assign next_pot_folded = pot_xor_all[31:0]    ^ pot_xor_all[63:32]   ^
                             pot_xor_all[95:64]   ^ pot_xor_all[127:96]  ^
                             pot_xor_all[159:128] ^ pot_xor_all[191:160] ^
                             pot_xor_all[223:192] ^ pot_xor_all[255:224] ^
                             pot_xor_all[287:256] ^ pot_xor_all[319:288] ^
                             pot_xor_all[351:320] ^ pot_xor_all[383:352] ^
                             pot_xor_all[415:384] ^ pot_xor_all[447:416] ^
                             pot_xor_all[479:448] ^ pot_xor_all[511:480];

endmodule
`default_nettype wire

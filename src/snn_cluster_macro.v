`default_nettype none
`timescale 1ns/1ns

module snn_cluster_macro (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cluster_en,
    input  wire        clear_acc,
    input  wire        load_pot_en,
    input  wire        out_select,
    input  wire        pending_update,

    input  wire [7:0]  in_spk_byte,
    input  wire [15:0] weights_word,
    input  wire [15:0] prev_pot_word,
    input  wire [15:0] beta_word,
    input  wire [7:0]  spkblty_byte,
    input  wire [7:0]  thresh_high,
    input  wire [7:0]  thresh_low,

    output wire        out_spikes_folded,
    output wire [15:0] next_pot_folded,
    output wire        spkblty_out_folded,
    output wire        active_flag,
    output wire        wake_req
);

    wire [63:0]  out_spk_bus;
    wire [511:0] next_pot_bus;
    wire [63:0]  spkblty_bus;

    snn_cluster u_cluster (
        .clk            (clk),
        .rst_n          (rst_n),
        .cluster_en     (cluster_en),
        .clear_acc      (clear_acc),
        .load_pot_en    (load_pot_en),
        .out_select     (out_select),
        .pending_update (pending_update),
        .in_spk         ({8{in_spk_byte}}),
        .weights        ({8{weights_word}}),
        .prev_pot       ({32{prev_pot_word}}),
        .beta           ({16{beta_word}}),
        .spkblty_in     ({8{spkblty_byte}}),
        .thresh_high    (thresh_high),
        .thresh_low     (thresh_low),
        .out_spikes     (out_spk_bus),
        .next_pot       (next_pot_bus),
        .spkblty_out    (spkblty_bus),
        .active_flag    (active_flag),
        .wake_req       (wake_req)
    );

    assign out_spikes_folded  = ^out_spk_bus;
    assign spkblty_out_folded = ^spkblty_bus;
    assign next_pot_folded    = next_pot_bus[15:0]    ^ next_pot_bus[31:16]   ^
                                next_pot_bus[47:32]   ^ next_pot_bus[63:48]   ^
                                next_pot_bus[79:64]   ^ next_pot_bus[95:80]   ^
                                next_pot_bus[111:96]  ^ next_pot_bus[127:112] ^
                                next_pot_bus[143:128] ^ next_pot_bus[159:144] ^
                                next_pot_bus[175:160] ^ next_pot_bus[191:176] ^
                                next_pot_bus[207:192] ^ next_pot_bus[223:208] ^
                                next_pot_bus[239:224] ^ next_pot_bus[255:240] ^
                                next_pot_bus[271:256] ^ next_pot_bus[287:272] ^
                                next_pot_bus[303:288] ^ next_pot_bus[319:304] ^
                                next_pot_bus[335:320] ^ next_pot_bus[351:336] ^
                                next_pot_bus[367:352] ^ next_pot_bus[383:368] ^
                                next_pot_bus[399:384] ^ next_pot_bus[415:400] ^
                                next_pot_bus[431:416] ^ next_pot_bus[447:432] ^
                                next_pot_bus[463:448] ^ next_pot_bus[479:464] ^
                                next_pot_bus[495:480] ^ next_pot_bus[511:496];

endmodule
`default_nettype wire

`default_nettype none

module tt_um_ss13ncx (
    input  wire [7:0] ui_in,    // Spike byte (run) or config data byte (load)
    output wire [7:0] uo_out,   // Status / spikes / wake / folded potential
    input  wire [7:0] uio_in,   // [0]=cfg_we, [3:1]=cfg_addr, [4]=out_sel
    output wire [7:0] uio_out,  // [7:4]=spkblty_out_folded[3:0]
    output wire [7:0] uio_oe,   // [7:4] outputs, [3:0] inputs (wait: [4] is input!)
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    wire       cfg_we   = uio_in[0];
    wire [2:0] cfg_addr = uio_in[3:1];
    // Use ui_in[7] or tie out_sel? Better: keep [7:4] outputs, use cfg reg bit for out_sel!

    reg [3:0]  cluster_en;
    reg        clear_acc;
    reg        load_pot_en;
    reg        out_select;
    reg [3:0]  pending_update;
    reg [15:0] weights_word;
    reg [31:0] prev_pot_word;
    reg [15:0] beta_word;
    reg [7:0]  spkblty_byte;
    reg [7:0]  thresh_high;
    reg [7:0]  thresh_low;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cluster_en     <= 4'b1111;
            clear_acc      <= 1'b0;
            load_pot_en    <= 1'b0;
            out_select     <= 1'b0;
            pending_update <= 4'b0000;
            weights_word   <= 16'h0101;
            prev_pot_word  <= 32'h0000_0000;
            beta_word      <= 16'hF0F0;
            spkblty_byte   <= 8'h00;
            thresh_high    <= 8'd128;
            thresh_low     <= 8'd64;
        end else if (ena && cfg_we) begin
            case (cfg_addr)
                3'b000: begin
                    cluster_en  <= ui_in[3:0];
                    clear_acc   <= ui_in[4];
                    load_pot_en <= ui_in[5];
                    out_select  <= ui_in[6];
                end
                3'b001: pending_update       <= ui_in[3:0];
                3'b010: weights_word[7:0]    <= ui_in;
                3'b011: weights_word[15:8]   <= ui_in;
                3'b100: beta_word[7:0]       <= ui_in;
                3'b101: beta_word[15:8]      <= ui_in;
                3'b110: thresh_high          <= ui_in;
                3'b111: thresh_low           <= ui_in;
            endcase
        end
    end

    wire [7:0] in_spk_byte = (ena && !cfg_we) ? ui_in : 8'd0;

    wire [3:0]  out_spikes_folded;
    wire [31:0] next_pot_folded;
    wire [3:0]  spkblty_out_folded;
    wire [3:0]  active_flag;
    wire [3:0]  wake_req;

    openspike_x_quad u_quad (
        .clk                (clk),
        .rst_n              (rst_n),
        .cluster_en         (cluster_en),
        .clear_acc          (clear_acc),
        .load_pot_en        (load_pot_en),
        .out_select         (out_select),
        .pending_update     (pending_update),
        .in_spk_byte        (in_spk_byte),
        .weights_word       (weights_word),
        .prev_pot_word      (prev_pot_word),
        .beta_word          (beta_word),
        .spkblty_byte       (spkblty_byte),
        .thresh_high        (thresh_high),
        .thresh_low         (thresh_low),
        .out_spikes_folded  (out_spikes_folded),
        .next_pot_folded    (next_pot_folded),
        .spkblty_out_folded (spkblty_out_folded),
        .active_flag        (active_flag),
        .wake_req           (wake_req)
    );

    assign uo_out  = out_select ? next_pot_folded[7:0]
                                : {wake_req, out_spikes_folded};
    assign uio_out = {spkblty_out_folded, 4'b0000};
    assign uio_oe  = 8'b1111_0000;

    wire _unused = &{uio_in[7:4], active_flag, next_pot_folded[31:8], 1'b0};

endmodule

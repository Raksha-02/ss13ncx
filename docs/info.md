## How it works

**SS13NCX** (`tt_um_ss13ncx`) is a 2×2-tile event-driven neuromorphic ASIC implementing a quad-cluster Spiking Neural Network (`openspike_x_quad`).

- **Compute array:** 4 `snn_cluster` instances, scaled to **16 parallel LIF neuron lanes per cluster (64 LIF neurons total)** to fit within Tiny Tapeout's `2x2` tile footprint.
- **Per-lane datapath:** Each lane contains a `beta_leak_unit`, a `synapse_accumulator`, and a `lif_neuron` with dual thresholds (`thresh_high`, `thresh_low`) and spikeability gating.
- **Host interface:** Configuration registers (`cluster_en`, `clear_acc`, `load_pot_en`, `out_select`, `pending_update`, `weights_word`, `beta_word`, `thresh_high`, `thresh_low`) are written over `ui_in[7:0]` when `uio_in[0]` (`cfg_we`) is high, addressed by `uio_in[3:1]` (`cfg_addr`). In run mode (`cfg_we = 0`), `ui_in[7:0]` streams the input spike byte.
- **Outputs:** When `out_select = 0`, `uo_out[7:0]` exposes `{wake_req[3:0], out_spikes_folded[3:0]}`. When `out_select = 1`, `uo_out[7:0]` outputs `next_pot_folded[7:0]`. `uio_out[7:4]` outputs `spkblty_out_folded[3:0]`.

## How to test

1. Apply reset (`rst_n = 0`) for at least 5 clock cycles with `ena = 1`, `ui_in = 0`, and `uio_in = 0`, then release `rst_n = 1`.
2. Write configuration bytes by setting `uio_in[0] = 1`, `uio_in[3:1] = cfg_addr`, and `ui_in = data` for one clock cycle each:
   - `cfg_addr = 3'b000`: `{1'b0, out_select, load_pot_en, clear_acc, cluster_en[3:0]}`
   - `cfg_addr = 3'b001`: `pending_update[3:0]`
   - `cfg_addr = 3'b010` / `3'b011`: `weights_word[7:0]` / `weights_word[15:8]`
   - `cfg_addr = 3'b100` / `3'b101`: `beta_word[7:0]` / `beta_word[15:8]`
   - `cfg_addr = 3'b110` / `3'b111`: `thresh_high` / `thresh_low`
3. Deassert `uio_in = 0` and stream input spike bytes on `ui_in[7:0]` while observing `uo_out[7:0]` and `uio_out[7:4]`.
4. The automated cocotb smoke test in `test/test.py` runs this sequence and checks that all output bits remain resolvable in both spike and folded-potential modes.

## External hardware

No external hardware is required; all stimulus and configuration can be driven directly over the Tiny Tapeout digital I/O pins (`ui_in`, `uo_out`, `uio`).

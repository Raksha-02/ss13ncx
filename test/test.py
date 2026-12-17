import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


async def write_cfg(dut, addr, data):
    """Write one config byte into tt_um_ss13ncx over ui_in / uio_in."""
    dut.ui_in.value = data
    # uio_in[0] = cfg_we (1), uio_in[3:1] = cfg_addr
    dut.uio_in.value = ((addr & 0x7) << 1) | 0x1
    await ClockCycles(dut.clk, 1)
    dut.uio_in.value = 0


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start SS13NCX smoke test")

    # 50 MHz clock (20 ns period)
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 2)

    # Load basic configuration
    await write_cfg(dut, 0b000, 0x0F)  # enable all 4 clusters, out_select=0
    await write_cfg(dut, 0b010, 0x05)  # weights_word[7:0]
    await write_cfg(dut, 0b011, 0x05)  # weights_word[15:8]
    await write_cfg(dut, 0b100, 0xF0)  # beta_word[7:0]
    await write_cfg(dut, 0b101, 0xF0)  # beta_word[15:8]
    await write_cfg(dut, 0b110, 0x40)  # thresh_high = 64
    await write_cfg(dut, 0b111, 0x20)  # thresh_low = 32

    # Run spike stimulus
    dut.uio_in.value = 0
    for pattern in [0xFF, 0xAA, 0x55, 0xFF, 0x00]:
        dut.ui_in.value = pattern
        await ClockCycles(dut.clk, 2)
        assert dut.uo_out.value.is_resolvable, f"Unresolvable uo_out: {dut.uo_out.value}"

    # Switch out_select=1 to check folded potential output path
    await write_cfg(dut, 0b000, 0x4F)  # cluster_en=4'b1111, out_select=1
    await ClockCycles(dut.clk, 2)
    assert dut.uo_out.value.is_resolvable, f"Unresolvable uo_out (pot mode): {dut.uo_out.value}"

    dut._log.info(f"SS13NCX smoke test passed (uo_out={dut.uo_out.value})")

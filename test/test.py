# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, Timer
import matplotlib.pyplot as plt

bit_width = 16
bit_move = 2**10
max_val = 2**bit_width
border_val = 2**(bit_width-1)-1

def from_fixed_point(x):
    if x > border_val:
        x = x - max_val
    return x/bit_move

@cocotb.test()
async def test_project(dut):

    sim_time = 1.5
    iterations = int(sim_time/0.0001)
    time = [i*0.0001 for i in range(iterations)]

    # Set the clock
    clock = Clock(dut.clk, 200, units="ns")
    cocotb.start_soon(clock.start())

    # Class1 Test
    dut._log.info("Class1 Start")
    with open("ans_class1.txt") as f:
        ans_list = [float(line) for line in f.read().splitlines()]
    with open("input_class1.txt") as f:
        I = [float(line) for line in f.read().splitlines()]
    
    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.rst_n.value = 0
    await Timer(100, units="ns")
    await ClockCycles(dut.clk, 1)
    
    dut._log.info("Class1 behavior")
    dut.rst_n.value = 1
    v_list = []
    for I_stim, ans in zip(I, ans_list):
        i = int(I_stim) >> 4
        # i = i ^ 1
        dut.ui_in.value = i & 0xFF
        await Timer(100, units="ns")

        for _ in range(18*10):
            await ClockCycles(dut.clk, 1)
            await Timer(100, units="ns")

        v = (dut.uio_out.value << 8) | dut.uo_out.value
        v_list.append(from_fixed_point(v))
        assert from_fixed_point(v) == float(ans)

    plt.figure()
    plt.plot(time, v_list)
    plt.savefig("v_class1.png")

    # Class2 Test
    dut._log.info("Class2 Start")
    with open("ans_class2.txt") as f:
        ans_list = [float(line) for line in f.read().splitlines()]
    with open("input_class2.txt") as f:
        I = [float(line) for line in f.read().splitlines()]
    
    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.rst_n.value = 0
    await Timer(100, units="ns")
    await ClockCycles(dut.clk, 1)

    dut._log.info("Class2 behavior")
    dut.rst_n.value = 1
    v_list = []
    for I_stim, ans in zip(I, ans_list):
        i = int(I_stim) >> 4
        i = i ^ 1
        dut.ui_in.value = i & 0xFF
        await Timer(100, units="ns")

        for _ in range(18*10):
            await ClockCycles(dut.clk, 1)
            await Timer(100, units="ns")

        v = (dut.uio_out.value << 8) | dut.uo_out.value
        v_list.append(from_fixed_point(v))
        assert from_fixed_point(v) == float(ans)

    plt.figure()
    plt.plot(time, v_list)
    plt.savefig("v_class2.png")
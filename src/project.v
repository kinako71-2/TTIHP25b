/*
 * Copyright (c) 2024 Your Name
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_pqn (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  // All output pins must be assigned. If not used, assign to 0.
  reg signed [15:0] v;
  reg signed [15:0] i;
  wire mode;

  assign uo_out  = v[7:0];
  assign uio_out = v[15:8];
  assign uio_oe  = 8'b11111111;
  assign i[15:8]= {4'b0, ui_in[7:4]};
  assign i[7:0] = {ui_in[3:1], 5'b0}; // Use the last 8 bits of ui_in as input current
  assign mode = ui_in[0]; // Use the first bit of ui_in as mode

  pqn pqn_inst(
    .clk(clk),
    .rst_n(rst_n),
    .mode(mode),
    .I_stim(i),
    .v_out(v)
  );

  // List all unused inputs to prevent warnings
  wire _unused = &{ena, uio_in};

endmodule
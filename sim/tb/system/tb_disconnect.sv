`timescale 1ns/1ps
// Run the same three-board fixture with the interruption scenario.
module tb_disconnect;
    tb_system #(.BREAK_TEST(1)) board_test();
endmodule

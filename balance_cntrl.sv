module balance_cntrl(
    input logic clk, rst_n,  // 50MHz clock and active low reset 
    input logic vld,  // high when new inertial sensor reading (ptch) is ready 
    input logic signed [15:0] ptch,  // signed 16-bit pitch signal from inertial_interface
    input logic signed [15:0] ptch_rt,  // signed 16-bit pitch rate from inertial_interface, used for D_term
    input logic pwr_up,  // asserted when Segway balance control is powered up, used to keep ss_tmr at zero until then
    input logic rider_off,  // asserted when no rider detected, zeros out integrator  
    input logic [11:0] steer_pot,  // 12-bit steer potentiometer input
    input logic en_steer,  // enable steering control
    output logic [11:0] lft_spd,  // left wheel speed command
    output logic [11:0] rght_spd, // right wheel speed command
    output logic too_fast  // DUT output
);

parameter fast_sim = 1; // set to 1 to enable fast simulation mode

logic signed [11:0] PID_cntrl;
logic [7:0] ss_tmr;

PID #(
    .fast_sim(fast_sim)
) iPID (
    .clk(clk),
    .rst_n(rst_n),
    .vld(vld),
    .ptch(ptch),
    .ptch_rt(ptch_rt),
    .pwr_up(pwr_up),
    .rider_off(rider_off),
    .PID_cntrl(PID_cntrl),
    .ss_tmr(ss_tmr)
);

SegwayMath iSegwayMath (
    .PID_cntrl(PID_cntrl),
    .ss_tmr(ss_tmr),
    .steer_pot(steer_pot),
    .en_steer(en_steer),
    .pwr_up(pwr_up),
    .lft_spd(lft_spd),
    .rght_spd(rght_spd),
    .too_fast(too_fast)
);

endmodule
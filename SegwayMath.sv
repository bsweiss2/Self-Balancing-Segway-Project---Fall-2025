module SegwayMath (
    input logic signed [11:0] PID_cntrl,
    input logic [7:0] ss_tmr, //8-bit unsigned
    input logic [11:0] steer_pot,
    input logic en_steer,
    input logic pwr_up,
    output logic signed [11:0] lft_spd,
    output logic signed [11:0] rght_spd,
    output logic too_fast
);

logic signed [19:0] signed_PID_ext;
logic signed [11:0] PID_ss;

logic [11:0] steer_pot_sat;

logic signed [11:0] subt1_steer;

logic signed [12:0] asr3;
logic signed [12:0] asr4;
logic signed [12:0] asr_addition;

logic signed [12:0] final_addition_steer;
logic signed [12:0] final_subtraction_steer;

logic signed [12:0] lft_torque;
logic signed [12:0] rght_torque;

localparam MIN_DUTY = 13'h0A8;
localparam LOW_TORQUE_BAND = 7'h2A;
localparam GAIN_MULT = 4'h4;

logic signed [12:0] lft_torque_comp;
logic signed [12:0] left_second_mux;

logic signed [12:0] lft_shaped;
logic signed [12:0] abs_lft_torque;

logic signed [12:0] rght_torque_comp;
logic signed [12:0] abs_rght_torque;
logic signed [12:0] rght_second_mux;
logic signed [12:0] rght_shaped;


//pid_ss
assign signed_PID_ext = PID_cntrl * $signed({1'b0, ss_tmr});
assign PID_ss = signed_PID_ext[19:8];




//lft_torque and rght_torque
assign steer_pot_sat = (steer_pot > 12'hE00) ? 12'hE00 :
                       (steer_pot < 12'h200) ? 12'h200 :
                                               steer_pot;
 
assign subt1_steer = steer_pot_sat - 12'h7FF; //+ and - are agnostic. they dont care about signs

//sign extend to shift AND to grow to 13 bits simulateously
assign asr3 = {{4{subt1_steer[11]}}, subt1_steer[11:3]}; //dble check this
assign asr4 = {{5{subt1_steer[11]}}, subt1_steer[11:4]}; //dble check this
assign asr_addition = asr3 + asr4;

assign final_addition_steer = {PID_ss[11], PID_ss} + asr_addition;
assign final_subtraction_steer = {PID_ss[11], PID_ss} - asr_addition;

//torque muxes

assign lft_torque = (en_steer) ? final_addition_steer : {PID_ss[11], PID_ss};
assign rght_torque = (en_steer) ? final_subtraction_steer : {PID_ss[11], PID_ss};

//deadzone shaping left

assign lft_torque_comp = (lft_torque[12]) ? (lft_torque - MIN_DUTY) : (lft_torque + MIN_DUTY);

assign abs_lft_torque = (lft_torque[12]) ? -lft_torque : lft_torque;

assign left_second_mux = (abs_lft_torque > LOW_TORQUE_BAND) ? lft_torque_comp : (lft_torque * $signed(GAIN_MULT));

assign lft_shaped = (pwr_up) ? (left_second_mux) : 13'h0000; 

//deadzone shaping right
// right side shaping (mirror of left)


assign rght_torque_comp = (rght_torque[12]) ? (rght_torque - MIN_DUTY) : (rght_torque + MIN_DUTY);

assign abs_rght_torque = (rght_torque[12]) ? -rght_torque : rght_torque;

assign rght_second_mux = (abs_rght_torque < LOW_TORQUE_BAND) ? (rght_torque * $signed(GAIN_MULT)) : rght_torque_comp;

assign rght_shaped = (pwr_up) ? rght_second_mux : 13'sh0000;

//generation of the too fast signal 

//12 bit saturation
// assign lft_spd = (!lft_shaped[12] && |lft_shaped[11]) ? 12'h7FF :
//                  ( lft_shaped[12] && ~&lft_shaped[11]) ? 12'h800 :
//                  lft_shaped[11:0];

// assign rght_spd = (!rght_shaped[12] && |rght_shaped[11]) ? 12'h7FF :
//                  ( rght_shaped[12] && ~&rght_shaped[11]) ? 12'h800 :
//                  rght_shaped[11:0];

assign lft_spd = (lft_shaped[12] == lft_shaped[11]) ?
                 lft_shaped[11:0] :
                 (lft_shaped[12] ? 12'h800 : 12'h7FF);

assign rght_spd = (rght_shaped[12] == rght_shaped[11]) ?
                 rght_shaped[11:0] :
                 (rght_shaped[12] ? 12'h800 : 12'h7FF);





assign too_fast = (lft_spd > $signed(12'd1536)) || (rght_spd > $signed(12'd1536));

















endmodule
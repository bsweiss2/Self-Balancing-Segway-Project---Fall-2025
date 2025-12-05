module PID (
    input logic clk,
    input logic rst_n,
    input logic vld,
    input logic signed [15:0] ptch,
    input logic signed [15:0] ptch_rt,
    input logic pwr_up,
    input logic rider_off,
    output logic signed [11:0] PID_cntrl,
    output logic [7:0] ss_tmr
);

/* Internal Signals */

// saturated 10-bit pitch error
logic signed [9:0] ptch_err_sat;
// proportional term
logic signed [14:0] P_term;

// integral term
logic signed [14:0] I_term;

// derivative term
logic signed [12:0] D_term;

// extended terms for summation
logic signed [15:0] P_term_ext;
logic signed [15:0] I_term_ext;
logic signed [15:0] D_term_ext;

// intermediate 16-bit PID result before saturation
logic signed [15:0] PID_intermediate;

// integrator accumulator
logic signed [17:0] integrator;

// sign-extended 18-bit pitch error
logic signed [17:0] ptch_err_extend;

// accumulator for integrator update 
logic signed [17:0] accum;

// next value for the integrator
logic signed [17:0] nxt_integrator_value;

 // overflow detection for integrator
logic ov_logic;

// long timer for ss_tmr generation
logic [26:0] long_tmr;

// muxed version of long timer
logic [26:0] ss_mux;

localparam P_COEFF = 5'h09; 

// fast sim parameter
parameter fast_sim = 1;

// TO DO - WHEN TESTING SEE WHAT VECTOR DOES. SEE IF U CAN DELETE IT 

logic [8:0] vector;
generate
    if(fast_sim == 1) begin
        assign vector = 9'b100000000;
    end else begin
        assign vector = 9'b111111111;
    end
endgenerate

/* P Term Math */

//saturating ptch 16B signal to a 10B signal
assign ptch_err_sat = (!ptch[15] && |ptch[14:9]) ? 10'h1FF:
                      (ptch[15] && ~&ptch[14:9]) ? 10'h200:
                      ptch[9:0];

assign P_term = ptch_err_sat * $signed(P_COEFF);


/* I Term Math */

//sign extend into 18 bits
assign ptch_err_extend = {{8{ptch_err_sat[9]}}, ptch_err_sat};

assign accum = ptch_err_extend + integrator;

assign nxt_integrator_value = (vld && !ov_logic) ? accum : integrator;


assign ov_logic = (ptch_err_extend[17] && integrator[17] && ~accum[17]) || 
                  (~ptch_err_extend[17] && ~integrator[17] && accum[17]);



// sequential integrator register
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        integrator <= 18'b0;
    end
    else if (rider_off) begin
        integrator <= 18'b0;
    end
    else begin
        integrator <= nxt_integrator_value;
    end
end

generate
  if (fast_sim == 1) begin

 // Saturate I_term
 // Fast mode: use the upper 15 bits of the integrator (drop the lowest bit) and clamp to a safe 15-bit range
    assign I_term =
        ( !integrator[17] && |integrator[16:15] ) ? 15'h3FFF : 
        (  integrator[17] && ~&integrator[16:15] ) ? 15'h4000 : 
                                                    integrator[15:1];
  end 
  
  else begin
    // Normal mode: use the upper 12 bits of the integrator (drop the lowest 6 bits), then clamp and sign-extend to 15 bits
    logic signed [11:0] I_norm_raw;
    assign I_norm_raw = integrator[17:6];

    assign I_term =
        (!I_norm_raw[11] && |I_norm_raw[10:9])  ? 15'h7FFF : //positive overflow
        ( I_norm_raw[11] && ~&I_norm_raw[10:9]) ? 15'sh8000 : //negative overflow
                                                  {{3{I_norm_raw[11]}}, I_norm_raw};
  end
endgenerate





/* D Term Math */

assign D_term = -{{3{ptch_rt[15]}}, ptch_rt[15:6]};




/*PID Math */

assign P_term_ext = {P_term[14], P_term};
assign I_term_ext = {I_term[14], I_term};
assign D_term_ext = { {3{D_term[12]}}, D_term[12:0] };

assign PID_intermediate = P_term_ext + I_term_ext + D_term_ext;

logic signed [11:0] PID_sat_raw;

// Saturate
assign PID_sat_raw = (!PID_intermediate[15] && |PID_intermediate[14:11]) ? 12'h7FF :
                     (PID_intermediate[15] && ~&PID_intermediate[14:11]) ? 12'h800 :
                      PID_intermediate[11:0];

assign PID_cntrl = PID_sat_raw;



/* SS Timer Logic */

// assign ss_mux = (&long_tmr[26:19]) ? long_tmr : long_tmr + 27'b1;

/* SS Timer Logic */
generate
  if (fast_sim == 1)
    assign ss_mux = (&long_tmr[26:19]) ? long_tmr : long_tmr + 27'd256;
  else
    assign ss_mux = (&long_tmr[26:19]) ? long_tmr : long_tmr + 27'd1;
endgenerate


// sequential timer register for generating the ss timer

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        long_tmr <= 27'b0;
    end
    else if (pwr_up) begin
        long_tmr <= ss_mux;
    end
    else begin
        long_tmr <= 27'b0;
    end
end

// the upper 8 bits of the long timer are the ss timer
assign ss_tmr = long_tmr[26:19];


endmodule
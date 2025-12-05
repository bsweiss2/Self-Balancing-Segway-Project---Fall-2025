module PWM11(
    input logic clk,
    input logic rst_n,
    input logic [10:0] duty,
    output logic PWM1,
    output logic PWM2,
    output logic PWM_synch,
    output logic ovr_I_blank
);

localparam NONOVERLAP = 11'h040;

logic set_PWM1, rst_PWM1, set_PWM2, rst_PWM2;

// 11-bit free-running counter
logic [10:0] cnt;
always_ff @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        cnt <= 11'd0;
    else 
        cnt <= cnt + 11'd1;
end

// combinational logic for set/reset signals
assign set_PWM2 = (cnt >= duty + NONOVERLAP);
assign rst_PWM2 = (&cnt);
assign set_PWM1 = (cnt >= NONOVERLAP);
assign rst_PWM1 = (cnt >= duty);


// PWM2 output register (sequential logic)
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      PWM2 <= 1'b0;
    else if (rst_PWM2)
      PWM2 <= 1'b0;
    else if (set_PWM2)
      PWM2 <= 1'b1;
  end

// PWM1 output register (sequential logic)
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      PWM1 <= 1'b0;
    else if (rst_PWM1)
      PWM1 <= 1'b0;
    else if (set_PWM1)
      PWM1 <= 1'b1;
  end


// combinational logic for PWM synchronization and blanking
  assign PWM_synch = ~|cnt;
  assign ovr_I_blank = ( ((NONOVERLAP < cnt) && (cnt<NONOVERLAP+11'd128)) || ((NONOVERLAP + duty < cnt) && (cnt < NONOVERLAP + duty + 11'd128)) );

endmodule

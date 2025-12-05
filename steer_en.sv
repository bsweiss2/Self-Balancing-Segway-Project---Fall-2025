module steer_en(
    input logic clk,
    input logic rst_n,
    input logic [11:0] lft_ld,
    input logic [11:0] rght_ld,
    output logic en_steer,
    output logic rider_off
);

localparam integer TMR_COUNT_MAX = 8'd134; // 1.34 seconds at 100 Hz clock

parameter fast_sim = 1;
localparam [6:0] inc = fast_sim ? 7'd10 : 7'd1;
// generate 
//     if (fast_sim) begin
//         assign inc = 7'd10; // Fast simulation increment
//     end else begin
//         assign inc = 7'd1;  // Normal increment
//     end
// endgenerate

logic tmr_full;
logic sum_gt_min;
logic sum_lt_min;
logic diff_gt_1_4;
logic diff_gt_15_16;
logic clr_tmr;

steer_en_SM iDUT (
    .clk(clk),
    .rst_n(rst_n),
    .tmr_full(tmr_full),
    .sum_gt_min(sum_gt_min),
    .sum_lt_min(sum_lt_min),
    .diff_gt_1_4(diff_gt_1_4),
    .diff_gt_15_16(diff_gt_15_16),
    .clr_tmr(clr_tmr),
    .en_steer(en_steer),
    .rider_off(rider_off)
);

/////////////////////////////////////////////////////////////////////////////
// 1.34s TIMER
/////////////////////////////////////////////////////////////////////////////
logic [7:0] tmr_cnt;
always_ff @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    tmr_cnt <= 0;
    tmr_full <= 1'b0;
  end else if (clr_tmr || diff_gt_1_4) begin
    tmr_cnt <= 0;
    tmr_full <= 1'b0;
  end else if (tmr_cnt < TMR_COUNT_MAX) begin
    tmr_cnt <= tmr_cnt + inc;
    tmr_full <= 1'b0;
  end else begin
    tmr_full <= 1'b1;
  end 
end

/////////////////////////////////////////////////////////////////////////////
// LEFT AND RIGHT LOAD
/////////////////////////////////////////////////////////////////////////////
logic [12:0] sum;
logic [11:0] diff;

assign sum = lft_ld + rght_ld;
assign diff = (lft_ld > rght_ld) ? (lft_ld - rght_ld) : (rght_ld - lft_ld);

assign diff_gt_1_4 = (diff > (sum >> 2)); // ? 1'b1 : 1'b0;
assign diff_gt_15_16 = (diff > (15 * (sum >> 4))); // ? 1'b1 : 1'b0;

/////////////////////////////////////////////////////////////////////////////
// MIN RIDER WEIGHT PARAMETERS
/////////////////////////////////////////////////////////////////////////////
parameter MIN_RIDER_WT = 12'h200; // Minimum rider weight in arbitrary units
parameter WT_HYSTERESIS = 7'h40; // Hysteresis value in arbitrary units

assign sum_lt_min = (sum < (MIN_RIDER_WT - WT_HYSTERESIS)) ? 1'b1 : 1'b0;
assign sum_gt_min = (sum >= (MIN_RIDER_WT + WT_HYSTERESIS)) ? 1'b1 : 1'b0;

endmodule
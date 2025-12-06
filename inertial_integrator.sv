module inertial_integrator(
    input logic clk,
    input logic rst_n,
    input logic vld,
    input logic signed [15:0] ptch_rt,
    input logic signed [15:0] AZ,
    output logic signed [15:0] ptch
);


logic [26:0] ptch_int;

localparam PTCH_RT_OFFSET = 16'h0050;
localparam AZ_OFFSET = 16'h00A0;




logic signed [15:0] ptch_rt_comp;

logic signed [15:0] AZ_comp;
logic signed [25:0] ptch_acc_product;
logic signed [15:0] ptch_acc;

logic signed [26:0] fusion_ptch_offset;



assign AZ_comp = AZ - AZ_OFFSET;


assign ptch_rt_comp = ptch_rt - PTCH_RT_OFFSET;

assign ptch_acc_product = AZ_comp * $signed(327);

assign ptch_acc = {{3{ptch_acc_product[25]}}, ptch_acc_product[25:13]};

assign fusion_ptch_offset = (ptch_acc > ptch) ? 27'sd1024 : -27'sd1024;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        ptch_int <= 27'h0;
    else if (vld)
        ptch_int <= ptch_int - {{11{ptch_rt_comp[15]}}, ptch_rt_comp} + fusion_ptch_offset;
end

assign ptch = ptch_int[26:11];


endmodule
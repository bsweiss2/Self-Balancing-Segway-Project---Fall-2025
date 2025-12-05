module PB_release (
    input  logic clk,
    input  logic rst_n,     // global reset from rst_synch
    input  logic PB,        // raw push button input
    output logic released   // high for 1 cycle on button release
);

logic ff1;
logic ff2;
logic ff3;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        ff1 <= 1'b1;
    end else begin
        ff1 <= PB;
    end
end


always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        ff2 <= 1'b1;
    end else begin
        ff2 <= ff1;
    end
end

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        ff3 <= 1'b1;
    end else begin
        ff3 <= ff2;
    end
end

assign released = ff2 & ~ff3;

endmodule

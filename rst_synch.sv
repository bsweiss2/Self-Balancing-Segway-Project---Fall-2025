module rst_synch(
    input logic RST_n,
    input logic clk,
    output logic rst_n
);

logic synch1;

always_ff @(negedge clk or negedge RST_n) begin
    if(!RST_n) begin
        synch1 <= 1'b0;
    end else begin
        synch1 <= 1'b1;
    end
end

always_ff @(negedge clk or negedge RST_n) begin
    if(!RST_n) begin
        rst_n <= 1'b0;
    end else begin
        rst_n <= synch1;
    end


end

endmodule

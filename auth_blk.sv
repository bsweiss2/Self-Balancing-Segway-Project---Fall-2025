module auth_blk(
    input logic clk,
    input logic rst_n,
    input logic rider_off,
    input logic RX,
    output logic pwr_up
);

logic [7:0] rx_data;
logic rx_rdy;
logic clr_rx_rdy;


UART_rx iUART_rx (
    .clk(clk),
    .rst_n(rst_n),
    .rx(RX),
    .clr_rdy(clr_rx_rdy),
    .rx_data(rx_data),
    .rdy(rx_rdy)
);


typedef enum logic [1:0] {IDLE, CONNECTED, DISCONNECTED} state_t;

state_t state, nxt_state;

// State register with asynch reset to the segway OFF state
always_ff @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        state <= IDLE;
    else 
        state <= nxt_state;
end

always_comb begin

    //default values
    pwr_up = 1'b0;
    clr_rx_rdy = 1'b0;
    nxt_state = state;

    case (state)
      // SEGWAY_OFF: Wait for ASCII 'G' (0x47) to start
      // On 'G' consume the byte and move to SEGWAY_ON
        IDLE: begin
            pwr_up = 1'b0;
            if(rx_rdy && rx_data[7:0] == 8'h47) begin
                pwr_up = 1'b1;
                clr_rx_rdy = 1'b1;
                nxt_state = CONNECTED;
            end
        end

       // CONNECTED: Rider must be on and we must see 'S' (0x53) to enable power.
       // if rider leaves at any time go to the OFF state
        CONNECTED: begin
            pwr_up = 1'b1;

            if(rider_off && rx_rdy && (rx_data[7:0] == 8'h53)) begin
                nxt_state = IDLE;
            end else if (rx_rdy && (rx_data[7:0] == 8'h53) && !rider_off) begin
                clr_rx_rdy = 1'b1;
                nxt_state = DISCONNECTED;
            end
        end

      // DISCONNECTED: Power is enabled and we stay here while rider is on
      // If rider leaves, transition back to OFF 
        DISCONNECTED: begin
            pwr_up = 1'b1;
            if(rider_off)
                nxt_state = IDLE;
        end

     // default in case we end up in an invalid state
        default: nxt_state = IDLE;
    endcase
end

endmodule
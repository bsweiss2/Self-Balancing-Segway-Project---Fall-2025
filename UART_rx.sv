module UART_rx(
    input logic clk,
    input logic rst_n, //active low reset
    input logic rx, //initiates transmission
    input logic clr_rdy,
    output logic [7:0] rx_data, //byte to transmit
    output logic rdy //asserted when byte is done transmitting
);

typedef enum logic [1:0] {IDLE, RECEIVE} state_t;

state_t state, next_state;

logic start, receiving, set_rdy;
logic [3:0] bit_cnt;
logic [12:0] baud_cnt;
logic shift;

logic rx_sync_0, rx_sync_1;
logic rx_sync_1_prev;
logic [9:0] rx_shift_reg;

// Used to detect a falling edge (start bit) on the RX line.
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rx_sync_1_prev <= 1'b1;
    end else begin
        rx_sync_1_prev <= rx_sync_1;
    end
end

always_comb begin
    next_state = state;
    start = 1'b0;
    receiving = 1'b0;
    set_rdy = 1'b0;

    case(state)
    IDLE: begin
        // Only start receiving on a falling edge (1 -> 0) of rx_sync_1
        if (rx_sync_1_prev == 1'b1 && rx_sync_1 == 1'b0) begin
            next_state = RECEIVE;
            start = 1'b1;
        end
    end

        RECEIVE: begin
            if (bit_cnt < 4'd10) begin 
                receiving = 1'b1;
                next_state = RECEIVE;
            end 
            else if(bit_cnt == 4'd10) begin
                next_state = IDLE;
                set_rdy = 1'b1;
            end
        end
    
        default: begin
            next_state = IDLE;
        end

    endcase
end


// state register 
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state <= IDLE;
    end else begin
        state <= next_state;
    end
end


/* Bit_Cnt*/

always_ff @(posedge clk) begin
    if (start) begin
        bit_cnt <= 4'd0;
    end else if (shift) begin
        bit_cnt <= bit_cnt + 1'b1;
    end
end

/* Baud_Cnt */

always_ff @(posedge clk) begin
    if (start)
       baud_cnt <= 13'd7812;       
    else if (receiving) begin
        if (baud_cnt == 13'd0)
            baud_cnt <= 13'd5208;   
        else
            baud_cnt <= baud_cnt - 1'b1;
    end
end

assign shift = (baud_cnt == 13'd0);

// First flop of double-flop synchronizer 
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rx_sync_0 <= 1'b1;
    end else begin
        rx_sync_0 <= rx;
    end
end

// Second flop of double-flop synchronizer 
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rx_sync_1 <= 1'b1;
    end else begin
        rx_sync_1 <= rx_sync_0;
    end
end

/* rx_shift_reg */
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rx_shift_reg <= 10'b1111111111; // idle high
    end else if (start) begin
        // initialize shifting when start bit detected
        rx_shift_reg <= 10'b0000000000;
    end else if (shift) begin
        // shift in new bit from RX line
        rx_shift_reg <= {rx_sync_1, rx_shift_reg[9:1]};

    end
end

assign rx_data = rx_shift_reg[7:0];


// set reset flop 

//if set_rdy or clr_rdy occur, oring these values is a synchronous clear

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rdy <= 1'b0;
    end else if (set_rdy) begin
        rdy <= 1'b1;
    end else if(clr_rdy | start) begin
        rdy <= 1'b0;
    end
end

endmodule

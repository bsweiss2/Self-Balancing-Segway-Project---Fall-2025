module UART_tx(
    input logic clk,
    input logic rst_n, //active low reset
    input logic trmt, //initiates transmission
    input logic [7:0] tx_data, //byte to transmit
    output logic TX, //serial data output
    output logic tx_done //asserted when byte is done transmitting
);


typedef enum logic [1:0] {IDLE, TRANSMIT} state_t;

state_t state, next_state;

 logic load;            // tells shift register to load new frame
  logic transmitting;    // true while bits are being shifted out
  logic set_done;        // pulses when transmission finishes
  logic [3:0] bit_cnt;   // counts bits (0–9)
  logic [12:0] baud_cnt; // counts clocks up to 5208
  logic shift;           // 1-cycle pulse each baud
  logic [9:0] tx_shift_reg; // holds start/data/stop bits

 
always_comb begin
    next_state = IDLE;
    load = 0;
    transmitting = 0;
    set_done = 0; 

    case(state)
        IDLE: begin
            if (trmt) begin
                next_state = TRANSMIT;
                load = 1;
            end
        end

        TRANSMIT: begin
            if (bit_cnt < 10) begin 
                transmitting = 1;
                next_state = TRANSMIT;

            end 
            else if(bit_cnt == 10) begin
                next_state = IDLE;
                set_done = 1;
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
    if (load) begin
        bit_cnt <= 4'd0;
    end else if (shift) begin
        bit_cnt <= bit_cnt + 1'b1;
    end
end

/* Baud_Cnt */

always_ff @(posedge clk) begin
    if (load | shift)
        baud_cnt <= 13'd0;
    else if (transmitting)
        baud_cnt <= baud_cnt + 1'b1;
end

assign shift = (baud_cnt == 13'd5208);


/* Tx_shift_reg */
always_ff @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        tx_shift_reg <= 10'b1111111111; //idle state
    end else if (load) begin
        tx_shift_reg <= {tx_data, 1'b0};
    end else if (shift) begin
        tx_shift_reg <= {1'b1, tx_shift_reg[9:1]}; //shift right, fill with 1s
    end
end

assign TX = tx_shift_reg[0];


// set reset flop 
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        tx_done <= 1'b0;
    end else if (set_done) begin
        tx_done <= 1'b1;
    end else if(load) begin
        tx_done <= 1'b0;
    end
end

endmodule

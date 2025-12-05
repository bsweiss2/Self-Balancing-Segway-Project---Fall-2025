module A2D_Intf(
    input logic clk,
    input logic rst_n,
    input logic nxt,
    output logic [11:0] lft_ld,
    output logic [11:0] rght_ld,
    output logic [11:0] steer_pot,
    output logic [11:0] batt,
    output logic SS_n,
    output logic SCLK,
    output logic MOSI,
    input  logic MISO
);

// SPI control signals
logic wrt, update, done;
logic [15:0] wt_data, rd_data;

SPI_mnrch i_spy (
    .clk(clk),
    .rst_n(rst_n),
    .SS_n(SS_n),
    .SCLK(SCLK),
    .MOSI(MOSI),
    .MISO(MISO),
    .wrt(wrt),
    .wt_data(wt_data),
    .done(done),
    .rd_data(rd_data)
);


// RR counter
logic [1:0] rr_count;

/* FSM */
typedef enum logic [1:0] {
    IDLE,
    SPI1,
    DEADTIME,
    SPI2
} state_t;

state_t current_state, next_state;

/* Decode the result of the RR Counter for enable logic */
logic [2:0] channel_num;

always_comb begin
    case (rr_count)
        2'b00: channel_num = 3'd0; // Left load cell
        2'b01: channel_num = 3'd4; // Right load cell
        2'b10: channel_num = 3'd5; // Steering pot
        2'b11: channel_num = 3'd6; // Battery voltage
        default: channel_num = 3'd0;
    endcase
end

always_comb begin
    case (current_state)
        IDLE: wt_data = {2'b00, channel_num, 11'h000};
        SPI1: wt_data = {2'b00, channel_num, 11'h000};
        SPI2: wt_data = 16'hFFFF;
        default: wt_data = 16'h0000;
    endcase
end

// Result registers and RR counter update
logic [11:0] lft_ld_reg, rght_ld_reg, steer_pot_reg, batt_reg;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rr_count <= 2'b00;
        lft_ld_reg <= 12'h000;
        rght_ld_reg <= 12'h000;
        steer_pot_reg <= 12'h000;
        batt_reg <= 12'h000;
    end else if (update) begin
        case (rr_count)
            2'b00: lft_ld_reg <= rd_data[11:0];
            2'b01: rght_ld_reg <= rd_data[11:0];
            2'b10: steer_pot_reg <= rd_data[11:0];
            2'b11: batt_reg <= rd_data[11:0];
        endcase
        rr_count <= rr_count + 2'b01;
    end
end

assign lft_ld = lft_ld_reg;
assign rght_ld = rght_ld_reg;
assign steer_pot = steer_pot_reg;
assign batt = batt_reg;


/* FSM */

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        current_state <= IDLE;
    end else begin
        current_state <= next_state;
    end
end

always_comb begin
    //default the output values
    update = 1'b0;
    wrt = 1'b0;
    next_state = current_state;

    case (current_state)
        IDLE: begin
            if (nxt) begin
                next_state = SPI1;
                wrt = 1'b1;
            end
        end
        SPI1: begin
            // wrt = 1'b1;
            if (done) begin
                next_state = DEADTIME;
            end
        end
        DEADTIME: begin
            next_state = SPI2;
            wrt = 1'b1;
        end
        SPI2: begin
            if (done) begin
                update = 1'b1;
                next_state = IDLE;
            end
        end
        default: next_state = IDLE;
    endcase
end







endmodule

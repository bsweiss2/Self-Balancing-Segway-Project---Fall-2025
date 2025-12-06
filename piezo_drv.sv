module piezo_drv(
    input logic clk, 
    input logic rst_n,
    input logic en_steer,
    input logic too_fast,
    input logic batt_low,
    output logic piezo, 
    output logic piezo_n
);

parameter fast_sim = 1;
parameter CLK_FREQ = 50000000; // 50MHz
parameter THREE_SEC_COUNT = 150000000 - 1; //(CLK_FREQ * 3);///64; // three seconds at 50MHz

logic [6:0] inc;
// assign inc = 7'd64; 

logic [15:0] period;
logic [15:0] half_period;
logic note_over;
logic sec3expired;

// create an amount to increment timers by using generate if
// in fast simulation mode, increment by 64 to speed up timing
// otherwise increment by 1
generate
    if (fast_sim == 1) begin
        assign inc = 7'd64;
    end else begin
        assign inc = 7'd1;
    end
endgenerate

////////////////////////////////////////////////////////////////////////
// DURATION TIMER
////////////////////////////////////////////////////////////////////////
// count to durations that are at most 2^25 clock cycles
// at 50MHz, this is 0.67 seconds
logic [24:0] dur_tmr;
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        dur_tmr <= 25'd0;
    end else if (note_over) begin
        dur_tmr <= 25'd0;
    end else begin
        dur_tmr <= dur_tmr + inc;
    end 
end

////////////////////////////////////////////////////////////////////////
// REPEAT TIMER
////////////////////////////////////////////////////////////////////////
// capable of timing out three seconds at 50MHz
// asserts en_steer every three seconds 
// if fast_sim, truncate, only look at upper bits
logic [27:0] rep_tmr;
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rep_tmr <= 28'd0;
    end else if (rep_tmr >= (THREE_SEC_COUNT - 1)) begin // 3 seconds at 50MHz
        rep_tmr <= 28'd0;
    end else begin
        rep_tmr <= rep_tmr + inc;
    end
end
assign sec3expired = (rep_tmr >= (THREE_SEC_COUNT - 1)) ? 1'b1 : 1'b0;  

////////////////////////////////////////////////////////////////////////
// PERIOD TIMER
////////////////////////////////////////////////////////////////////////
// establishes note frequency(period) 
// when timer hits the period established by the state machine, it resets
logic [15:0] per_tmr;
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        per_tmr <= 16'd0;
    end else if (note_over | (per_tmr >= period)) begin
        per_tmr <= 16'd0;
    end else begin
        per_tmr <= per_tmr + inc;
    end
end
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        piezo <= 1'b0;
        piezo_n <= 1'b1;
    end else if (per_tmr == half_period) begin  // when tmr reaches half of period
        piezo <= ~piezo;  // toggle piezo output
        piezo_n <= ~piezo_n;  // toggle piezo_n output
    end
end 

////////////////////////////////////////////////////////////////////////
// piezo state machine
////////////////////////////////////////////////////////////////////////
typedef enum logic [2:0] {
    IDLE,
    G6,
    C7,
    E7a,
    G7a,
    E7b,
    G7b
} state_t;
state_t state, next_state;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state <= IDLE;
    end else begin
        state <= next_state;
    end
end

always_comb begin
    note_over = 1'b0;
    period = 16'dx;
    half_period = 16'dx;
    next_state = state;

    case (state)
        IDLE: begin
            note_over = 1'b1;
            if (too_fast) begin
                next_state = G6;
            end else if (sec3expired) begin
                if (batt_low) begin
                    next_state = G7b;
                end else if (en_steer) begin
                    next_state = G6;
                end
            end
        end
        G6: begin
            // set period for G6 note
            // 50MHz / 1568 Hz = 32000
            period = 16'd32000;
            half_period = 16'd16000;

            // duration is 2^23 clocks = 8388608
            if (dur_tmr >= 25'd8388608) begin // 2^23 clocks
                note_over = 1'b1;
                if (too_fast) begin
                    next_state = C7;
                end else if (batt_low) begin
                    next_state = IDLE;
                end else begin
                    next_state = C7;
                end
            end
        end
        C7: begin
            // set period for C7 note
            // 50MHz / 2093 Hz = 23889
            period = 16'd24000;
            half_period = 16'd12000;

            if (dur_tmr >= 25'd8388608) begin // 2^23 clocks
                note_over = 1'b1;
                if (too_fast) begin
                    next_state = E7a;
                end else if (batt_low) begin
                    next_state = G6;
                end else begin
                    next_state = E7a;
                end
            end
        end
        E7a: begin
            // set period for E7 note
            // 50MHz / 2637 Hz = 18960
            period = 16'd19000;
            half_period = 16'd9500;

            if (dur_tmr >= 25'd8388608) begin // 2^23 clocks
		        note_over = 1'b1;
                if (too_fast) begin
                    next_state = G6;
                end else if (batt_low) begin
                    next_state = C7;
                end else begin
                    next_state = G7a;
                end
            end
        end
        G7a: begin
            // set period for G7 note
            // 50MHz / 3136 Hz = 15943
            period = 16'd16000;
            half_period = 16'd8000;

            if (dur_tmr >= 25'd12582912) begin // 2^23 + 2^22 clocks
		        note_over = 1'b1;
                if (batt_low) begin
                    next_state = E7a;
                end else begin
                    next_state = E7b;
                end
            end
        end
        E7b: begin
            // set period for E7 note
            // 50MHz / 2637 Hz = 18960
            period = 16'd19000;
            half_period = 16'd9500;

            if (dur_tmr >= 25'd4194304) begin // 2^22 clocks
		        note_over = 1'b1;
                if (batt_low) begin
                    next_state = G7a;
                end else begin
                    next_state = G7b;
                end
            end
        end
        G7b: begin
            // set period for G7 note
            // 50MHz / 3136 Hz = 15943
            period = 16'd16000;
            half_period = 16'd8000;

            if (dur_tmr >= 25'h1ffffc0) begin // 2^25 clocks
		        note_over = 1'b1;
                if (batt_low) begin
                    next_state = E7b;
                end else begin
                    next_state = IDLE;
                end
            end
        end
    endcase
end

endmodule
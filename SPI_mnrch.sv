
module SPI_mnrch (
    input  logic clk,       
    input  logic rst_n,     
    output logic SS_n,      
    output logic SCLK,      
    output logic MOSI,      
    input  logic MISO,     
    input  logic wrt,      
    input  logic [15:0] wt_data,  
    output logic done,     
    output logic [15:0] rd_data   
);


    typedef enum logic [1:0] { IDLE, FRONT_PORCH, WORKHORSE, BACK_PORCH } state_t;
    state_t state, nxt_state;


    logic ld_SCLK;
    logic init;
    logic shft;
    logic shft_im;
    logic smpl_im;
    logic smpl;
    logic set_done;

    logic [3:0] SCLK_div;
    logic [3:0] bit_cntr;
    logic done15;
    logic MISO_smpl;
    logic [15:0] shft_reg;

// SCLK generation: divide clk by 16, idle high
    always_ff @(posedge clk or negedge rst_n) begin
        if (ld_SCLK)
            SCLK_div <= 4'b1011;      // reload/high
        else
            SCLK_div <= SCLK_div + 1;
    end

    assign SCLK = SCLK_div[3];

    assign smpl_im = (SCLK_div == 4'b0111); // just before sclk rising edge
    assign shft_im = (SCLK_div == 4'b1111); // just before sclk falling edge

// Bit counter: reset at init and increment when we shift a bit
    always_ff @(posedge clk or negedge rst_n) begin
        if (init)
            bit_cntr <= 4'b0000;
        else if (shft)
            bit_cntr <= bit_cntr + 1;
    end

    assign done15 = &bit_cntr; // all ones → 15

  
    // Sample MISO on SCLK rising edge (smpl pulse)
  
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            MISO_smpl <= 1'b0;
        else if (smpl)
            MISO_smpl <= MISO;
    end


    // 16-bit shift register. On each shift, drive next MOSI bit and capture sampled MISO into LSB

    always_ff @(posedge clk or negedge rst_n) begin
         if (init)
            shft_reg <= wt_data;
        else if (shft)
            shft_reg <= { shft_reg[14:0], MISO_smpl };
    
    end

    assign MOSI = shft_reg[15];
    assign rd_data = shft_reg;

  
    // State register

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= IDLE;
        else
            state <= nxt_state;
    end



// SS_n control: low during active transfer, high otherwise
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        SS_n <= 1'b1;        
    end else if (init) begin
        SS_n <= 1'b0;        
    end else if (set_done) begin
        SS_n <= 1'b1;        
    end
    // else hold previous SS_n
end

// done flag: goes high at end of transfer, stays high until next init
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        done <= 1'b0;
    end else if (init) begin
        done <= 1'b0;        
    end else if (set_done) begin
        done <= 1'b1;        
    end
    // else hold previous done
end


    always_comb begin
        //default outputs of FSM

        shft = 1'b0;
        smpl = 1'b0;
        ld_SCLK = 1'b0;
        init = 1'b0;
        set_done = 1'b0;
        nxt_state = state;

        case (state)
            // IDLE: wait for wrt, reload divider so SCLK is idle-high, then start
            IDLE: begin
                ld_SCLK = 1'b1;
                if(wrt) begin
                    init = 1'b1;
                    nxt_state = FRONT_PORCH;
                end
            end

            // FRONT_PORCH: consume first falling edge to align phase before shifting
            FRONT_PORCH: begin
                if(shft_im) begin
                    nxt_state = WORKHORSE;
                end
            end

            // WORKHORSE: the main transfer. shift on falling edges, sample on rising edges
            WORKHORSE: begin
                if (shft_im) begin
                    shft = 1'b1;
                end
                if (smpl_im) begin
                    smpl = 1'b1;
                end
                if (done15) begin
                    nxt_state = BACK_PORCH;
                end
            end

           // BACK_PORCH: last sample, reload divider so SCLK holds idle-high, assert done, go to IDLE
            BACK_PORCH: begin
                if (smpl_im) begin
                    smpl = 1'b1;
                end
                if(shft_im) begin
                    shft = 1'b1;
                    ld_SCLK = 1'b1;
                    set_done = 1'b1;
                    nxt_state = IDLE;
                end
            end

        endcase
    end


endmodule

package tb_tasks;

    // ============================================================
    // step_on()
    // ============================================================
    task automatic step_on(
        ref logic [11:0] ld_cell_lft,
        ref logic [11:0] ld_cell_rght
    );
    begin
        ld_cell_lft  = 12'h400;
        ld_cell_rght = 12'h400;
    end
    endtask


    // ============================================================
    // apply_rider_lean()
    // ============================================================
    task automatic apply_rider_lean(
        ref  logic clk,
        input  signed [15:0] lean_value,
		ref logic signed [15:0] rider_lean
    );
    begin
        repeat (350000) @(posedge clk);
        rider_lean = lean_value;

        repeat (1000000) @(posedge clk);
        rider_lean = 16'sh0000;

        repeat (1000000) @(posedge clk);
    end
    endtask

endpackage : tb_tasks

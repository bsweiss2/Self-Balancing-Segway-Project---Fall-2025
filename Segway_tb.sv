module Segway_tb();
			
//// Interconnects to DUT/support defined as type wire /////
wire SS_n,SCLK,MOSI,MISO,INT;				// to inertial sensor
wire A2D_SS_n,A2D_SCLK,A2D_MOSI,A2D_MISO;	// to A2D converter
wire RX_TX;
wire PWM1_rght, PWM2_rght, PWM1_lft, PWM2_lft;
wire piezo,piezo_n;
wire cmd_sent;
wire rst_n;					// synchronized global reset

////// Stimulus is declared as type reg ///////
reg clk, RST_n;
reg [7:0] cmd;				// command host is sending to DUT
reg send_cmd;				// asserted to initiate sending of command
reg signed [15:0] rider_lean;
reg [11:0] ld_cell_lft, ld_cell_rght,steerPot,batt;	// A2D values
reg OVR_I_lft, OVR_I_rght;

///// Internal registers for testing purposes??? /////////
reg fast_sim;

////////////////////////////////////////////////////////////////
// Instantiate Physical Model of Segway with Inertial sensor //
//////////////////////////////////////////////////////////////	
SegwayModel iPHYS(.clk(clk),.RST_n(RST_n),.SS_n(SS_n),.SCLK(SCLK),
                  .MISO(MISO),.MOSI(MOSI),.INT(INT),.PWM1_lft(PWM1_lft),
				  .PWM2_lft(PWM2_lft),.PWM1_rght(PWM1_rght),
				  .PWM2_rght(PWM2_rght),.rider_lean(rider_lean));				  

/////////////////////////////////////////////////////////
// Instantiate Model of A2D for load cell and battery //
///////////////////////////////////////////////////////
ADC128S_FC iA2D(.clk(clk),.rst_n(RST_n),.SS_n(A2D_SS_n),.SCLK(A2D_SCLK),
             .MISO(A2D_MISO),.MOSI(A2D_MOSI),.ld_cell_lft(ld_cell_lft),.ld_cell_rght(ld_cell_rght),
			 .steerPot(steerPot),.batt(batt));			
	 
////// Instantiate DUT ////////
Segway iDUT(.clk(clk),.RST_n(RST_n),.INERT_SS_n(SS_n),.INERT_MOSI(MOSI),
            .INERT_SCLK(SCLK),.INERT_MISO(MISO),.INERT_INT(INT),.A2D_SS_n(A2D_SS_n),
			.A2D_MOSI(A2D_MOSI),.A2D_SCLK(A2D_SCLK),.A2D_MISO(A2D_MISO),
			.PWM1_lft(PWM1_lft),.PWM2_lft(PWM2_lft),.PWM1_rght(PWM1_rght),
			.PWM2_rght(PWM2_rght),.OVR_I_lft(OVR_I_lft),.OVR_I_rght(OVR_I_rght),
			.piezo_n(piezo_n),.piezo(piezo),.RX(RX_TX));

//// Instantiate UART_tx (mimics command from BLE module) //////
UART_tx iTX(.clk(clk),.rst_n(RST_n),.TX(RX_TX),.trmt(send_cmd),.tx_data(cmd),.tx_done(cmd_sent));

/////////////////////////////////////
// Instantiate reset synchronizer //
///////////////////////////////////
rst_synch iRST(.clk(clk),.RST_n(RST_n),.rst_n(rst_n));

initial begin

  // ============================================================
// Initialize Signals
// ============================================================
initialize();


// ============================================================
// TEST 1 — Basic G Command → Segway Should Power Up
// ============================================================
send_byte(8'h47);         // send 'G'
@(negedge clk);
@(negedge clk);
repeat (20) @(posedge clk);

repeat (200000) @(posedge clk);

if (iDUT.pwr_up !== 1)
    $display("TEST 1 FAILED: pwr_up not asserted after G sent");
else
    $display("TEST 1 PASSED: pwr_up correctly asserted after G sent");


// ============================================================
// TEST 2 — Rider Steps On + Lean Forward (waveform-only behavior)
// ============================================================
step_on();
repeat (5000) @(posedge clk);

// Expect theta_platform to move then converge back to 0
apply_rider_lean(16'sh0FFF);   // forward lean pulse

// Expect theta_platform to move then converge back to 0 in the opposite formation of above
repeat (500000) @(posedge clk);
apply_rider_lean(16'shF000);   // backward lean pulse



// ============================================================
// TEST 3 — Battery Low Piezo Test
// ============================================================
$display("\n------------ TEST 3: Battery Low Piezo Test ------------");

step_on();
batt = 12'h100;    // force low battery
$display("Battery dropped to low level.");

repeat (200000) @(posedge clk);

if (iDUT.batt_low !== 1)
    $display("TEST 3 FAILED: batt_low never asserted inside DUT.");
else
    $display("TEST 3 PASSED: batt_low correctly asserted inside DUT.");


// Restore battery before next test
batt = 12'hFFF;
repeat (300000) @(posedge clk);

if (iDUT.batt_low !== 0)
    $display("WARNING: batt_low did not clear before too_fast test");


// ============================================================
// TEST 7 — Too-Fast Limit Check
// ============================================================
$display("\n------------ TEST 7: Too-Fast Limit Test ------------");

force iDUT.iBAL.iSegwayMath.lft_spd  = 12'd1800;
force iDUT.iBAL.iSegwayMath.rght_spd = 12'd1800;

repeat (5000) @(posedge clk);

if (iDUT.too_fast !== 1)
    $display("TEST 7 FAILED: too_fast did not assert");
else
    $display("TEST 7 PASSED: too_fast asserted");

release iDUT.iBAL.iSegwayMath.lft_spd;
release iDUT.iBAL.iSegwayMath.rght_spd;

repeat (5000) @(posedge clk);

// ============================================================
// TEST 8 — Steering Behavior Test (OMEGA) — ZERO MEMORY VERSION
// ============================================================
$display("\n------------ TEST 8: Steering Behavior Test (OMEGA) ------------");

// Provide forward motion
rider_lean = 16'sh0400;
repeat (200000) @(posedge clk);

step_on();
wait (iDUT.iSTR.en_steer);
$display("Steering enabled.");


// // -------- CENTER --------
wait(iDUT.iA2D.rr_count == 2'b10);
steerPot = 12'h000;
iPHYS.omega_lft  = 0;
iPHYS.omega_rght = 0;

// -------- FULL RIGHT --------
wait(iDUT.iA2D.rr_count == 2'b10);
steerPot = 12'hFFF;
repeat (100000) @(posedge clk);

$display("RIGHT: omega_lft=%0d  omega_rght=%0d",
         iPHYS.omega_lft, iPHYS.omega_rght);

// Expected physics (NO STORED VALUES):
//   left wheel should be MORE POSITIVE than right wheel
//   right wheel should be LESS POSITIVE (or more negative)
if (iPHYS.omega_lft > iPHYS.omega_rght)
    $display("RIGHT OK");
else
    $display("RIGHT FAILED");


// -------- FULL LEFT --------
wait(iDUT.iA2D.rr_count == 2'b10);
steerPot = 12'h800;
repeat (120000) @(posedge clk);

$display("LEFT: omega_lft=%0d  omega_rght=%0d",
         iPHYS.omega_lft, iPHYS.omega_rght);

// Expected physics (NO STORED VALUES):
//   steering direction produces SAME ordering:
//   left > right
if (iPHYS.omega_lft > iPHYS.omega_rght)
    $display("LEFT OK");
else
    $display("LEFT FAILED");

$display("------------ END TEST 8 -------------------------------");


// ============================================================
// TEST 9— Step-Off Should NOT Power Down
// ============================================================
step_off_test();
repeat (5000) @(posedge clk);

if (iDUT.pwr_up === 1)
    $display("STEP-OFF TEST PASSED: pwr_up stayed asserted without S");
else
    $display("STEP-OFF TEST FAILED: pwr_up deasserted WITHOUT S");


// ============================================================
// TEST 10 — Step-Off + 'S' Command SHOULD Power Down
// ============================================================
send_byte(8'h53);   // send 'S'
repeat (5000) @(posedge clk);

if (iDUT.pwr_up === 0)
    $display("STEP-OFF + S TEST PASSED: pwr_up deasserted");
else
    $display("STEP-OFF + S TEST FAILED: pwr_up stayed asserted");


// ============================================================
// END TESTBENCH
// ============================================================
$stop();
end


always
  #10 clk = ~clk;

task initialize();
begin
  fast_sim = 1;
  clk = 0;
  RST_n = 1;
  send_cmd = 0;
  cmd = 8'h00;
  rider_lean = 16'h0000;
  ld_cell_lft = 12'h000;
  ld_cell_rght = 12'h000;
  steerPot = 12'h000;
  batt = 12'hFFF;			// full battery
  OVR_I_lft = 0;
  OVR_I_rght = 0;
  repeat (5) @(posedge clk);
  RST_n = 0;				// assert reset
  repeat (5) @(posedge clk);
  RST_n = 1;				// deassert reset
  repeat (20) @(posedge clk);
end
endtask

task send_byte(input [7:0] b);
begin
    cmd = b;
    send_cmd = 1;
    repeat (2) @(negedge clk);
    send_cmd = 0;
	wait(cmd_sent == 1);
	repeat (2) @(negedge clk);
end
endtask

task step_on();
begin
	ld_cell_lft = 12'h400;
	ld_cell_rght = 12'h400;
end
endtask

task step_off();
begin
	ld_cell_lft = 12'd0;
	ld_cell_rght = 12'd0;
end
endtask

task apply_rider_lean(input signed [15:0] lean_value);
begin
	repeat (350000) @(posedge clk);
	rider_lean = lean_value;
	repeat (1000000) @(posedge clk);
	rider_lean = 16'sh0000;
	repeat (1000000) @(posedge clk);
end
endtask

/* OPERATIONAL TESTS */
task step_on_test();
begin
	ld_cell_lft = 12'd400;
	ld_cell_rght = 12'd400;
	repeat (5000) @(posedge clk);
	ld_cell_lft = 12'd0;
	ld_cell_rght = 12'd0;
	repeat (5000) @(posedge clk);
	// PWM_lft or PWM_rght start toggling
	// Theta begins updating
end
endtask

// task wt_near_threshold_test();
// begin
// 	// ensure sum_gt_min and sum_lt_min work with small fluctuations
// 	ld_cell_lft = MIN_RIDER_WT - WT_HYSTERESIS;
// 	ld_cell_rght = 10'd0;
// 	repeat (5000) @(posedge clk);  // check steering doesn't enable
// 	ld_cell_lft = MIN_RIDER_WT + WT_HYSTERESIS;
// 	repeat (5000) @(posedge clk);
// end
// endtask

task step_off_test();
begin
	ld_cell_lft = 12'd300;
	ld_cell_rght = 12'd300;
	repeat (5000) @(posedge clk);
	ld_cell_lft = 12'd0;
	// segway stays on
	repeat (5000) @(posedge clk);
	ld_cell_rght = 12'd0;
	// PWM shuts off
	// Motors go idle
	// State = STOP or OFF
	repeat (5000) @(posedge clk);
end
endtask

task batt_low_test();
begin
	repeat (5000) @(posedge clk);
	batt = 12'h700;			// below threshold
	wait ((iDUT.iBUZZ.sec3expired === 1) || (iDUT.iBUZZ.rep_tmr === 28'h8f0d17f));
	repeat (300000) @(posedge clk);
	// piezo goes on
	batt = 12'hFFF;			// back to normal
	repeat (5000) @(posedge clk);
	// piezo goes off
end
endtask

task too_fast_test();
begin
	apply_rider_lean(16'sh7FFF); // lean forward hard for 5000 clk cycles
	// piezo goes on
	repeat (5000) @(posedge clk);
	apply_rider_lean(16'sh0000); // back to upright
	// piezo goes off
	repeat (5000) @(posedge clk);
end
endtask

/* BALANCE TESTS */
task pwr_up_test();
begin
	// set pwr_up = 0
	send_byte(8'h00);		// command to power down
	repeat (5000) @(posedge clk);
	// set pwr_up = 1
	send_byte(8'h01);		// command to power up
	repeat (5000) @(posedge clk);
	// see that theta_platform starts updating
end
endtask

task PID_scaling_test();
begin
	// set different PID scaling values via commands
	send_byte(8'h10);		// command to set scaling to 1x
	repeat (5000) @(posedge clk);
	send_byte(8'h20);		// command to set scaling to 2x
	repeat (5000) @(posedge clk);
	send_byte(8'h40);		// command to set scaling to 4x
	repeat (5000) @(posedge clk);
	// see that theta_platform corrects at different rates
end
endtask

// task theta_response_test();
// begin
// 	// check that lft_spd and rght_spd respond to rider_lean changes
// 	apply_rider_lean(16'sh0AAA, 5000); // lean forward 
// 	repeat (5000) @(posedge clk);
// 	apply_rider_lean(16'shF556, 5000); // lean backward for 5000 clk cycles
// 	repeat (5000) @(posedge clk);
// 	// see that theta_platform responds accordingly
// end
// endtask

task omega_test();
begin
	wait(iDUT.iA2D.rr_count == 2'b10);
	steerPot = 12'h000;		// center
	repeat (50000) @(posedge clk);

	wait(iDUT.iA2D.rr_count == 2'b10);
	steerPot = 12'hFFF;		// full right
	repeat (50000) @(posedge clk);

	wait(iDUT.iA2D.rr_count == 2'b10);
	steerPot = 12'h000;		// center
	repeat (50000) @(posedge clk);

	wait(iDUT.iA2D.rr_count == 2'b10);
	steerPot = 12'h800;		// full left
	repeat (50000) @(posedge clk);

	wait(iDUT.iA2D.rr_count == 2'b10);
	steerPot = 12'h000;		// center
	repeat (50000) @(posedge clk);
	// see that omega_lft and omega_rght change accordingly
end
endtask

/* 
 * operational:
 * step_on
 * no step_off until rider_off
 * batt_low -> piezo goes off 
 * too_fast -> piezo goes off
 *
 * balance
 * pwr_up
 * ptch changes 
 * theta_platform changes and rights itself
 *
 * steering
 * en_steer changes
 * omega_lft and omega_rght change are differentiated
 * steer_pot changes
 */

endmodule	

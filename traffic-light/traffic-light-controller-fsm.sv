// Traffic Control Finite-State-Machine

module traffic_light_system( 
  input clk,
  input reset,
  input advance,
  output reg [1:0] q
);
  // Controller Logic
  
  always @(posedge clk) begin
    if (reset) begin
      q <= 2'b00;
    end
	else begin 
      q[1] <= (~q[1] & q[0] & advance) 
      		| (q[1] & ~q[0] & ~advance);
      q[0] <= ~q[1] & (q[0] ^ advance);
    end
  end
endmodule

module counter(
  input clk,
  input reset,
  output advance
);
  reg [2:0] count;
  
  assign advance = (count == 3'd4);
  
  always @(posedge clk) begin
    if (reset) begin
      count <= 3'd0;
    end
    else begin
      if (count == 3'd4) begin
      	count <= 3'd0;
      end
      else begin
        count <= count + 3'd1;
      end
    end
  end
        
endmodule

module traffic_light_top (
  input clk,
  input reset,
  output [1:0] q
);
  
  // Wirte connecting the two circuits.
  wire advance_wire;
  
  // Create one counter
  counter timer (
    .clk(clk),
    .reset(reset),
    .advance(advance_wire)
  );
  
  // Create one traffic-light controller.
  traffic_light_system controller (
    .clk(clk),
    .reset(reset),
    .advance(advance_wire),
    .q(q)
  );
  
endmodule

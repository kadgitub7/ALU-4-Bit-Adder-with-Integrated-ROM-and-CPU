// This is the module(function) for the ROM: Program Memory
module rom (
  input  [3:0] addr,
  output [7:0] data
);
  reg [7:0] memory [0:15];

  initial begin
    // Format: [7:4] = opcode, [3:2] = dest reg, [1:0] = src reg or imm (simplified)
    // The program that we are simpulating here is  -> a=3 then b=a+2 then if b>4 then b=0;
    memory[0] = 8'b0001_00_11; // LOADI R0, 3   (a=3)
    memory[1] = 8'b0001_01_10; // LOADI R1, 2   (temp=2)
    memory[2] = 8'b0010_01_00; // ADD R1,R0     (b=a+2)
    memory[3] = 8'b0110_01_10; // GT R1,2       (if b>4 set flag)
    memory[4] = 8'b1000_01_00; // BEQZ R1,0     (if false skip)
    memory[5] = 8'b0001_01_00; // LOADI R1,0    (b=0 if taken)
  end

  assign data = memory[addr];
endmodule

// This is the module where we are able to store the values - Register File (4x4-bit registers)
module regfile (
  input clk,
  input we,
  input [1:0] raddr1,
  input [1:0] raddr2,
  input [1:0] waddr,
  input [3:0] wdata,
  output [3:0] rdata1,
  output [3:0] rdata2
);
  reg [3:0] regs [0:3];
  assign rdata1 = regs[raddr1];
  assign rdata2 = regs[raddr2];

  always @(posedge clk) begin
    if (we) regs[waddr] <= wdata;
  end
endmodule

// This is a module for a Simple CPU (Control FSM + Datapath) - control of the program and calling of all the other modules.
module simpleCPU (
  input clk,
  input reset
);
  // PC and instruction
  reg [3:0] PC;
  reg [7:0] IR;
  wire [7:0] instr;

  // Register file
  wire [3:0] rdata1, rdata2;
  reg  [3:0] alu_inA, alu_inB;
  wire [3:0] alu_out;
  wire       alu_carry;

  reg  [3:0] alu_sel;
  reg        reg_we;

  // Instantiate ROM and Regfile
  rom progmem (.addr(PC), .data(instr));
  regfile rf (
    .clk(clk),
    .we(reg_we),
    .raddr1(IR[3:2]),
    .raddr2(IR[1:0]),
    .waddr(IR[3:2]),
    .wdata(alu_out),
    .rdata1(rdata1),
    .rdata2(rdata2)
  );

  // Instantiate ALU (your unchanged alu4Bit) - Other file
  alu4Bit alu (
    .Input_A(alu_inA),
    .Input_B(alu_inB),
    .ALU_Sel(alu_sel),
    .ALU_Output(alu_out),
    .Carryout(alu_carry)
  );

  // FSM states
  typedef enum reg [1:0] {FETCH=0, DECODE=1, EXECUTE=2} state_t;
  state_t state;

  // Instruction opcodes - these are commands for switch statement
  localparam LOADI = 4'b0001;
  localparam ADD   = 4'b0010;
  localparam GT    = 4'b0110;
  localparam BEQZ  = 4'b1000;

  // Simple flag register - This is where the program actually runs
  reg flag;

  always @(posedge clk or posedge reset) begin
    if (reset) begin
      PC <= 0;
      state <= FETCH;
      IR <= 0;
      alu_sel <= 4'b0000;
      reg_we <= 0;
      flag <= 0;
    end else begin
      case (state)
        FETCH: begin
          IR <= instr;
          state <= DECODE;
        end
        DECODE: begin
          reg_we <= 0;
          case (IR[7:4])
            LOADI: begin
              alu_sel <= 4'b0000; // ADD
              alu_inA <= 0;
              alu_inB <= {2'b00, IR[1:0]}; // use imm from bottom bits
            end
            ADD: begin
              alu_sel <= 4'b0000; // ADD
              alu_inA <= rdata1;
              alu_inB <= rdata2;
            end
            GT: begin
              alu_sel <= 4'b1110; // Greater than
              alu_inA <= rdata1;
              alu_inB <= {2'b00, IR[1:0]};
            end
            BEQZ: begin
              // check if register is zero
              flag <= (rdata1 == 0);
            end
          endcase
          state <= EXECUTE;
        end
        EXECUTE: begin
          case (IR[7:4])
            LOADI, ADD, GT: begin
              reg_we <= 1;
              PC <= PC + 1;
            end
            BEQZ: begin
              if (flag) PC <= IR[1:0]; // jump addr in low bits
              else PC <= PC + 1;
            end
            default: PC <= PC + 1;
          endcase
          state <= FETCH;
        end
      endcase
    end
  end
endmodule

// Testbench - this is not a neccessary park of the program, but it is just for us to check the output of the program
module testbench;
  reg clk, reset;

  // Instantiate CPU
  simpleCPU cpu(.clk(clk), .reset(reset));

  // Clock generation
  always #5 clk = ~clk;

  initial begin
    $dumpfile("cpu.vcd");
    $dumpvars(0, testbench);

    $monitor("t=%0d | PC=%0d | IR=%b | R0=%d | R1=%d | ALUout=%d | Flag=%b",
             $time,
             cpu.PC,
             cpu.IR,
             cpu.rf.regs[0], // register 0
             cpu.rf.regs[1], // register 1
             cpu.alu_out,
             cpu.flag);

    clk = 0;
    reset = 1;
    #10 reset = 0;

    #200 $finish;
  end
endmodule

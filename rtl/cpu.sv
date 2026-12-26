// Five-stage integer pipeline. Harvard interfaces require combinational reads.
// Aligned accesses only. EBREAK/ECALL halt after older instructions retire.
module cpu(
 input logic clk,rst,
 output logic [31:0] pc,
 input logic [31:0] insn,
 output wire [31:0] addr,wdata,
 output wire [3:0] we,
 input logic [31:0] rdata,
 output wire halted
);
 localparam [6:0] REG=7'h33, IMM=7'h13, LD=3, ST=7'h23, BR=7'h63,
   J=7'h6f, JR=7'h67, LUI=7'h37, AUIPC=7'h17, SYS=7'h73;
 localparam [31:0] NOP=32'h13;
 logic [31:0] rf[0:31];
 logic [31:0] d,dp,x,xp,xa,xb,mval,mstore,wval;
 logic [4:0] md,wd;
 logic [2:0] mf;
 logic ml,ms,mw,ww,mstop,wstop;
 wire [4:0] s=d[19:15],q=d[24:20],rd=x[11:7];
 wire [6:0] op=x[6:0];
 wire [2:0] f=x[14:12];
 wire [31:0] ii={{20{x[31]}},x[31:20]};
 wire [31:0] si={{20{x[31]}},x[31:25],x[11:7]};
 wire [31:0] bi={{19{x[31]}},x[31],x[7],x[30:25],x[11:8],1'b0};
 wire [31:0] ji={{11{x[31]}},x[31],x[19:12],x[20],x[30:21],1'b0};
 wire [31:0] ui={x[31:12],12'b0};
 wire [31:0] a=(mw && md==x[19:15])?mval:(ww && wd==x[19:15])?wval:xa;
 wire [31:0] b=(mw && md==x[24:20])?mval:(ww && wd==x[24:20])?wval:xb;
 wire [31:0] rhs=op==IMM?ii:b;
 wire stall=op==LD && rd!=0 && (rd==s || rd==q);
 logic [31:0] y,target,load;
 logic take;
 always @* begin
   take=0; target=xp+bi; y=0;
   case(op)
    LUI:y=ui;
    AUIPC:y=xp+ui;
    LD:y=a+ii;
    ST:y=a+si;
    J,JR:begin take=1; y=xp+4; target=op==J?xp+ji:(a+ii)&32'hfffffffe; end
    BR:case(f)
      0:take=a==b;
      1:take=a!=b;
      4:take=$signed(a)<$signed(b);
      5:take=$signed(a)>=$signed(b);
      6:take=a<b;
      7:take=a>=b;
      default:take=0;
    endcase
    IMM,REG:case(f)
      0:y=(op==REG && x[30])?a-rhs:a+rhs;
      1:y=a<<rhs[4:0];
      2:y=$signed(a)<$signed(rhs);
      3:y=a<rhs;
      4:y=a^rhs;
      5:if(x[30]) y=$signed(a)>>>rhs[4:0]; else y=a>>rhs[4:0];
      6:y=a|rhs;
      7:y=a&rhs;
    endcase
   endcase
 end
 assign addr=mval;
 assign wdata=mstore<<{addr[1:0],3'b0};
 assign we=(ms && !rst && !halted)?((mf==0?4'b1:mf==1?4'b11:4'hf)<<addr[1:0]):0;
 wire [31:0] shifted=rdata>>{addr[1:0],3'b0};
 always @* case(mf)
   0:load={{24{shifted[7]}},shifted[7:0]};
   1:load={{16{shifted[15]}},shifted[15:0]};
   4:load={24'b0,shifted[7:0]};
   5:load={16'b0,shifted[15:0]};
   default:load=rdata;
 endcase
 assign halted=wstop;
 always_ff @(posedge clk) begin
   if(rst) begin
     pc<=0; d<=NOP; x<=NOP; mw<=0; ww<=0; ml<=0; ms<=0; mstop<=0; wstop<=0;
     for(integer i=0;i<32;i++) rf[i]<=0;
   end else if(!halted) begin
     if(ww) rf[wd]<=wval;
     ww<=mw; wd<=md; wval<=ml?load:mval; wstop<=mstop;
     mval<=y; mstore<=b; md<=rd; mf<=f;
     ml<=op==LD; ms<=op==ST; mstop<=op==SYS;
     mw<=rd!=0 && (op==REG || op==IMM || op==LD || op==J || op==JR || op==LUI || op==AUIPC);
     if(take || op==SYS || mstop) begin
       if(take) pc<=target;
       d<=NOP; x<=NOP;
     end else if(stall) x<=NOP;
     else begin
       pc<=pc+4; dp<=pc; d<=insn; xp<=dp; x<=d;
       xa<=(ww && wd==s)?wval:rf[s];
       xb<=(ww && wd==q)?wval:rf[q];
     end
   end
 end
endmodule

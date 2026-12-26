"""Encode standalone ROMs for the demo without requiring a cross-compiler."""
def imm(d, s, n, f=0, op=19):
    return ((n & 4095)<<20)|(s<<15)|(f<<12)|(d<<7)|op

def store(s, offset, f=2):
    return ((offset>>5)<<25)|(s<<20)|(f<<12)|((offset&31)<<7)|35

def reg(d,a,b,f=0,high=0):
    return high<<25|b<<20|a<<15|f<<12|d<<7|51

def save(name,code):
    code.append(0x00100073)
    with open('build/'+name+'.hex','w') as out:
        for word in code+[19]*(4096-len(code)):
            print(f'{word:08x}',file=out)

hw=[]
for i in range(8):
    hw += [imm(1,0,i*4,2,3),store(1,256+i*4)]
hw += [imm(2,0,1),store(2,288),imm(3,0,288,2,3),0xfe019ee3]
for j in range(16):
    hw += [imm(4,0,320+j*4,2,3),store(4,32+j*4)]
save('accelerated',hw)

# Unrolled signed byte multiply. Bit seven has negative weight.
sw=[]
for j in range(16):
    sw += [imm(1,0,0)]
    for k in range(4):
        sw += [imm(2,0,j//4*4+k,0,3),imm(3,0,16+k*4+j%4,4,3)]
        for bit in range(8):
            sw += [imm(4,3,1,7),reg(4,0,4,0,32),reg(4,2,4,7),
                   reg(1,1,4,0,32 if bit==7 else 0)]
            if bit<7:
                sw += [imm(2,2,1,1),imm(3,3,1,5)]
    sw += [store(1,32+j*4)]
save('software',sw)

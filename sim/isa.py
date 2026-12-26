from programs import imm,reg,store,save
p=[]
checks=[]
def expect(word,value):
    p.append(word)
    checks.append((len(p)-1,value&0xffffffff))
    p.append(store(5,4*(len(checks)-1)))

p.extend([imm(1,0,-8),imm(2,0,2),imm(0,0,1)])
for f,value in enumerate([-6,-32,1,0,-6,0x3ffffffe,-6,0]):
    expect(reg(5,1,2,f),value)
expect(reg(5,1,2,0,32),-10)
expect(reg(5,1,2,5,32),-2)
for f,value in enumerate([-6,-32,1,0,-6,0x3ffffffe,-6,0]):
    expect(imm(5,1,2,f),value)
expect(imm(5,1,1026,5),-2)
expect(0xabcde2b7,0xabcde000)
expect(0x1297,len(p)*4+4096)
p.extend([store(1,200),store(2,201,0),store(1,202,1)])
for f,offset,value in [(0,200,-8),(1,202,-8),(2,200,0xfff802f8),(4,200,248),(5,202,65528)]:
    expect(imm(5,0,offset,f,3),value)
for f,a,b in [(0,1,1),(1,1,2),(4,1,2),(5,2,1),(6,2,1),(7,1,2)]:
    for taken in (True,False):
        p.append(imm(5,0,7))
        p.append((b<<20)|(a<<15)|((f if taken else f^1)<<12)|0x463)
        p.append(imm(5,0,9))
        expect(imm(5,5,0),7 if taken else 9)
for jump in (True,False):
    if not jump: p.append(imm(3,0,4*(len(p)+3)+1))
    link=4*(len(p)+1)
    p.extend([0x008002ef if jump else imm(5,3,0,0,103),imm(5,0,0)])
    expect(imm(5,5,0),link)
save('isa',p)
with open('build/checks.hex','w') as out:
    for _,v in checks: print(f'{v:08x}',file=out)
assert len(checks)==40

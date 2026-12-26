"""Build implementation-only overlays for the pinned OpenLane image."""
from pathlib import Path
import sys
folder=Path(sys.argv[1])
cts=folder/'cts.tcl'
s=cts.read_text()
key='clock_tree_synthesis {*}$arg_list'
assert s.count(key)==1
cts.write_text(s.replace(key,key+'\n'+Path('asic/clock_fanout.tcl').read_text()))
diode=folder/'diodes.py'
s=diode.read_text()
key='''                for iterm in net.getITerms():
                    self.insert_diode(net, iterm, src_pos)'''
assert s.count(key)==1
# Protect the net at one receiving pin, avoiding a diode on each driver and sink.
s=s.replace(key,'''                inputs = [t for t in net.getITerms() if str(t.getMTerm().getIoType()) == "INPUT"]
                if inputs:
                    pin = min(inputs, key=lambda t: (t.getInst().getName(),t.getMTerm().getName()))
                    self.insert_diode(net, pin, src_pos)''')
diode.write_text(s)
compile(s,str(diode),'exec')

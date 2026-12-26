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
# Antenna checks are pin- and layer-specific. A branch may be isolated
# from another branch's diode during fabrication. Protect each receiving
# pin on low-fanout nets, reserving fanout capacity for the protection.
s=s.replace(key,'''                inputs = sorted(
                    (t for t in net.getITerms() if t.getMTerm().getIoType() == "INPUT"),
                    key=lambda t: (t.getInst().getName(), t.getMTerm().getName()))
                for pin in inputs[:max(1, 10 - len(inputs))]:
                    self.insert_diode(net, pin, src_pos)''')
diode.write_text(s)
compile(s,str(diode),'exec')
repair=folder/'repair_design_postgrt.tcl'
s=repair.read_text()
key='# Re-DPL and GRT'
assert s.count(key)==1
repair.write_text(s.replace(key,Path('asic/size_drivers.tcl').read_text()+'\n'+key))

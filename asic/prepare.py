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
# Size weak data drivers before diode placement. Do not change clock,
# sequential or delay cells. Legalization and full routing follow this pass.
key='        # Scan all nets'
assert s.count(key)==1
s=s.replace(key,'''        if self.threshold_microns != Decimal("Infinity"):
            db = self.block.getDataBase()
            changed = 0
            for net in self.block.getNets():
                if net.isSpecial() or net.getSigType() != "SIGNAL":
                    continue
                length = self.net_manhattan_distance(net) / self.block.getDbUnitsPerMicron()
                drivers = [t.getInst() for t in net.getITerms() if t.isOutputSignal()]
                if len(drivers) != 1:
                    continue
                inst = drivers[0]
                old = inst.getMaster().getName()
                kind, _, strength = old.rpartition("_")
                function = kind.split("__")[-1]
                if strength != "1" or inst.getName().startswith("hold"):
                    continue
                if function in ("buf", "clkbuf"):
                    if length < 30:
                        continue
                    size = 4 if length > 75 else 2
                elif function.startswith(("a2","a3","o2","o3","o4","nor","nand","xnor","xor","mux","and","or","inv")):
                    if length < 18 and len(net.getITerms()) < 3:
                        continue
                    size = 4 if length > 60 else 2
                else:
                    continue
                replacement = db.findMaster(kind + "_" + str(size))
                if replacement is not None and inst.swapMaster(replacement):
                    changed += 1
            print("Strengthened", changed, "data drivers before diode insertion.")
        # Scan all nets''')
diode.write_text(s)
compile(s,str(diode),'exec')

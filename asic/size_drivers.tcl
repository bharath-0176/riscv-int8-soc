# Run with Liberty and the routed design loaded. Make like-for-like changes
# before re-legalization, so diode insertion only touches diode instances.
set swaps {}
foreach net [[ord::get_db_block] getNets] {
    if {[$net isSpecial] || [$net getSigType] ne "SIGNAL"} {continue}
    set drivers {}
    set xlo 2147483647
    set ylo 2147483647
    set xhi -2147483647
    set yhi -2147483647
    set pins [$net getITerms]
    foreach pin $pins {
        set obj [$pin getInst]
        if {[[$pin getMTerm] getIoType] eq "OUTPUT"} {lappend drivers $obj}
        lassign [$obj getLocation] x y
        set xlo [expr {min($xlo,$x)}]
        set xhi [expr {max($xhi,$x)}]
        set ylo [expr {min($ylo,$y)}]
        set yhi [expr {max($yhi,$y)}]
    }
    if {[llength $drivers]!=1} {continue}
    set driver [lindex $drivers 0]
    if {[string match "hold*" [$driver getName]]} {continue}
    set old [[$driver getMaster] getName]
    # Run 51968211768: two drivers account for all eight failing pins.
    # The remaining antenna sink already had a diode. Increase gate area
    # on its met1 branch (406.83 versus a limit of 400).
    # Run 51980418390: wire5939/A failed met1 despite a local diode.
    # Use the larger input stage on that buffer before legalization.
    if {[$driver getName] eq "wire5939" && $old in {sky130_fd_sc_hd__buf_1 sky130_fd_sc_hd__buf_2}} {
        lappend swaps [list $driver [[ord::get_db] findMaster sky130_fd_sc_hd__buf_4]]
        continue
    }
    if {$old eq "sky130_fd_sc_hd__o41ai_2"} {
        set kind o41ai
    } elseif {![regexp {^sky130_fd_sc_hd__(.+)_1$} $old -> kind]} {continue}
    set span [expr {double($xhi-$xlo+$yhi-$ylo)/[[ord::get_db_block] getDbUnitsPerMicron]}]
    # Run 52063373623: net24870 at _21094_/A1 reached 410.53 on met1.
    # Run 52071033773: five failing pins share a single A21BOI driver.
    # Run 52084273682: wire11429 drives all nine failing pins.
    if {$kind eq "buf" && [$driver getName] eq "wire11429"} {
        set size 2
    } elseif {$kind eq "a21boi" && [$driver getName] eq "_20841_"} {
        set size 2
    } elseif {$kind eq "mux2" && [$driver getName] eq "_21094_"} {
        set size 4
    } elseif {$kind eq "or2" && [$driver getName] eq "_28600_"} {
        set size 2
    } elseif {$kind in {a221oi o41ai a2111oi a211oi o31ai nor3 nor3b nor4}} {
        # Weak pull-up stacks also failed on short, diode-loaded branches.
        set size 4
    } elseif {$kind in {buf clkbuf}} {
        if {$span < 78} {continue}
        set size [expr {$span > 125 ? 4 : 2}]
    } elseif {[regexp {^(a2|a3|o2|o3|o4|nor|nand|xnor|xor|mux|and|or|inv)} $kind]} {
        set sensitive [regexp {^(o41ai|a2111oi|a211oi|a22o|a31o)} $kind]
        if {$span < 70 && (!$sensitive || $span < 20)} {continue}
        set size [expr {$span > 100 ? 4 : 2}]
    } else {continue}
    set master [[ord::get_db] findMaster "sky130_fd_sc_hd__${kind}_$size"]
    if {$size == 4 && ($master eq "NULL" || $master eq "")} {
        set master [[ord::get_db] findMaster "sky130_fd_sc_hd__${kind}_2"]
    }
    if {$master ne "NULL" && $master ne ""} {lappend swaps [list $driver $master]}
}
foreach pair $swaps {
    lassign $pair driver master
    $driver swapMaster $master
}
puts "Applied [llength $swaps] driver sizing requests before legalization"

# The instruction input has no local diffusion driver. Shorten its exposed
# route by moving the first delay cell toward the pad before legalization.
set blk [ord::get_db_block]
set port [$blk findBTerm {insn[20]}]
if {$port ne "NULL" && $port ne ""} {
    set rect [[lindex [$port getBPins] 0] getBoxes]
    set box [lindex $rect 0]
    foreach term [[$port getNet] getITerms] {
        set inst [$term getInst]
        if {![string match "hold*" [$inst getName]]} {continue}
        lassign [$inst getLocation] x y
        $inst setLocation [expr {($x+2*[$box xMin])/3}] [expr {($y+2*[$box yMin])/3}]
        puts "Shortened instruction port route to [$inst getName]"
    }
}

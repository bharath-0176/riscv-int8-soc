# Add a balanced leaf tier for overloaded clock drivers before hold repair.
set block [ord::get_db_block]
set leaf_master [[ord::get_db] findMaster sky130_fd_sc_hd__clkbuf_8]
set count 0
foreach net [$block getNets] {
    set sinks {}
    set clock_driver 0
    foreach term [$net getITerms] {
        set dir [[$term getMTerm] getIoType]
        set inst [$term getInst]
        if {$dir eq "OUTPUT" && [string match "clkbuf_*" [$inst getName]]} {
            set clock_driver 1
        } elseif {$dir eq "INPUT"} {
            lassign [$inst getLocation] x y
            lappend sinks [list $x $y $term]
        }
    }
    if {!$clock_driver || [llength $sinks] <= 8} {continue}
    set sinks [lsort -integer -index 0 $sinks]
    set n [llength $sinks]
    set groups [expr {($n+6)/7}]
    for {set i 0} {$i<$groups} {incr i} {
        set group [lrange $sinks [expr {$n*$i/$groups}] [expr {$n*($i+1)/$groups-1}]]
        incr count
        set leaf [odb::dbInst_create $block $leaf_master eco_leaf_$count]
        set child [odb::dbNet_create $block eco_clock_$count]
        $child setSigType CLOCK
        set sx 0
        set sy 0
        foreach triple $group {
            lassign $triple x y pin
            incr sx $x
            incr sy $y
            $pin disconnect
            $pin connect $child
        }
        $leaf setLocation [expr {$sx/[llength $group]}] [expr {$sy/[llength $group]}]
        $leaf setPlacementStatus PLACED
        [$leaf findITerm A] connect $net
        [$leaf findITerm X] connect $child
    }
}
puts "Added $count clock leaf buffers before legalization"

#!/bin/bash
# usage: lanes.sh TAG ARCH "GATES": the lanes' gates, one after the other, each on its image. GATES default all.
. $(dirname $0)/env.sh; tag=$1; a=$2; g=${3:-comp csess serv shell clip apps im imlock tablet seat devs}; G=$W/bin/gate.sh; R=$W/h1
for x in $g; do case $x in
 comp) IMG=cfix $G test_compositor $tag-comp $a;;
 csess) IMG=csess NP=1 X="--package $W/img/$a/csess/package" $G test_compositor_session $tag-csess $a;;
 serv) IMG=stand NP=1 $G test_desktop_services $tag-serv $a;;
 shell) REF=$R $G test_desktop_shell $tag-shell $a;;
 clip) IMG=ext4 REF=$R $G test_desktop_clipboard $tag-clip $a;;
 apps) IMG=ext4 REF=$R $G test_desktop_apps $tag-apps $a;;
 im) IMG=ext4 REF=$R $G test_input_method $tag-im $a;;
 imlock) IMG=ext4 PKG=1 $G test_input_method_lock $tag-imlock $a;;
 tablet) IMG=ext4 $G test_tablet_input $tag-tablet $a;;
 seat) IMG=plain NP=1 $G test_seat_broker $tag-seat $a;;
 devs) IMG=plain NP=1 $G test_session_devices $tag-devs $a;;
esac; done

#!/bin/sh
# Bakt alle Pumpkin Town-monsters en -wezens headless (GLB + maps + portret).
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
cd "$(dirname "$0")/../../.."
for m in ${@:-PumpkinPal MiniMummy Ghosty Bony BattyVamp Frankie LittleWitch Jelly PumpkinPup BatBuddy CandyGolem}; do
  MON=$m "$B" --background --factory-startup --python assets/brickkit/bake_headless.py -- assets/models/pumpkin_town_monsters/monsters.py 2>&1 | grep -E "final tris|portrait|Error|Traceback|decimated|line [0-9]+" 
done

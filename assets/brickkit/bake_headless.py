# Headless bake: blender --background --python bake_headless.py -- <monster_script.py>
# Zet MODE = "final" en draait het monsterscript; schrijft <naam>.glb + maps naast het script.
import sys
script = sys.argv[sys.argv.index("--") + 1]
g = {"__name__": "__main__", "MODE": "final"}
exec(open(script, encoding="utf-8").read(), g)

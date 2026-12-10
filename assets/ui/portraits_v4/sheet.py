import sys, json
from PIL import Image
ns=list(json.load(open(sys.argv[1])).keys())
s=Image.new('RGBA',(6*170,2*170),(40,40,60,255))
for i,n in enumerate(ns):
    s.alpha_composite(Image.open(n+'.png').resize((170,170)),((i%6)*170,(i//6)*170))
s.convert('RGB').save(sys.argv[2])

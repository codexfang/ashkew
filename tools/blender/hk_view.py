"""Preview of the assembled Housekeeper."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, scenekit as sk
from mathutils import Matrix, Vector
T=lambda x,y,z: Matrix.Translation((x,y,z))
R=lambda a,ax: Matrix.Rotation(a,4,ax)
def place(name, joint):
    _, d = sk.mesh_data(name); sk.add_mesh(name, joint @ T(*d["offset"]))
def housekeeper(root, tilt=.35):
    waist=root@T(0,4.6,0); place("HK_Skirt",waist)
    torso=waist@R(.12,"X")@T(0,1.35,0); place("HK_Torso",torso)
    neck=torso@T(0,1.5,-.1)@R(tilt,"Z")@R(.1,"X")@T(0,2.2,-.3); place("HK_Head",neck); place("HK_Hair",neck)
    for s in (-1,1):
        sh=torso@T(s*1.0,1.0,0)@R(s*.12,"Z"); place("HK_UpperArm",sh)
        el=sh@T(0,-2.3,0)@R(.25 if s<0 else .1,"X"); place("HK_Forearm",el)
        place("HK_Hand",el@T(0,-2.4,0))
if __name__=="__main__":
    sk.setup(1100,800,40,0.3,(.02,.025,.035),1)
    housekeeper(T(-2.6,0,0))
    housekeeper(T(3.3,-6.3,-6.5),.2)
    sk.light("SPOT",(1,6,-16),9000,(1,.93,.8),.3,look=(0,5,0),angle=1)
    sk.light("POINT",(-6,9,4),900,(.5,.7,1),.5); sk.light("POINT",(7,6,4),700,(1,.5,.3),.5)
    sk.camera((0,5.4,-15),(0,5.0,0),45)
    sk.render(os.path.abspath(sys.argv[1]))

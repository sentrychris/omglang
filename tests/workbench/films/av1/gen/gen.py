"""Makes the tables of tools/video/av1tables.omg, and the places of the chances for av1.omg, from the text of the standard."""
import sys,base64,textwrap; sys.path.insert(0,"/tmp/av1/gen")
from spec import *
import qm
def rows(name): # all innermost lists
    b=T[name][1]
    return [[int(x) if x.lstrip("-").isdigit() else x for x in re.findall(r"-?\w+",r)] for r in re.findall(r"\{([^{}]*)\}",b)]
# name in av1.omg, table, how often it is there, the numbers of the parts it is asked by
C=[("INTRA_FRAME_Y_MODE","Intra_Frame_Y_Mode",1),("Y_MODE","Y_Mode",1),("UV_MODE","Uv_Mode_Cfl_Not_Allowed",1),("UV_MODE_CFL","Uv_Mode_Cfl_Allowed",1),
("ANGLE","Angle_Delta",1),("INTRABC","Intrabc",1),("PART8","Partition_W8",1),("PART16","Partition_W16",1),("PART32","Partition_W32",1),("PART64","Partition_W64",1),("PART128","Partition_W128",1),
("SEGMENT","Segment_Id",1),("SEGMENT_SAME","Segment_Id_Predicted",1),("TX8","Tx_8x8",1),("TX16","Tx_16x16",1),("TX32","Tx_32x32",1),("TX64","Tx_64x64",1),("TX_SPLIT","Txfm_Split",1),
("FILTER_MODE","Filter_Intra_Mode",1),("FILTER_USE","Filter_Intra",1),("INTERP","Interp_Filter",1),("MOTION","Motion_Mode",1),("NEW_MV","New_Mv",1),("ZERO_MV","Zero_Mv",1),("REF_MV","Ref_Mv",1),
("COMPOUND_MODE","Compound_Mode",1),("DRL","Drl_Mode",1),("IS_INTER","Is_Inter",1),("COMP_MODE","Comp_Mode",1),("SKIP_MODE","Skip_Mode",1),("SKIP","Skip",1),("COMP_REF","Comp_Ref",1),("COMP_BWD","Comp_Bwd_Ref",1),
("SINGLE_REF","Single_Ref",1),
("MV_JOINT","Mv_Joint",2),("MV_CLASS","Mv_Class",2),("MV_CLASS0","Mv_Class0_Bit",4),("MV_FR","Mv_Fr",2),("MV_CLASS0_FR","Mv_Class0_Fr",2),("MV_CLASS0_HP","Mv_Class0_Hp",4),("MV_SIGN","Mv_Sign",4),("MV_BIT","Mv_Bit",4),("MV_HP","Mv_Hp",4),
("PAL_Y","Palette_Y_Mode",1),("PAL_UV","Palette_Uv_Mode",1),("PAL_Y_SIZE","Palette_Y_Size",1),("PAL_UV_SIZE","Palette_Uv_Size",1)]
C+=[(f"PAL_{p}{n}",f"Palette_Size_{n}_{q}_Color",1) for p,q in (("Y","Y"),("UV","Uv")) for n in range(2,9)]
C+=[("DELTA_Q","Delta_Q",1),("DELTA_LF","Delta_Lf",5),("INTRA_TX1","Intra_Tx_Type_Set1",1),("INTRA_TX2","Intra_Tx_Type_Set2",1),("INTER_TX1","Inter_Tx_Type_Set1",1),("INTER_TX2","Inter_Tx_Type_Set2",1),("INTER_TX3","Inter_Tx_Type_Set3",1),
("OBMC","Use_Obmc",1),("INTERINTRA","Inter_Intra",1),("COMP_REF_TYPE","Comp_Ref_Type",1),("CFL_SIGN","Cfl_Sign",1),("UNI_REF","Uni_Comp_Ref",1),("WEDGE_II","Wedge_Inter_Intra",1),("COMP_GROUP","Comp_Group_Idx",1),
("COMP_IDX","Compound_Idx",1),("COMP_TYPE","Compound_Type",1),("II_MODE","Inter_Intra_Mode",1),("WEDGE","Wedge_Index",1),("CFL_ALPHA","Cfl_Alpha",1),("USE_WIENER","Use_Wiener",1),("USE_SGR","Use_Sgrproj",1),("RESTORE","Restoration_Type",1)]
Q=[("ZERO","Txb_Skip"),("EOB16","Eob_Pt_16"),("EOB32","Eob_Pt_32"),("EOB64","Eob_Pt_64"),("EOB128","Eob_Pt_128"),("EOB256","Eob_Pt_256"),("EOB512","Eob_Pt_512"),("EOB1024","Eob_Pt_1024"),("EOB_EXTRA","Eob_Extra"),("DC_SIGN","Dc_Sign"),
("BASE_EOB","Coeff_Base_Eob"),("BASE","Coeff_Base"),("BR","Coeff_Br")]
at=0; places=[]; words=[]; layout=[]
def expr(x): 
    x=[128*128 if y=="16384" else y for y in x]
    return x
def add(name,rs,many,out):
    global at
    n=len(rs[0])-1
    for r in rs: assert len(r)==n+1 and r[-1]==0 and r[-2]==32768,(name,r)
    w=(n-1+2)//3
    places.append((name,at,len(rs)*many,n,w))
    for _ in range(many):
        for r in rs:
            v=[32768-x for x in r[:n-1]]+[0]*(3*w-n+1)
            for x in v: assert 0<=x<32768
            out+=v
            at+=8*w
fixed=[]
def fix(name):
    b=T["Default_"+name+"_Cdf"][1]
    b=re.sub(r"(\d+)\s*\*\s*(\d+)",lambda m:str(int(m[1])*int(m[2])),b)
    return [[int(x) for x in re.findall(r"-?\d+",r)] for r in re.findall(r"\{([^{}]*)\}",b)]
for a,b,m in C: add(a,fix(b),m,fixed)
first=at
sets=[]
for q in range(4):
    at=first; keep=len(places); o=[]
    for a,b in Q:
        r=fix(b); k=len(r)//4; add(a,r[q*k:q*k+k],1,o)
    if q<3: del places[keep:]
    sets.append(o)
print("bytes",at,"numbers",len(fixed),len(sets[0]),file=sys.stderr)
def b64(v): return base64.b64encode(b"".join(x.to_bytes(2,"little") for x in v)).decode()
def text(name,s,w=116): return f"alloc {name} := \"\n"+"\n".join("    "+x for x in textwrap.wrap(s,w))+"\"\n"
def table(name,v,w=116): return f"alloc {name} := table(\"\n"+"\n".join("    "+x for x in textwrap.wrap(" ".join(map(str,v)),w))+"\")\n"
sig=lambda v:[x+256 if x<0 else x for x in v]
P=lambda n:[int(x) for x in re.findall(r"-?\d+",re.sub(r"-\s+","-",T[n][1]))]
if sys.argv[1]=="places":
    for a,o,k,n,w in places: print(f"alloc {a} := {o}".ljust(34)+f"# {k} times {n} answers"+(f", {w*8} bytes each" if w>1 else ""))
    print(f"alloc FIXED := {first}\nalloc ALL := {at}")
else:
    out=open("/tmp/av1/gen/head.txt").read()
    out+="# --- the chances that a film begins with --------------------------------------------\n#\n# For the order see av1.omg: three numbers of 16 bits for each eight bytes that they take there.\n# Those for the numbers of blocks come in four sets, for coarser and coarser films.\n\n"
    out+=text("CHANCES",b64(fixed))+"\n"
    for q in range(4): out+=text(f"CHANCES{q}",b64(sets[q]))
    v=[]
    for l in range(15):
        for p in range(2):
            r=qm.get(l,p)
            v+=[int(r[32,32][y,x]) for y in range(32) for x in range(y+1)]+[int(x) for x in r[16,32].reshape(-1)]
    out+="\n# --- weights for the numbers of a block ---------------------------------------------------\n#\n# Fifteen levels, for bright and for coloured samples: 32 x 32 up to the diagonal, then 16 x 32. All\n# other sizes are parts of these.\n\n"
    out+=text("WEIGHTS",base64.b64encode(bytes(v)).decode())
    out+="\n# --- steps of the numbers ---------------------------------------------------------------\n\n"
    d,a=P("Dc_Qlookup"),P("Ac_Qlookup")
    out+=table("DC_STEPS",d)+table("AC_STEPS",a)
    out+="\n# --- samples between samples ----------------------------------------------------------\n\n"
    out+=table("BETWEEN",P("Subpel_Filters"))+table("WARPED",P("Warped_Filters"))+table("WIDER",P("Upscale_Filter"))
    out+="\n# --- grain ------------------------------------------------------------------------------\n\n"+table("GRAIN",P("Gaussian_Sequence"))
    out+="\n# --- small ones -------------------------------------------------------------------------\n\n"
    for n,t in (("DIVIDE","Div_Lut"),("SLOPES","Dr_Intra_Derivative"),("FILTERED","Intra_Filter_Taps"),("SMOOTH16","Sm_Weights_Tx_16x16"),("SMOOTH32","Sm_Weights_Tx_32x32"),("SMOOTH64","Sm_Weights_Tx_64x64"),
        ("COS","Cos128_Lookup"),("SIN","Sin128_Lookup"),("WEDGE_ODD","Wedge_Master_Oblique_Odd"),("WEDGE_EVEN","Wedge_Master_Oblique_Even"),("WEDGE_UPRIGHT","Wedge_Master_Vertical"),("FADE","Ii_Weights_1d"),("GUIDED","Sgr_Params"),("CONTEXTS","Coeff_Base_Ctx_Offset")):
        if t in T: out+=table(n,P(t))
        else: print("no",t,file=sys.stderr)
    open(sys.argv[1],"w").write(out)

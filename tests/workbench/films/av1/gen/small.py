import sys; sys.path.insert(0,"/tmp/av1/gen")
from spec import *
B="4X4 4X8 8X4 8X8 8X16 16X8 16X16 16X32 32X16 32X32 32X64 64X32 64X64 64X128 128X64 128X128 4X16 16X4 8X32 32X8 16X64 64X16".split()
X="4X4 8X8 16X16 32X32 64X64 4X8 8X4 8X16 16X8 16X32 32X16 32X64 64X32 4X16 16X4 8X32 32X8 16X64 64X16".split()
E={**{"BLOCK_"+b:i for i,b in enumerate(B)},"BLOCK_INVALID":255,**{"TX_"+b:i for i,b in enumerate(X)}}
E.update({n:i for i,n in enumerate("DCT_DCT ADST_DCT DCT_ADST ADST_ADST FLIPADST_DCT DCT_FLIPADST FLIPADST_FLIPADST ADST_FLIPADST FLIPADST_ADST IDTX V_DCT H_DCT V_ADST H_ADST V_FLIPADST H_FLIPADST".split())})
E.update({"WEDGE_HORIZONTAL":0,"WEDGE_VERTICAL":1,"WEDGE_OBLIQUE27":2,"WEDGE_OBLIQUE63":3,"WEDGE_OBLIQUE117":4,"WEDGE_OBLIQUE153":5})
for n in "Partition_Subsize Max_Tx_Size_Rect Split_Tx_Size Mode_To_Txfm Size_Group Tx_Size_Sqr Tx_Size_Sqr_Up Adjusted_Tx_Size Wedge_Bits Palette_Color_Context Palette_Color_Hash_Multipliers Mode_To_Angle Sig_Ref_Diff_Offset Intra_Edge_Kernel Wedge_Codebook Quant_Dist_Weight Quant_Dist_Lookup Transform_Row_Shift Cdef_Uv_Dir Cdef_Directions Div_Mult Sm_Weights_Tx_4x4 Sm_Weights_Tx_8x8".split():
    if n in T:
        b=re.sub(r"//.*|/\*.*?\*/","",T[n][1]); print(n,[int(x) if x.lstrip("-").isdigit() else E.get(x,x) for x in re.findall(r"-?\w+",b)])
    else: print("none",n)

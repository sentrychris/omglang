#!/bin/bash
# hdr.sh FILM: slice types, orders and the pictures kept for long
ffmpeg -v verbose -i $1 -c copy -bsf:v trace_headers -f null - 2>&1 | grep -E "nal_unit_type|slice_pic_order_cnt_lsb|delta_poc_s|used_by_curr|lt_idx|poc_lsb_lt|delta_poc_msb|num_long|num_neg|num_pos|collocated|temporal_id|log2_max_pic|short_term_ref_pic_set_idx|lt_ref_pic|first_slice" | sed 's/.*\] *//;s/[0-9]\{1,\} \{3,\}//' | awk '{print $1"="$NF}' | tr '\n' ' ' | sed 's/nal_unit_type/\n&/g' | cut -c1-600

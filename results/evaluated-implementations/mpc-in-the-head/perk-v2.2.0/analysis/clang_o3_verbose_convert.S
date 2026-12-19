sig_perk_convert_to_vole:               // @sig_perk_convert_to_vole
.Lfunc_begin0:
	.loc	0 27 0                          // src/voles.c:27:0
	.cfi_startproc
// %bb.0:
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x0
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x1
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- $w2
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x3
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x4
	stp	d15, d14, [sp, #-160]!          // 16-byte Folded Spill
	.cfi_def_cfa_offset 160
	stp	d13, d12, [sp, #16]             // 16-byte Folded Spill
	stp	d11, d10, [sp, #32]             // 16-byte Folded Spill
	stp	d9, d8, [sp, #48]               // 16-byte Folded Spill
	stp	x29, x30, [sp, #64]             // 16-byte Folded Spill
	stp	x28, x27, [sp, #80]             // 16-byte Folded Spill
	stp	x26, x25, [sp, #96]             // 16-byte Folded Spill
	stp	x24, x23, [sp, #112]            // 16-byte Folded Spill
	stp	x22, x21, [sp, #128]            // 16-byte Folded Spill
	stp	x20, x19, [sp, #144]            // 16-byte Folded Spill
	add	x29, sp, #64
	.cfi_def_cfa w29, 96
	.cfi_offset w19, -8
	.cfi_offset w20, -16
	.cfi_offset w21, -24
	.cfi_offset w22, -32
	.cfi_offset w23, -40
	.cfi_offset w24, -48
	.cfi_offset w25, -56
	.cfi_offset w26, -64
	.cfi_offset w27, -72
	.cfi_offset w28, -80
	.cfi_offset w30, -88
	.cfi_offset w29, -96
	.cfi_offset b8, -104
	.cfi_offset b9, -112
	.cfi_offset b10, -120
	.cfi_offset b11, -128
	.cfi_offset b12, -136
	.cfi_offset b13, -144
	.cfi_offset b14, -152
	.cfi_offset b15, -160
	sub	sp, sp, #140, lsl #12           // =573440
	sub	sp, sp, #2624
	mov	w24, w2
.Ltmp0:
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- $w24
	.file	4 "src" "ggm_tree.h" md5 0x2153204d8ce2bfdc1d774a03839b280b
	.loc	4 156 13 prologue_end           // src/ggm_tree.h:156:13
	cmp	w2, #7
	mov	w8, #11                         // =0xb
.Ltmp1:
	.loc	0 33 22                         // src/voles.c:33:22
	mov	w2, #51200                      // =0xc800
	mov	x21, x1
.Ltmp2:
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	4 156 13                        // src/ggm_tree.h:156:13
	cinc	w8, w8, ls
.Ltmp3:
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- $w8
	.loc	4 0 13 is_stmt 0                // src/ggm_tree.h:0:13
	mov	w9, #1                          // =0x1
	mov	x19, x0
.Ltmp4:
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: ggm_tree_subtree_k:subtree <- $w24
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	.loc	0 33 22 is_stmt 1               // src/voles.c:33:22
	add	x0, sp, #568
	mov	w1, wzr
	movk	w2, #8, lsl #16
	mov	x22, x4
.Ltmp5:
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	.loc	0 0 22 is_stmt 0                // src/voles.c:0:22
	mov	x23, x3
.Ltmp6:
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	str	x8, [sp, #16]                   // 8-byte Folded Spill
.Ltmp7:
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	.loc	0 30 26 is_stmt 1               // src/voles.c:30:26
	lsl	w25, w9, w8
.Ltmp8:
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- $w25
	.loc	0 33 22                         // src/voles.c:33:22
	bl	memset
.Ltmp9:
	//DEBUG_VALUE: i <- 0
	.loc	0 0 22 is_stmt 0                // src/voles.c:0:22
	lsr	w8, w25, #2
	mov	w9, #61439                      // =0xefff
.Ltmp10:
	.loc	0 37 5 is_stmt 1                // src/voles.c:37:5
	add	x10, x21, #281
	movi	v9.2s, #22
	mov	x20, xzr
	str	w25, [sp, #12]                  // 4-byte Folded Spill
.Ltmp11:
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	.loc	0 0 5 is_stmt 0                 // src/voles.c:0:5
	str	x8, [sp, #264]                  // 8-byte Folded Spill
	.loc	0 37 5                          // src/voles.c:37:5
	add	x8, x19, #281
	cmp	x8, x21
	add	w8, w24, w9
	adrp	x9, .LCPI0_0
	ccmp	x10, x19, #0, hi
	str	w8, [sp, #240]                  // 4-byte Folded Spill
.Ltmp12:
	.loc	4 124 20 is_stmt 1              // src/ggm_tree.h:124:20
	dup	v8.2s, w8
	cset	w8, hi
	str	w24, [sp, #28]                  // 4-byte Folded Spill
.Ltmp13:
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: ggm_tree_subtree_k:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	.loc	4 0 20 is_stmt 0                // src/ggm_tree.h:0:20
	str	w8, [sp, #224]                  // 4-byte Folded Spill
	mov	w8, #2048                       // =0x800
	dup	v0.2d, x8
	adrp	x8, .LCPI0_1
	ldr	d10, [x8, :lo12:.LCPI0_1]
	str	q0, [sp, #208]                  // 16-byte Folded Spill
	ldr	q0, [x9, :lo12:.LCPI0_0]
	str	q0, [sp, #192]                  // 16-byte Folded Spill
.Ltmp14:
.LBB0_1:                                // =>This Loop Header: Depth=1
                                        //     Child Loop BB0_4 Depth 2
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	0 41 53 is_stmt 1               // src/voles.c:41:53
	lsl	x8, x20, #2
.Ltmp15:
	//DEBUG_VALUE: ggm_tree_leaf_index:leaf <- $x8
	.loc	0 0 53 is_stmt 0                // src/voles.c:0:53
	ldp	q2, q4, [sp, #192]              // 32-byte Folded Reload
	fmov	d1, x20
.Ltmp16:
	//DEBUG_VALUE: i <- $x20
	movi	v3.2d, #0000000000000000
.Ltmp17:
	.loc	4 117 9 is_stmt 1               // src/ggm_tree.h:117:9
	mov	w10, #88                        // =0x58
.Ltmp18:
	.loc	0 42 57                         // src/voles.c:42:57
	dup	v0.2d, x8
	.loc	0 38 26                         // src/voles.c:38:26
	add	x8, sp, #272
.Ltmp19:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	mul	w10, w20, w10
.Ltmp20:
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	.loc	0 38 26                         // src/voles.c:38:26
	add	x8, x8, #265
.Ltmp21:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	cmp	x20, #512
.Ltmp22:
	.loc	0 41 108                        // src/voles.c:41:108
	mov	w9, #1                          // =0x1
.Ltmp23:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	shl	v1.2s, v1.2s, #5
.Ltmp24:
	.loc	0 41 108                        // src/voles.c:41:108
	bfi	x9, x20, #2, #62
	add	x13, sp, #568
	.loc	0 42 57                         // src/voles.c:42:57
	orr	v0.16b, v0.16b, v2.16b
	.loc	0 38 26                         // src/voles.c:38:26
	str	q3, [x8]
.Ltmp25:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	lsl	w8, w20, #5
.Ltmp26:
	.loc	4 117 9 is_stmt 0               // src/ggm_tree.h:117:9
	mov	w12, #22                        // =0x16
.Ltmp27:
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: ggm_tree_leaf_index:leaf <- $x9
	mov	w14, #28680                     // =0x7008
.Ltmp28:
	.file	5 "src" "vole_prg2_aes.h" md5 0x93acb723d0463bbec51d849db612f2bb
	.loc	5 64 5 is_stmt 1                // src/vole_prg2_aes.h:64:5
	mov	x1, x23
.Ltmp29:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	dup	v1.2s, v1.s[0]
.Ltmp30:
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: ggm_tree_leaf_index:leaf <- undef
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- undef
	.loc	4 117 9 is_stmt 0               // src/ggm_tree.h:117:9
	add	w11, w8, #7, lsl #12            // =28672
.Ltmp31:
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	mul	w12, w9, w12
.Ltmp32:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	xtn	v2.2s, v0.2d
.Ltmp33:
	.loc	4 117 14                        // src/ggm_tree.h:117:14
	cmhi	v0.2d, v4.2d, v0.2d
.Ltmp34:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	csel	w10, w10, w11, lo
.Ltmp35:
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	.loc	0 43 27 is_stmt 1               // src/voles.c:43:27
	mov	w11, #562                       // =0x232
.Ltmp36:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	add	w8, w8, w14
.Ltmp37:
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	.loc	0 43 44                         // src/voles.c:43:44
	mov	w14, #281                       // =0x119
	.loc	0 43 27 is_stmt 0               // src/voles.c:43:27
	madd	x25, x20, x11, x13
.Ltmp38:
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 64 64] $x19
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 0 64] $x25
	.loc	0 43 52                         // src/voles.c:43:52
	mov	w11, #1                         // =0x1
.Ltmp39:
	.loc	4 117 9 is_stmt 1               // src/ggm_tree.h:117:9
	cmp	x9, #2048
.Ltmp40:
	.loc	4 117 14 is_stmt 0              // src/ggm_tree.h:117:14
	xtn	v0.2s, v0.2d
.Ltmp41:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	add	v1.2s, v1.2s, v10.2s
.Ltmp42:
	.loc	0 43 52 is_stmt 1               // src/voles.c:43:52
	orr	x11, x11, x20, lsl #1
.Ltmp43:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	mul	v2.2s, v2.2s, v9.2s
.Ltmp44:
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- undef
	.loc	4 117 9 is_stmt 0               // src/ggm_tree.h:117:9
	csel	w8, w12, w8, lo
.Ltmp45:
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	.loc	0 38 26 is_stmt 1               // src/voles.c:38:26
	stp	q3, q3, [sp, #272]
.Ltmp46:
	//DEBUG_VALUE: sig_perk_vole_PRG2_times4:salt <- $x23
	.loc	0 43 44                         // src/voles.c:43:44
	madd	x24, x11, x14, x13
.Ltmp47:
	//DEBUG_VALUE: sig_perk_vole_PRG2_times4:seed4 <- undef
	//DEBUG_VALUE: sig_perk_vole_PRG2_times4:out <- undef
	//DEBUG_VALUE: out <- [DW_OP_plus_uconst 272, DW_OP_stack_value, DW_OP_LLVM_fragment 192 64] $sp
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 128 64] $x24
	.loc	0 0 44 is_stmt 0                // src/voles.c:0:44
	ldr	w11, [sp, #240]                 // 4-byte Folded Reload
	.loc	0 38 26 is_stmt 1               // src/voles.c:38:26
	stp	q3, q3, [sp, #384]
	stp	q3, q3, [sp, #416]
.Ltmp48:
	.loc	4 124 20                        // src/ggm_tree.h:124:20
	add	w10, w10, w11
.Ltmp49:
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	.loc	4 124 20 is_stmt 0              // src/ggm_tree.h:124:20
	add	w8, w8, w11
.Ltmp50:
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	.loc	5 64 5 is_stmt 1                // src/vole_prg2_aes.h:64:5
	mov	x0, x25
.Ltmp51:
	.loc	4 117 9                         // src/ggm_tree.h:117:9
	bsl	v0.8b, v2.8b, v1.8b
.Ltmp52:
	.loc	0 41 13                         // src/voles.c:41:13
	add	x2, x22, x10, lsl #5
.Ltmp53:
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 0 64] $x2
	.loc	0 38 26                         // src/voles.c:38:26
	stp	q3, q3, [sp, #448]
	stp	q3, q3, [sp, #480]
	.loc	0 41 64                         // src/voles.c:41:64
	add	x26, x22, x8, lsl #5
.Ltmp54:
	//DEBUG_VALUE: ggm_tree_leaf_index:leaf <- undef
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 64 64] $x26
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	.loc	0 38 26                         // src/voles.c:38:26
	stp	q3, q3, [sp, #304]
	stp	q3, q3, [sp, #352]
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
.Ltmp55:
	.loc	4 124 20                        // src/ggm_tree.h:124:20
	add	v0.2s, v0.2s, v8.2s
.Ltmp56:
	.loc	0 38 26                         // src/voles.c:38:26
	stp	q3, q3, [sp, #512]
	str	q3, [sp, #336]
	.loc	0 42 64                         // src/voles.c:42:64
	mov	w9, v0.s[1]
.Ltmp57:
	.loc	0 42 13 is_stmt 0               // src/voles.c:42:13
	fmov	w12, s0
	add	x27, x22, x12, lsl #5
.Ltmp58:
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 128 64] $x27
	.loc	0 42 64                         // src/voles.c:42:64
	add	x28, x22, x9, lsl #5
.Ltmp59:
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 192 64] $x28
	.loc	5 64 5 is_stmt 1                // src/vole_prg2_aes.h:64:5
	bl	sig_perk_vole_PRG2
.Ltmp60:
	.loc	5 65 5                          // src/vole_prg2_aes.h:65:5
	mov	x0, x19
	mov	x1, x23
	mov	x2, x26
	bl	sig_perk_vole_PRG2
.Ltmp61:
	.loc	5 66 5                          // src/vole_prg2_aes.h:66:5
	mov	x0, x24
	mov	x1, x23
	mov	x2, x27
	bl	sig_perk_vole_PRG2
.Ltmp62:
	.loc	5 67 5                          // src/vole_prg2_aes.h:67:5
	add	x0, sp, #272
	mov	x1, x23
	mov	x2, x28
	bl	sig_perk_vole_PRG2
.Ltmp63:
	.loc	5 0 5 is_stmt 0                 // src/vole_prg2_aes.h:0:5
	ldr	w8, [sp, #224]                  // 4-byte Folded Reload
.Ltmp64:
	//DEBUG_VALUE: i <- 0
	//DEBUG_VALUE: xor_vole:in1 <- $x19
	//DEBUG_VALUE: xor_vole:in0 <- $x21
	//DEBUG_VALUE: xor_vole:out <- $x21
	.file	6 "src" "voles.h" md5 0x94a8b58892ea7c5edbb85fe99a540729
	.loc	6 28 5 is_stmt 1                // src/voles.h:28:5
	tbz	w8, #0, .LBB0_3
.Ltmp65:
// %bb.2:                               //   in Loop: Header=BB0_1 Depth=1
	//DEBUG_VALUE: xor_vole:out <- $x21
	//DEBUG_VALUE: xor_vole:in0 <- $x21
	//DEBUG_VALUE: xor_vole:in1 <- $x19
	//DEBUG_VALUE: i <- 0
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 192 64] $x28
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 128 64] $x27
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 64 64] $x26
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 128 64] $x24
	//DEBUG_VALUE: out <- [DW_OP_plus_uconst 272, DW_OP_stack_value, DW_OP_LLVM_fragment 192 64] $sp
	//DEBUG_VALUE: sig_perk_vole_PRG2_times4:salt <- $x23
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 0 64] $x25
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 64 64] $x19
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: ggm_tree_leaf_index:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: ggm_tree_leaf_index:l_index <- 0
	//DEBUG_VALUE: i <- $x20
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	6 0 5 is_stmt 0                 // src/voles.h:0:5
	mov	x8, xzr
	b	.LBB0_4
.Ltmp66:
.LBB0_3:                                //   in Loop: Header=BB0_1 Depth=1
	//DEBUG_VALUE: xor_vole:out <- $x21
	//DEBUG_VALUE: xor_vole:in0 <- $x21
	//DEBUG_VALUE: xor_vole:in1 <- $x19
	//DEBUG_VALUE: i <- 0
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 192 64] $x28
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 128 64] $x27
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 64 64] $x26
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 128 64] $x24
	//DEBUG_VALUE: out <- [DW_OP_plus_uconst 272, DW_OP_stack_value, DW_OP_LLVM_fragment 192 64] $sp
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 0 64] $x25
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 64 64] $x19
	//DEBUG_VALUE: i <- $x20
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	6 29 27 is_stmt 1               // src/voles.h:29:27
	ldp	q0, q3, [x19]
	mov	w8, #280                        // =0x118
	.loc	6 29 18 is_stmt 0               // src/voles.h:29:18
	ldp	q1, q2, [x21]
	ldp	q4, q5, [x21, #32]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v0.16b, v1.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q1, q6, [x19, #32]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v2.16b, v3.16b, v2.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q3, q7, [x21, #64]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v1.16b, v1.16b, v4.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q16, q4, [x19, #64]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q0, q2, [x21]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v6.16b, v5.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q5, q6, [x21, #96]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v2.16b, v16.16b, v3.16b
	eor	v3.16b, v4.16b, v7.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	q16, [x19, #208]
	ldp	q4, q7, [x19, #96]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q1, q0, [x21, #32]
	stp	q2, q3, [x21, #64]
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	q3, [x19, #128]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v4.16b, v5.16b
	eor	v1.16b, v7.16b, v6.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q6, q7, [x21, #192]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q0, q1, [x21, #96]
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q2, q0, [x21, #128]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v2.16b, v3.16b, v2.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q1, q3, [x19, #144]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v1.16b, v0.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q4, q1, [x21, #160]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v3.16b, v3.16b, v4.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q5, q4, [x19, #176]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q2, q0, [x21, #128]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v2.16b, v16.16b, v7.16b
	eor	v0.16b, v5.16b, v1.16b
	eor	v1.16b, v4.16b, v6.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q4, q7, [x19, #224]
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q5, q6, [x21, #224]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q3, q0, [x21, #160]
	stp	q1, q2, [x21, #192]
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	d1, d2, [x21, #256]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v3.16b, v4.16b, v5.16b
	eor	v0.16b, v7.16b, v6.16b
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q3, q0, [x21, #224]
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	d0, d3, [x19, #256]
	ldr	d4, [x19, #272]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.8b, v0.8b, v1.8b
	.loc	6 29 18                         // src/voles.h:29:18
	ldr	d1, [x21, #272]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v2.8b, v3.8b, v2.8b
	eor	v1.8b, v4.8b, v1.8b
	.loc	6 29 16                         // src/voles.h:29:16
	stp	d0, d2, [x21, #256]
	str	d1, [x21, #272]
.Ltmp67:
.LBB0_4:                                //   Parent Loop BB0_1 Depth=1
                                        // =>  This Inner Loop Header: Depth=2
	//DEBUG_VALUE: xor_vole:out <- $x21
	//DEBUG_VALUE: xor_vole:in0 <- $x21
	//DEBUG_VALUE: xor_vole:in1 <- $x19
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 192 64] $x28
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 128 64] $x27
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 64 64] $x26
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 128 64] $x24
	//DEBUG_VALUE: out <- [DW_OP_plus_uconst 272, DW_OP_stack_value, DW_OP_LLVM_fragment 192 64] $sp
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 0 64] $x25
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 64 64] $x19
	//DEBUG_VALUE: i <- $x20
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	//DEBUG_VALUE: i <- $x8
	.loc	6 29 18                         // src/voles.h:29:18
	ldrb	w9, [x21, x8]
	.loc	6 29 27                         // src/voles.h:29:27
	ldrb	w10, [x19, x8]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	w9, w10, w9
	.loc	6 29 16                         // src/voles.h:29:16
	strb	w9, [x21, x8]
.Ltmp68:
	.loc	6 28 57 is_stmt 1               // src/voles.h:28:57
	add	x8, x8, #1
.Ltmp69:
	//DEBUG_VALUE: i <- $x8
	.loc	6 28 5 is_stmt 0                // src/voles.h:28:5
	cmp	x8, #281
	b.ne	.LBB0_4
.Ltmp70:
// %bb.5:                               //   in Loop: Header=BB0_1 Depth=1
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 192 64] $x28
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 128 64] $x27
	//DEBUG_VALUE: seed4 <- [DW_OP_LLVM_fragment 64 64] $x26
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 128 64] $x24
	//DEBUG_VALUE: out <- [DW_OP_plus_uconst 272, DW_OP_stack_value, DW_OP_LLVM_fragment 192 64] $sp
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 0 64] $x25
	//DEBUG_VALUE: out <- [DW_OP_LLVM_fragment 64 64] $x19
	//DEBUG_VALUE: i <- $x20
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	6 29 27 is_stmt 1               // src/voles.h:29:27
	ldp	q0, q3, [x19]
.Ltmp71:
	.loc	0 37 38                         // src/voles.c:37:38
	add	x20, x20, #1
.Ltmp72:
	//DEBUG_VALUE: i <- $x20
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q1, q2, [x25]
	.loc	6 29 27 is_stmt 0               // src/voles.h:29:27
	ldrb	w8, [x19, #280]
.Ltmp73:
	//DEBUG_VALUE: i <- 280
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q4, q5, [x25, #32]
.Ltmp74:
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	d12, [sp, #528]
	ldr	d13, [sp, #536]
.Ltmp75:
	.loc	6 29 18                         // src/voles.h:29:18
	ldrb	w9, [x25, #280]
	//DEBUG_VALUE: i <- 280
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v0.16b, v1.16b
	eor	v2.16b, v3.16b, v2.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q1, q6, [x19, #32]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	w8, w8, w9
	//DEBUG_VALUE: i <- 280
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q3, q7, [x25, #64]
	.loc	6 29 16                         // src/voles.h:29:16
	strb	w8, [x25, #280]
.Ltmp76:
	//DEBUG_VALUE: i <- 281
	//DEBUG_VALUE: i <- 280
	stp	q0, q2, [x25]
.Ltmp77:
	.loc	6 29 18                         // src/voles.h:29:18
	ldrb	w8, [x21, #280]
	.loc	6 29 27                         // src/voles.h:29:27
	ldrb	w9, [sp, #552]
.Ltmp78:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v1.16b, v1.16b, v4.16b
	eor	v5.16b, v6.16b, v5.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q4, q16, [x19, #64]
.Ltmp79:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	w8, w9, w8
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q18, q20, [x21, #96]
.Ltmp80:
	.loc	6 29 27                         // src/voles.h:29:27
	ldrb	w9, [sp, #552]
.Ltmp81:
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q1, q5, [x25, #32]
.Ltmp82:
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q22, q23, [x21, #128]
.Ltmp83:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v4.16b, v3.16b
	eor	v2.16b, v16.16b, v7.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q6, q7, [x25, #160]
.Ltmp84:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q30, q31, [sp, #496]
.Ltmp85:
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q0, q2, [x25, #64]
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q1, q0, [x25, #96]
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q3, q2, [x19, #96]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v1.16b, v3.16b, v1.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q3, q5, [x19, #128]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v2.16b, v0.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q4, q2, [x25, #128]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v3.16b, v3.16b, v4.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q4, q16, [x19, #160]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q1, q0, [x25, #96]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v5.16b, v2.16b
	eor	v1.16b, v4.16b, v6.16b
	eor	v2.16b, v16.16b, v7.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q4, q7, [x19, #192]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q3, q0, [x25, #128]
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q5, q6, [x25, #192]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q1, q2, [x25, #160]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v4.16b, v5.16b
	eor	v3.16b, v7.16b, v6.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	d6, [x19, #272]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q0, q3, [x25, #192]
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q1, q0, [x25, #224]
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q2, q3, [x19, #224]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v1.16b, v2.16b, v1.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	d2, d5, [x19, #256]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v3.16b, v0.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	d4, d3, [x25, #256]
.Ltmp86:
	.loc	6 29 16                         // src/voles.h:29:16
	strb	w8, [x21, #280]
.Ltmp87:
	//DEBUG_VALUE: i <- 281
	//DEBUG_VALUE: i <- 280
	.loc	6 29 18                         // src/voles.h:29:18
	ldrb	w8, [x24, #280]
.Ltmp88:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v2.8b, v2.8b, v4.8b
	eor	v3.8b, v5.8b, v3.8b
	.loc	6 29 18                         // src/voles.h:29:18
	ldr	d4, [x25, #272]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q1, q0, [x25, #224]
.Ltmp89:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q5, q17, [sp, #304]
.Ltmp90:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v1.8b, v6.8b, v4.8b
.Ltmp91:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q6, q0, [sp, #272]
.Ltmp92:
	.loc	6 29 16                         // src/voles.h:29:16
	stp	d2, d3, [x25, #256]
.Ltmp93:
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q3, q2, [x21]
.Ltmp94:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	w8, w9, w8
	ldr	x9, [sp, #264]                  // 8-byte Folded Reload
.Ltmp95:
	.loc	6 29 16                         // src/voles.h:29:16
	str	d1, [x25, #272]
.Ltmp96:
	//DEBUG_VALUE: i <- 280
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v4.16b, v6.16b, v3.16b
.Ltmp97:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q1, q3, [sp, #272]
.Ltmp98:
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q6, q16, [x21, #32]
.Ltmp99:
	.loc	0 37 5 is_stmt 1                // src/voles.c:37:5
	cmp	x20, x9
.Ltmp100:
	.loc	6 29 16                         // src/voles.h:29:16
	strb	w8, [x24, #280]
.Ltmp101:
	//DEBUG_VALUE: i <- 281
	.loc	6 29 25 is_stmt 0               // src/voles.h:29:25
	eor	v7.16b, v3.16b, v2.16b
.Ltmp102:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q3, q2, [sp, #304]
.Ltmp103:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v5.16b, v5.16b, v6.16b
	eor	v6.16b, v17.16b, v16.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	q16, [sp, #336]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q4, q7, [x21]
	stp	q5, q6, [x21, #32]
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q7, q6, [x21, #64]
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q5, q17, [sp, #352]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v16.16b, v16.16b, v7.16b
.Ltmp104:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q4, q7, [sp, #336]
.Ltmp105:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v18.16b, v17.16b, v18.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q17, q24, [sp, #400]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v19.16b, v7.16b, v6.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q7, q21, [sp, #368]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v20.16b, v21.16b, v20.16b
.Ltmp106:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q6, q21, [sp, #384]
.Ltmp107:
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q16, q19, [x21, #64]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v19.16b, v21.16b, v22.16b
	eor	v21.16b, v24.16b, v23.16b
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q18, q20, [x21, #96]
.Ltmp108:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q16, q22, [sp, #416]
.Ltmp109:
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q23, q24, [x21, #192]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q19, q21, [x21, #128]
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q20, q21, [x21, #160]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v25.16b, v22.16b, v20.16b
.Ltmp110:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q18, q20, [sp, #432]
.Ltmp111:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q19, q22, [sp, #448]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v26.16b, v20.16b, v21.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q20, q27, [sp, #464]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v28.16b, v22.16b, v23.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q22, q29, [x21, #224]
.Ltmp112:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q21, q23, [sp, #480]
.Ltmp113:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v27.16b, v27.16b, v24.16b
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q25, q26, [x21, #160]
.Ltmp114:
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	d24, [sp, #528]
.Ltmp115:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v29.16b, v31.16b, v29.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	d31, d11, [x21, #256]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v30.16b, v30.16b, v22.16b
.Ltmp116:
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	q22, [sp, #512]
	ldr	d25, [sp, #536]
.Ltmp117:
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q28, q27, [x21, #192]
	.loc	6 29 18                         // src/voles.h:29:18
	ldr	d27, [x21, #272]
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	d28, [sp, #544]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v31.8b, v12.8b, v31.8b
	eor	v26.8b, v13.8b, v11.8b
.Ltmp118:
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	d12, [sp, #544]
.Ltmp119:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v27.8b, v28.8b, v27.8b
.Ltmp120:
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q11, q28, [x24]
.Ltmp121:
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q30, q29, [x21, #224]
	stp	d31, d26, [x21, #256]
	str	d27, [x21, #272]
.Ltmp122:
	//DEBUG_VALUE: i <- 280
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q26, q27, [x24, #32]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v1.16b, v1.16b, v11.16b
	eor	v0.16b, v0.16b, v28.16b
	eor	v3.16b, v3.16b, v26.16b
	eor	v2.16b, v2.16b, v27.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q26, q27, [x24, #64]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q1, q0, [x24]
	stp	q3, q2, [x24, #32]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v1.16b, v4.16b, v26.16b
	eor	v4.16b, v5.16b, v27.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q0, q5, [x24, #96]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q1, q4, [x24, #64]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v3.16b, v6.16b, v5.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q2, q5, [x24, #128]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v7.16b, v0.16b
	eor	v1.16b, v17.16b, v2.16b
	eor	v4.16b, v16.16b, v5.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q2, q5, [x24, #160]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q0, q3, [x24, #96]
	stp	q1, q4, [x24, #128]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v18.16b, v2.16b
	eor	v3.16b, v19.16b, v5.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q2, q5, [x24, #192]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q0, q3, [x24, #160]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v1.16b, v20.16b, v2.16b
	eor	v4.16b, v21.16b, v5.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q2, q5, [x24, #224]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q1, q4, [x24, #192]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v0.16b, v23.16b, v2.16b
	eor	v3.16b, v22.16b, v5.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	d2, d5, [x24, #256]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q0, q3, [x24, #224]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v1.8b, v24.8b, v2.8b
	.loc	6 29 18                         // src/voles.h:29:18
	ldr	d2, [x24, #272]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v4.8b, v25.8b, v5.8b
	eor	v0.8b, v12.8b, v2.8b
	.loc	6 29 16                         // src/voles.h:29:16
	stp	d1, d4, [x24, #256]
	str	d0, [x24, #272]
.Ltmp123:
	//DEBUG_VALUE: i <- 280
	.loc	0 37 5 is_stmt 1                // src/voles.c:37:5
	b.ne	.LBB0_1
.Ltmp124:
// %bb.6:
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	0 0 5 is_stmt 0                 // src/voles.c:0:5
	add	x8, sp, #568
	ldr	x7, [sp, #16]                   // 8-byte Folded Reload
	ldr	w20, [sp, #12]                  // 4-byte Folded Reload
	mov	w9, #1                          // =0x1
.Ltmp125:
	.loc	0 53 5 is_stmt 1                // src/voles.c:53:5
	sub	x10, x8, #281
	add	x11, x8, #281
	mov	w12, #281                       // =0x119
	mov	w13, #562                       // =0x232
	mov	w15, #1                         // =0x1
	b	.LBB0_8
.Ltmp126:
.LBB0_7:                                //   in Loop: Header=BB0_8 Depth=1
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	//DEBUG_VALUE: j <- $x14
	cmp	x14, x7
	mov	x15, x14
.Ltmp127:
	//DEBUG_VALUE: j <- $x15
	b.eq	.LBB0_17
.Ltmp128:
.LBB0_8:                                // =>This Loop Header: Depth=1
                                        //     Child Loop BB0_10 Depth 2
                                        //       Child Loop BB0_14 Depth 3
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	//DEBUG_VALUE: j <- $x15
	.loc	0 54 57                         // src/voles.c:54:57
	add	x14, x15, #1
	.loc	0 54 46 is_stmt 0               // src/voles.c:54:46
	lsr	w16, w20, w14
.Ltmp129:
	//DEBUG_VALUE: i <- 0
	//DEBUG_VALUE: Ndiv2tothejplus1 <- $w16
	.loc	0 55 9 is_stmt 1                // src/voles.c:55:9
	cbz	w16, .LBB0_7
.Ltmp130:
// %bb.9:                               //   in Loop: Header=BB0_8 Depth=1
	//DEBUG_VALUE: Ndiv2tothejplus1 <- $w16
	//DEBUG_VALUE: i <- 0
	//DEBUG_VALUE: j <- $x15
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	0 0 9 is_stmt 0                 // src/voles.c:0:9
	madd	x15, x15, x12, x21
.Ltmp131:
	add	x18, sp, #568
	mov	x17, xzr
	.loc	0 55 9                          // src/voles.c:55:9
	umaddl	x0, w16, w13, x10
	umaddl	x1, w16, w12, x18
	umaddl	x2, w16, w13, x18
	cmp	x18, x0
	ldp	d3, d4, [x15, #256]
	ccmp	x18, x1, #2, lo
	ldp	q7, q6, [x15]
	ldp	q17, q16, [x15, #32]
	cset	w3, lo
	ldp	q19, q18, [x15, #64]
	cmp	x18, x2
	ldp	q21, q20, [x15, #96]
	ccmp	x11, x1, #2, lo
	ldp	q0, q22, [x15, #128]
	str	d3, [sp, #264]                  // 8-byte Folded Spill
	ldp	q2, q1, [x15, #160]
	ldr	d3, [x15, #272]
	ldp	q26, q25, [x15, #192]
	ldrb	w0, [x15, #280]
	ldp	q24, q5, [x15, #224]
	csinc	w1, w3, wzr, hs
	add	x2, sp, #568
.Ltmp132:
.LBB0_10:                               //   Parent Loop BB0_8 Depth=1
                                        // =>  This Loop Header: Depth=2
                                        //       Child Loop BB0_14 Depth 3
	//DEBUG_VALUE: Ndiv2tothejplus1 <- $w16
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	//DEBUG_VALUE: i <- $x17
	.loc	0 57 42 is_stmt 1               // src/voles.c:57:42
	orr	x3, x9, x17, lsl #1
	.loc	0 57 34 is_stmt 0               // src/voles.c:57:34
	madd	x4, x3, x12, x8
.Ltmp133:
	//DEBUG_VALUE: i <- 0
	//DEBUG_VALUE: xor_vole:in0 <- $x15
	//DEBUG_VALUE: xor_vole:out <- $x15
	//DEBUG_VALUE: xor_vole:in1 <- $x4
	.loc	6 29 27 is_stmt 1               // src/voles.h:29:27
	ldp	q15, q23, [x4, #192]
	ldrb	w3, [x4, #280]
.Ltmp134:
	//DEBUG_VALUE: i <- 0
	//DEBUG_VALUE: xor_vole:in0 <- undef
	//DEBUG_VALUE: xor_vole:out <- undef
	//DEBUG_VALUE: i <- 281
	//DEBUG_VALUE: xor_vole:in1 <- $x4
	ldp	q27, q28, [x4]
	ldp	q29, q30, [x4, #32]
	str	q23, [sp, #240]                 // 16-byte Folded Spill
	ldr	q23, [x4, #224]
	ldp	q31, q8, [x4, #64]
	str	q23, [sp, #224]                 // 16-byte Folded Spill
	ldr	q23, [x4, #240]
	ldp	q9, q10, [x4, #96]
	str	q23, [sp, #208]                 // 16-byte Folded Spill
	ldr	d23, [x4, #256]
	ldp	q11, q12, [x4, #128]
	str	d23, [sp, #192]                 // 8-byte Folded Spill
	ldr	d23, [x4, #264]
	ldp	q13, q14, [x4, #160]
	str	d23, [sp, #184]                 // 8-byte Folded Spill
	ldr	d23, [x4, #272]
.Ltmp135:
	//DEBUG_VALUE: i <- 280
	.loc	6 0 27 is_stmt 0                // src/voles.h:0:27
	str	d23, [sp, #176]                 // 8-byte Folded Spill
.Ltmp136:
	.loc	6 28 5 is_stmt 1                // src/voles.h:28:5
	tbz	w1, #0, .LBB0_12
.Ltmp137:
// %bb.11:                              //   in Loop: Header=BB0_10 Depth=2
	//DEBUG_VALUE: i <- 280
	//DEBUG_VALUE: xor_vole:in1 <- $x4
	//DEBUG_VALUE: i <- 0
	//DEBUG_VALUE: xor_vole:in1 <- $x4
	//DEBUG_VALUE: xor_vole:out <- $x15
	//DEBUG_VALUE: xor_vole:in0 <- $x15
	//DEBUG_VALUE: i <- $x17
	//DEBUG_VALUE: Ndiv2tothejplus1 <- $w16
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	6 0 5 is_stmt 0                 // src/voles.h:0:5
	mov	x4, xzr
	b	.LBB0_13
.Ltmp138:
.LBB0_12:                               //   in Loop: Header=BB0_10 Depth=2
	//DEBUG_VALUE: xor_vole:in1 <- $x4
	//DEBUG_VALUE: i <- 0
	//DEBUG_VALUE: i <- $x17
	//DEBUG_VALUE: Ndiv2tothejplus1 <- $w16
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	0 58 0 is_stmt 1                // src/voles.c:58:0
	madd	x6, x17, x13, x8
	stp	q21, q19, [sp, #48]             // 32-byte Folded Spill
	stp	q20, q18, [sp, #80]             // 32-byte Folded Spill
.Ltmp139:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q20, q21, [x4, #64]
	stp	q17, q16, [sp, #112]            // 32-byte Folded Spill
	ldp	q17, q18, [x4, #32]
	stp	q6, q7, [sp, #144]              // 32-byte Folded Spill
.Ltmp140:
	//DEBUG_VALUE: xor_vole:in0 <- $x6
	//DEBUG_VALUE: xor_vole:out <- $x5
	.loc	6 0 27 is_stmt 0                // src/voles.h:0:27
	madd	x5, x17, x12, x8
.Ltmp141:
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q6, q7, [x4]
	stp	d3, d4, [sp, #32]               // 16-byte Folded Spill
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q16, q19, [x6]
	mov	v3.16b, v1.16b
	mov	v1.16b, v22.16b
	mov	v4.16b, v2.16b
	mov	v2.16b, v0.16b
	mov	v0.16b, v15.16b
	mov	v15.16b, v14.16b
	mov	v14.16b, v13.16b
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v6.16b, v6.16b, v16.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q16, q22, [x6, #32]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v7.16b, v7.16b, v19.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q19, q23, [x4, #96]
	mov	v13.16b, v12.16b
	mov	v12.16b, v11.16b
	mov	v11.16b, v10.16b
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v16.16b, v17.16b, v16.16b
	eor	v18.16b, v18.16b, v22.16b
	mov	v10.16b, v9.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q17, q22, [x6, #64]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q6, q7, [x5]
	mov	v9.16b, v8.16b
	mov	v8.16b, v31.16b
	mov	v31.16b, v30.16b
	stp	q16, q18, [x5, #32]
	mov	v30.16b, v29.16b
	mov	v29.16b, v28.16b
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v6.16b, v20.16b, v17.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q7, q17, [x6, #96]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v20.16b, v21.16b, v22.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldr	q21, [x6, #208]
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	q22, [x4, #208]
	mov	v28.16b, v27.16b
	mov	v27.16b, v26.16b
	mov	v26.16b, v25.16b
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v7.16b, v19.16b, v7.16b
	eor	v16.16b, v23.16b, v17.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldr	q17, [x4, #128]
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q6, q20, [x5, #64]
	.loc	6 29 18                         // src/voles.h:29:18
	ldr	q6, [x6, #128]
	mov	v25.16b, v24.16b
	mov	v24.16b, v5.16b
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q7, q16, [x5, #96]
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q7, q18, [x6, #144]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v6.16b, v17.16b, v6.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q16, q17, [x4, #144]
	mov	v24.16b, v25.16b
	mov	v25.16b, v26.16b
	mov	v26.16b, v27.16b
	mov	v27.16b, v28.16b
	mov	v28.16b, v29.16b
	mov	v29.16b, v30.16b
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v7.16b, v16.16b, v7.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q16, q20, [x6, #176]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v17.16b, v17.16b, v18.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q19, q18, [x4, #176]
	mov	v30.16b, v31.16b
	mov	v31.16b, v8.16b
	mov	v8.16b, v9.16b
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q6, q7, [x5, #128]
	mov	v9.16b, v10.16b
	mov	v10.16b, v11.16b
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v6.16b, v19.16b, v16.16b
	eor	v7.16b, v18.16b, v20.16b
	eor	v16.16b, v22.16b, v21.16b
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	q18, q21, [x4, #224]
	mov	v11.16b, v12.16b
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	q19, q20, [x6, #224]
	mov	v12.16b, v13.16b
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q17, q6, [x5, #160]
	mov	v13.16b, v14.16b
	mov	v14.16b, v15.16b
	stp	q7, q16, [x5, #192]
	mov	v15.16b, v0.16b
	mov	v22.16b, v1.16b
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v17.16b, v18.16b, v19.16b
	eor	v6.16b, v21.16b, v20.16b
	mov	v0.16b, v2.16b
	mov	v1.16b, v3.16b
	mov	v2.16b, v4.16b
	ldp	d3, d4, [sp, #32]               // 16-byte Folded Reload
	.loc	6 29 16                         // src/voles.h:29:16
	stp	q17, q6, [x5, #224]
	ldp	q21, q19, [sp, #48]             // 32-byte Folded Reload
	.loc	6 29 27                         // src/voles.h:29:27
	ldp	d6, d17, [x4, #256]
	ldr	d18, [x4, #272]
	.loc	6 29 18                         // src/voles.h:29:18
	ldp	d7, d16, [x6, #256]
	mov	w4, #280                        // =0x118
.Ltmp142:
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v6.8b, v6.8b, v7.8b
	.loc	6 29 18                         // src/voles.h:29:18
	ldr	d7, [x6, #272]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	v16.8b, v17.8b, v16.8b
	eor	v7.8b, v18.8b, v7.8b
	ldp	q20, q18, [sp, #80]             // 32-byte Folded Reload
	.loc	6 29 16                         // src/voles.h:29:16
	stp	d6, d16, [x5, #256]
	ldp	q17, q16, [sp, #112]            // 32-byte Folded Reload
	str	d7, [x5, #272]
	ldp	q6, q7, [sp, #144]              // 32-byte Folded Reload
.Ltmp143:
.LBB0_13:                               //   in Loop: Header=BB0_10 Depth=2
	//DEBUG_VALUE: i <- 0
	//DEBUG_VALUE: i <- $x17
	//DEBUG_VALUE: Ndiv2tothejplus1 <- $w16
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	6 0 16                          // src/voles.h:0:16
	eor	v7.16b, v27.16b, v7.16b
	ldp	q23, q27, [sp, #224]            // 32-byte Folded Reload
	eor	v6.16b, v28.16b, v6.16b
	eor	v17.16b, v29.16b, v17.16b
	eor	v16.16b, v30.16b, v16.16b
	eor	v19.16b, v31.16b, v19.16b
	eor	v18.16b, v8.16b, v18.16b
	eor	w0, w3, w0
	eor	v24.16b, v23.16b, v24.16b
	ldr	q23, [sp, #208]                 // 16-byte Folded Reload
	eor	v25.16b, v27.16b, v25.16b
	ldr	d27, [sp, #192]                 // 8-byte Folded Reload
	eor	v21.16b, v9.16b, v21.16b
	eor	v20.16b, v10.16b, v20.16b
	eor	v5.16b, v23.16b, v5.16b
	ldr	d23, [sp, #264]                 // 8-byte Folded Reload
	eor	v0.16b, v11.16b, v0.16b
	eor	v22.16b, v12.16b, v22.16b
	eor	v2.16b, v13.16b, v2.16b
	eor	v1.16b, v14.16b, v1.16b
	eor	v23.8b, v27.8b, v23.8b
	eor	v26.16b, v15.16b, v26.16b
	str	d23, [sp, #264]                 // 8-byte Folded Spill
	ldp	d23, d27, [sp, #176]            // 16-byte Folded Reload
	eor	v4.8b, v27.8b, v4.8b
	eor	v3.8b, v23.8b, v3.8b
.Ltmp144:
.LBB0_14:                               //   Parent Loop BB0_8 Depth=1
                                        //     Parent Loop BB0_10 Depth=2
                                        // =>    This Inner Loop Header: Depth=3
	//DEBUG_VALUE: i <- $x17
	//DEBUG_VALUE: Ndiv2tothejplus1 <- $w16
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	//DEBUG_VALUE: i <- $x4
	.loc	6 29 18                         // src/voles.h:29:18
	add	x3, x18, x4
	ldrb	w5, [x3]
	.loc	6 29 27                         // src/voles.h:29:27
	ldrb	w3, [x3, #281]
	.loc	6 29 25                         // src/voles.h:29:25
	eor	w3, w3, w5
	.loc	6 29 16                         // src/voles.h:29:16
	strb	w3, [x2, x4]
.Ltmp145:
	.loc	6 28 57 is_stmt 1               // src/voles.h:28:57
	add	x4, x4, #1
.Ltmp146:
	//DEBUG_VALUE: i <- $x4
	.loc	6 28 5 is_stmt 0                // src/voles.h:28:5
	cmp	x4, #281
	b.ne	.LBB0_14
.Ltmp147:
// %bb.15:                              //   in Loop: Header=BB0_10 Depth=2
	//DEBUG_VALUE: i <- $x17
	//DEBUG_VALUE: Ndiv2tothejplus1 <- $w16
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	0 55 53 is_stmt 1               // src/voles.c:55:53
	add	x17, x17, #1
.Ltmp148:
	//DEBUG_VALUE: i <- $x17
	.loc	0 55 9 is_stmt 0                // src/voles.c:55:9
	add	x2, x2, #281
	add	x18, x18, #562
	cmp	x17, x16
	b.ne	.LBB0_10
.Ltmp149:
// %bb.16:                              //   in Loop: Header=BB0_8 Depth=1
	//DEBUG_VALUE: i <- $x17
	//DEBUG_VALUE: Ndiv2tothejplus1 <- $w16
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	6 29 0 is_stmt 1                // src/voles.h:29:0
	stp	q7, q6, [x15]
	stp	q17, q16, [x15, #32]
	stp	q19, q18, [x15, #64]
	stp	q21, q20, [x15, #96]
	stp	q0, q22, [x15, #128]
	ldr	d0, [sp, #264]                  // 8-byte Folded Reload
	stp	q2, q1, [x15, #160]
	stp	q26, q25, [x15, #192]
	stp	q24, q5, [x15, #224]
	stp	d0, d4, [x15, #256]
	str	d3, [x15, #272]
	strb	w0, [x15, #280]
	b	.LBB0_7
.Ltmp150:
.LBB0_17:
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	//DEBUG_VALUE: j <- undef
	.loc	6 0 0 is_stmt 0                 // src/voles.h:0:0
	ldr	w10, [sp, #28]                  // 4-byte Folded Reload
.Ltmp151:
	.loc	0 61 28 is_stmt 1               // src/voles.c:61:28
	sub	w8, w10, #8
.Ltmp152:
	.loc	0 61 5 is_stmt 0                // src/voles.c:61:5
	cmp	w8, #14
	b.hs	.LBB0_19
.Ltmp153:
// %bb.18:
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	0 62 9 is_stmt 1                // src/voles.c:62:9
	movi	v0.2d, #0000000000000000
	add	x8, x21, #3356
	add	x9, x21, #3091
	str	q0, [x8]
	stp	q0, q0, [x9, #16]
	stp	q0, q0, [x9, #48]
	stp	q0, q0, [x9, #80]
	stp	q0, q0, [x9, #112]
	stp	q0, q0, [x9, #144]
	stp	q0, q0, [x9, #176]
	stp	q0, q0, [x9, #208]
	stp	q0, q0, [x9, #240]
	str	q0, [x9]
.Ltmp154:
	//DEBUG_VALUE: j <- 12
.LBB0_19:
	//DEBUG_VALUE: sig_perk_convert_to_vole:subtree <- [DW_OP_plus_uconst 28] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:N <- [DW_OP_plus_uconst 12] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:k <- [DW_OP_plus_uconst 16] [$sp+0]
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- $x23
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- $x22
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- $x19
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- $x21
	.loc	0 31 26                         // src/voles.c:31:26
	cmp	w10, #22
	mov	w8, #12                         // =0xc
	.loc	0 65 5                          // src/voles.c:65:5
	add	x1, sp, #568
	mov	x0, x19
	mov	w2, #281                        // =0x119
	.loc	0 31 26                         // src/voles.c:31:26
	csel	w20, w8, wzr, lo
.Ltmp155:
	//DEBUG_VALUE: sig_perk_convert_to_vole:mu <- $w20
	.loc	0 65 5                          // src/voles.c:65:5
	bl	memcpy
.Ltmp156:
	.loc	0 66 5                          // src/voles.c:66:5
	mov	w0, w20
	.loc	0 66 5 epilogue_begin is_stmt 0 // src/voles.c:66:5
	add	sp, sp, #140, lsl #12           // =573440
.Ltmp157:
	add	sp, sp, #2624
	.cfi_def_cfa wsp, 160
	ldp	x20, x19, [sp, #144]            // 16-byte Folded Reload
.Ltmp158:
	//DEBUG_VALUE: sig_perk_convert_to_vole:u <- [DW_OP_LLVM_entry_value 1] $x0
	ldp	x22, x21, [sp, #128]            // 16-byte Folded Reload
.Ltmp159:
	//DEBUG_VALUE: sig_perk_convert_to_vole:ggm_tree <- [DW_OP_LLVM_entry_value 1] $x4
	//DEBUG_VALUE: sig_perk_convert_to_vole:v <- [DW_OP_LLVM_entry_value 1] $x1
	ldp	x24, x23, [sp, #112]            // 16-byte Folded Reload
.Ltmp160:
	//DEBUG_VALUE: sig_perk_convert_to_vole:salt <- [DW_OP_LLVM_entry_value 1] $x3
	ldp	x26, x25, [sp, #96]             // 16-byte Folded Reload
	ldp	x28, x27, [sp, #80]             // 16-byte Folded Reload
	ldp	x29, x30, [sp, #64]             // 16-byte Folded Reload
	ldp	d9, d8, [sp, #48]               // 16-byte Folded Reload
	ldp	d11, d10, [sp, #32]             // 16-byte Folded Reload
	ldp	d13, d12, [sp, #16]             // 16-byte Folded Reload
	ldp	d15, d14, [sp], #160            // 16-byte Folded Reload
	.cfi_def_cfa_offset 0
	.cfi_restore w19
	.cfi_restore w20
	.cfi_restore w21
	.cfi_restore w22
	.cfi_restore w23
	.cfi_restore w24
	.cfi_restore w25
	.cfi_restore w26
	.cfi_restore w27
	.cfi_restore w28
	.cfi_restore w30
	.cfi_restore w29
	.cfi_restore b8
	.cfi_restore b9
	.cfi_restore b10
	.cfi_restore b11
	.cfi_restore b12
	.cfi_restore b13
	.cfi_restore b14
	.cfi_restore b15
	ret
.Ltmp161:
.Lfunc_end0:
	.size	sig_perk_convert_to_vole, .Lfunc_end0-sig_perk_convert_to_vole
	.cfi_endproc
                                        // -- End function
	.globl	sig_perk_vole_commit            // -- Begin function sig_perk_vole_commit
	.p2align	2
	.type	sig_perk_vole_commit,@function

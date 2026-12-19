sig_perk_convert_to_vole:
.LVL332:
.LFB82:
	.file 4 "src/voles.c"
	.loc 4 27 62 is_stmt 1 view -0
	.cfi_startproc
	.loc 4 27 62 is_stmt 0 view .LVU2641
	stp	x29, x30, [sp, -160]!	//,,,
	.cfi_def_cfa_offset 160
	.cfi_offset 29, -160
	.cfi_offset 30, -152
	mov	x29, sp	//,
	sub	x13, sp, #524288	//,,
	.cfi_def_cfa 13, 524288
	stp	x19, x20, [sp, 16]	//,,
	stp	x21, x22, [sp, 32]	//,,
	stp	x23, x24, [sp, 48]	//,,
	stp	x25, x26, [sp, 64]	//,,
	stp	x27, x28, [sp, 80]	//,,
	stp	d8, d9, [sp, 96]	//,,
	stp	d10, d11, [sp, 112]	//,,
	stp	d12, d13, [sp, 128]	//,,
	stp	d14, d15, [sp, 144]	//,,
.LPSRL0:
	sub	sp, sp, 65536	//,
	str	xzr, [sp, 1024]	//,
	cmp	sp, x13	//,
	b.ne	.LPSRL0
	.cfi_def_cfa_register 31
	.cfi_offset 19, -144
	.cfi_offset 20, -136
	.cfi_offset 21, -128
	.cfi_offset 22, -120
	.cfi_offset 23, -112
	.cfi_offset 24, -104
	.cfi_offset 25, -96
	.cfi_offset 26, -88
	.cfi_offset 27, -80
	.cfi_offset 28, -72
	.cfi_offset 72, -64
	.cfi_offset 73, -56
	.cfi_offset 74, -48
	.cfi_offset 75, -40
	.cfi_offset 76, -32
	.cfi_offset 77, -24
	.cfi_offset 78, -16
	.cfi_offset 79, -8
	mov	x5, 51584	//,
	sub	sp, sp, x5	//,,
	.cfi_def_cfa_offset 575872
	str	xzr, [sp, 1024]	//,
	adrp	x7, :got:__stack_chk_guard	// tmp478,
	ldr	x7, [x7, :got_lo12:__stack_chk_guard]	// tmp478,
// src/voles.c:27:                                   const ggm_tree_t ggm_tree) {
	.loc 4 27 62 view .LVU2642
	add	x6, sp, 573440	// tmp1063,,
	add	x6, x6, 80	// tmp1063, tmp1063,
	mov	w26, w2	// subtree, tmp979
	ldr	x2, [x7]	// tmp982,
	str	x2, [x6, 2344]	// tmp982, D.7305
	mov	x2, 0	// tmp982
.LVL333:
	.loc 4 27 62 view .LVU2643
	str	x3, [sp, 16]	// tmp980, %sfp
	mov	x28, x0	// u, tmp977
	mov	x25, x1	// v, tmp978
	.loc 4 29 5 is_stmt 1 view .LVU2644
.LVL334:
.LBB1360:
.LBI1360:
	.file 5 "src/ggm_tree.h"
	.loc 5 155 24 view .LVU2645
.LBB1361:
	.loc 5 156 5 view .LVU2646
.LBE1361:
.LBE1360:
// src/voles.c:27:                                   const ggm_tree_t ggm_tree) {
	.loc 4 27 62 is_stmt 0 view .LVU2647
	mov	x24, x4	// ggm_tree, tmp981
.LBB1365:
.LBB1362:
// src/ggm_tree.h:156:     return (subtree < PERK_PARAM_TAU1 ? PERK_PARAM_KAPPA1 : PERK_PARAM_KAPPA2);
	.loc 5 156 59 view .LVU2648
	cmp	w26, 7	// subtree,
	bls	.L56		//,
.LVL335:
	.loc 5 156 59 view .LVU2649
.LBE1362:
.LBE1365:
	.loc 4 30 5 is_stmt 1 view .LVU2650
	.loc 4 31 5 view .LVU2651
// src/voles.c:31:     unsigned const mu = (subtree < PERK_PARAM_TAU_PRIME ? PERK_PARAM_MU1 : PERK_PARAM_MU2);
	.loc 4 31 74 is_stmt 0 view .LVU2652
	cmp	w26, 21	// subtree,
	mov	w22, 12	// tmp885,
	csel	w22, wzr, w22, hi	// <retval>,, tmp885,
	mov	w0, 11	// iftmp.1_200,
.LVL336:
	.loc 4 31 74 view .LVU2653
	mov	w27, 512	// prephitmp_249,
	mov	w21, 2048	// N,
	str	w0, [sp, 64]	// iftmp.1_200, %sfp
.LVL337:
.L39:
	.loc 4 33 5 is_stmt 1 view .LVU2654
// src/voles.c:33:     perk_vole_data_t r[1 << (PERK_PARAM_KAPPA1 - 1U)] = {0};
	.loc 4 33 22 is_stmt 0 view .LVU2655
	add	x19, sp, 80	// tmp871,,
	mov	x2, 51200	//,
	mov	x0, x19	//, tmp871
	movk	x2, 0x8, lsl 16	//,,
	mov	w1, 0	//,
	bl	memset		//
.LVL338:
	.loc 4 37 5 is_stmt 1 view .LVU2656
.LBB1366:
	.loc 4 37 10 view .LVU2657
	.loc 4 37 28 discriminator 1 view .LVU2658
	add	w8, w26, 86016	// ivtmp.453, subtree,
	add	x23, x28, 1	// tmp484, u,
	lsl	w10, w27, 2	// _768, prephitmp_249,
	add	w9, w26, 66	// ivtmp.445, subtree,
	add	w8, w8, 4095	// ivtmp.453, ivtmp.453,
	sub	x2, x25, x23	// _542, v, tmp484
.LBE1366:
// src/voles.c:33:     perk_vole_data_t r[1 << (PERK_PARAM_KAPPA1 - 1U)] = {0};
	.loc 4 33 22 is_stmt 0 view .LVU2659
	mov	x27, x19	// ivtmp.443, tmp871
.LBB1476:
.LBB1367:
.LBB1368:
.LBB1369:
// src/ggm_tree.h:124:     return l_index + LEAVES_SEEDS_OFFSET;
	.loc 5 124 20 view .LVU2660
	mov	w3, w22	// <retval>, <retval>
	mov	x12, x19	// tmp871, tmp871
	mov	w22, w21	// N, N
.LVL339:
	.loc 5 124 20 view .LVU2661
	add	x11, sp, 573440	// tmp846,,
	mov	x21, x24	// ggm_tree, ggm_tree
.LBE1369:
.LBE1368:
.LBE1367:
.LBE1476:
// src/voles.c:33:     perk_vole_data_t r[1 << (PERK_PARAM_KAPPA1 - 1U)] = {0};
	.loc 4 33 22 view .LVU2662
	mov	w4, 0	// ivtmp.442,
.LBB1477:
.LBB1470:
.LBB1373:
.LBB1370:
// src/ggm_tree.h:124:     return l_index + LEAVES_SEEDS_OFFSET;
	.loc 5 124 20 view .LVU2663
	mov	w23, w10	// _768, _768
	mov	w24, w4	// ivtmp.442, ivtmp.442
.LVL340:
	.loc 5 124 20 view .LVU2664
	mov	w19, w8	// ivtmp.453, ivtmp.453
	mov	w26, w9	// ivtmp.445, ivtmp.445
.LVL341:
	.loc 5 124 20 view .LVU2665
	add	x20, sp, 361	// ivtmp.449,,
	add	x11, x11, 2128	// tmp846, tmp846,
	str	x11, [sp, 24]	// tmp846, %sfp
	stp	x2, x20, [sp, 32]	// _542, ivtmp.449, %sfp
.LVL342:
	.p2align 3,,7
.L44:
	.loc 5 124 20 view .LVU2666
.LBE1370:
.LBE1373:
// src/voles.c:38:         perk_vole_data_t u2 = {0};
	.loc 4 38 26 view .LVU2667
	mov	x2, 281	//,
	ldr	x0, [sp, 24]	//, %sfp
	mov	w1, 0	//,
	str	w3, [sp]	// <retval>, %sfp
.LVL343:
	.loc 4 38 9 is_stmt 1 view .LVU2668
	str	x12, [sp, 48]	// tmp871, %sfp
// src/voles.c:38:         perk_vole_data_t u2 = {0};
	.loc 4 38 26 is_stmt 0 view .LVU2669
	bl	memset		//
.LVL344:
	.loc 4 40 9 is_stmt 1 view .LVU2670
.LBB1374:
.LBI1374:
	.loc 5 114 24 view .LVU2671
.LBB1375:
	.loc 5 115 5 view .LVU2672
	.loc 5 117 5 view .LVU2673
// src/ggm_tree.h:117:     if (leaf < (1 << PERK_PARAM_KAPPA2)) {
	.loc 5 117 8 is_stmt 0 view .LVU2674
	ldr	x12, [sp, 48]	// tmp871, %sfp
	cmp	w24, 2047	// ivtmp.442,
	ldr	w3, [sp]	//, %sfp
	bhi	.L40		//,
	.loc 5 118 9 is_stmt 1 view .LVU2675
.LVL345:
	.loc 5 124 5 view .LVU2676
	.loc 5 124 5 is_stmt 0 view .LVU2677
.LBE1375:
.LBE1374:
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 21 discriminator 1 view .LVU2678
	mov	w5, 61373	//,
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 72 discriminator 1 view .LVU2679
	mov	w6, 61395	//,
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 21 discriminator 1 view .LVU2680
	add	w7, w26, w5	// tmp490, ivtmp.445,
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 72 discriminator 1 view .LVU2681
	add	w0, w26, w6	// tmp494, ivtmp.445,
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 21 discriminator 1 view .LVU2682
	mov	w1, 61417	//,
	add	w10, w26, w1	// tmp498, ivtmp.445,
.LBB1377:
.LBB1378:
// src/ggm_tree.h:118:         l_index = (leaf * PERK_PARAM_TAU) + subtree;
	.loc 5 118 17 view .LVU2683
	mov	w18, w26	// l_index, ivtmp.445
.LBE1378:
.LBE1377:
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 21 discriminator 1 view .LVU2684
	add	x2, x21, x7, lsl 5	// _5, ggm_tree, tmp490,
.LVL346:
.LBB1383:
.LBI1383:
	.loc 5 114 24 is_stmt 1 view .LVU2685
.LBB1384:
	.loc 5 115 5 view .LVU2686
	.loc 5 117 5 view .LVU2687
	.loc 5 118 9 view .LVU2688
	.loc 5 124 5 view .LVU2689
	.loc 5 124 5 is_stmt 0 view .LVU2690
.LBE1384:
.LBE1383:
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 72 discriminator 1 view .LVU2691
	add	x30, x21, x0, lsl 5	// _9, ggm_tree, tmp494,
.LVL347:
.LBB1386:
.LBI1368:
	.loc 5 114 24 is_stmt 1 view .LVU2692
.LBB1371:
	.loc 5 115 5 view .LVU2693
	.loc 5 117 5 view .LVU2694
	.loc 5 118 9 view .LVU2695
	.loc 5 124 5 view .LVU2696
	.loc 5 124 5 is_stmt 0 view .LVU2697
.LBE1371:
.LBE1386:
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 21 discriminator 1 view .LVU2698
	add	x13, x21, x10, lsl 5	// _13, ggm_tree, tmp498,
.LVL348:
.LBB1387:
.LBI1377:
	.loc 5 114 24 is_stmt 1 view .LVU2699
.LBB1379:
	.loc 5 115 5 view .LVU2700
	.loc 5 117 5 view .LVU2701
	.loc 5 118 9 view .LVU2702
.L41:
	.loc 5 124 5 view .LVU2703
	.loc 5 124 5 is_stmt 0 view .LVU2704
.LBE1379:
.LBE1387:
	.loc 4 43 9 is_stmt 1 view .LVU2705
	.loc 4 45 9 view .LVU2706
.LBB1388:
.LBI1388:
	.loc 3 63 20 view .LVU2707
.LBB1389:
	.loc 3 64 5 view .LVU2708
.LBE1389:
.LBE1388:
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 72 is_stmt 0 discriminator 1 view .LVU2709
	mov	w9, 61439	//,
	add	w8, w18, w9	// tmp511, l_index,
.LBB1393:
.LBB1390:
// src/vole_prg2_aes.h:64:     sig_perk_vole_PRG2(out[0], salt, seed4[0]);
	.loc 3 64 5 view .LVU2710
	ldr	x1, [sp, 16]	//, %sfp
.LBE1390:
.LBE1393:
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 72 discriminator 1 view .LVU2711
	add	x4, x21, x8, lsl 5	// _17, ggm_tree, tmp511,
.LBB1394:
.LBB1391:
// src/vole_prg2_aes.h:64:     sig_perk_vole_PRG2(out[0], salt, seed4[0]);
	.loc 3 64 5 view .LVU2712
	mov	x0, x27	//, ivtmp.443
.LBE1391:
.LBE1394:
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 72 discriminator 1 view .LVU2713
	str	x4, [sp]	// _17, %sfp
	stp	x30, x13, [sp, 48]	// _9, _13, %sfp
	str	w3, [sp, 68]	// <retval>, %sfp
	str	x12, [sp, 72]	// tmp871, %sfp
.LBB1395:
.LBB1392:
// src/vole_prg2_aes.h:64:     sig_perk_vole_PRG2(out[0], salt, seed4[0]);
	.loc 3 64 5 view .LVU2714
	bl	sig_perk_vole_PRG2		//
.LVL349:
	.loc 3 65 5 is_stmt 1 view .LVU2715
	ldr	x1, [sp, 16]	//, %sfp
	mov	x0, x28	//, u
	ldr	x2, [sp, 48]	// _9, %sfp
	bl	sig_perk_vole_PRG2		//
.LVL350:
	.loc 3 66 5 view .LVU2716
	ldr	x1, [sp, 16]	//, %sfp
	mov	x0, x20	//, ivtmp.449
	ldr	x2, [sp, 56]	// _13, %sfp
	bl	sig_perk_vole_PRG2		//
.LVL351:
	.loc 3 67 5 view .LVU2717
	ldp	x1, x0, [sp, 16]	//,, %sfp
	ldr	x2, [sp]	//, %sfp
	bl	sig_perk_vole_PRG2		//
.LVL352:
	.loc 3 67 5 is_stmt 0 view .LVU2718
.LBE1392:
.LBE1395:
	.loc 4 47 9 is_stmt 1 view .LVU2719
.LBB1396:
.LBI1396:
	.file 6 "src/voles.h"
	.loc 6 26 20 view .LVU2720
	.loc 6 28 5 view .LVU2721
.LBB1397:
	.loc 6 28 10 view .LVU2722
	.loc 6 28 28 discriminator 1 view .LVU2723
	ldr	x11, [sp, 32]	// _542, %sfp
	ldr	x12, [sp, 72]	// tmp871, %sfp
	ldr	w3, [sp, 68]	//, %sfp
	cmp	x11, 14	// _542,
	bls	.L58		//,
.LVL353:
	.loc 6 29 9 view .LVU2724
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2725
	ldr	q0, [x28]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D)]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2726
	ldp	q17, q16, [x25]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D)]
	ldp	q15, q14, [x25, 32]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 32B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2727
	eor	v17.16b, v17.16b, v0.16b	// vect__81.324, vect__81.324, vect__99.371
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2728
	ldp	q13, q12, [x25, 64]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 64B]
	ldp	q11, q10, [x25, 96]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 96B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2729
	str	q17, [x25]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D)]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2730
	.loc 6 28 28 discriminator 1 view .LVU2731
	.loc 6 29 9 view .LVU2732
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2733
	ldr	q1, [x28, 16]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 16B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2734
	ldp	q9, q8, [x25, 128]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 128B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2735
	eor	v16.16b, v16.16b, v1.16b	// vect__81.324, vect__81.324, vect__99.371
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2736
	ldr	q7, [x25, 160]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 160B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2737
	str	q16, [x25, 16]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 16B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2738
	.loc 6 28 28 discriminator 1 view .LVU2739
	.loc 6 29 9 view .LVU2740
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2741
	ldr	q2, [x28, 32]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 32B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2742
	eor	v15.16b, v15.16b, v2.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q15, [x25, 32]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 32B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2743
	.loc 6 28 28 discriminator 1 view .LVU2744
	.loc 6 29 9 view .LVU2745
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2746
	ldr	q3, [x28, 48]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 48B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2747
	eor	v14.16b, v14.16b, v3.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q14, [x25, 48]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 48B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2748
	.loc 6 28 28 discriminator 1 view .LVU2749
	.loc 6 29 9 view .LVU2750
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2751
	ldr	q4, [x28, 64]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 64B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2752
	eor	v13.16b, v13.16b, v4.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q13, [x25, 64]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 64B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2753
	.loc 6 28 28 discriminator 1 view .LVU2754
	.loc 6 29 9 view .LVU2755
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2756
	ldr	q5, [x28, 80]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 80B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2757
	eor	v12.16b, v12.16b, v5.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q12, [x25, 80]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 80B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2758
	.loc 6 28 28 discriminator 1 view .LVU2759
	.loc 6 29 9 view .LVU2760
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2761
	ldr	q6, [x28, 96]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 96B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2762
	eor	v11.16b, v11.16b, v6.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q11, [x25, 96]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 96B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2763
	.loc 6 28 28 discriminator 1 view .LVU2764
	.loc 6 29 9 view .LVU2765
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2766
	ldr	q18, [x28, 112]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 112B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2767
	eor	v10.16b, v10.16b, v18.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q10, [x25, 112]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 112B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2768
	.loc 6 28 28 discriminator 1 view .LVU2769
	.loc 6 29 9 view .LVU2770
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2771
	ldr	q19, [x28, 128]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 128B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2772
	eor	v9.16b, v9.16b, v19.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q9, [x25, 128]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 128B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2773
	.loc 6 28 28 discriminator 1 view .LVU2774
	.loc 6 29 9 view .LVU2775
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2776
	ldr	q20, [x28, 144]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 144B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2777
	eor	v8.16b, v8.16b, v20.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q8, [x25, 144]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 144B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2778
	.loc 6 28 28 discriminator 1 view .LVU2779
	.loc 6 29 9 view .LVU2780
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2781
	ldr	q21, [x28, 160]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 160B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2782
	eor	v7.16b, v7.16b, v21.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q7, [x25, 160]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 160B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2783
	.loc 6 28 28 discriminator 1 view .LVU2784
	.loc 6 29 9 view .LVU2785
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 is_stmt 0 view .LVU2786
	ldr	d27, [x25, 272]	// vect__427.335, MEM <vector(8) unsigned char> [(uint8_t *)v_49(D) + 272B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2787
	ldr	q28, [x28, 176]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 176B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2788
	ldp	q22, q23, [x25, 176]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 176B]
	ldp	q24, q25, [x25, 208]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 208B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2789
	eor	v6.16b, v22.16b, v28.16b	// vect__81.324, vect__81.324, vect__99.371
	ldrb	w14, [x25, 280]	//, MEM[(uint8_t *)v_49(D) + 280B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2790
	ldr	q26, [x25, 240]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 240B]
	ldr	q30, [x25, 256]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 256B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2791
	str	q6, [x25, 176]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 176B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2792
	.loc 6 28 28 discriminator 1 view .LVU2793
	.loc 6 29 9 view .LVU2794
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2795
	ldr	q29, [x28, 192]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 192B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2796
	eor	v5.16b, v23.16b, v29.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q5, [x25, 192]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 192B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2797
	.loc 6 28 28 discriminator 1 view .LVU2798
	.loc 6 29 9 view .LVU2799
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2800
	ldr	q31, [x28, 208]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 208B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2801
	eor	v4.16b, v24.16b, v31.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q4, [x25, 208]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 208B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2802
	.loc 6 28 28 discriminator 1 view .LVU2803
	.loc 6 29 9 view .LVU2804
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2805
	ldr	q0, [x28, 224]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 224B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2806
	eor	v3.16b, v25.16b, v0.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q3, [x25, 224]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 224B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2807
	.loc 6 28 28 discriminator 1 view .LVU2808
	.loc 6 29 9 view .LVU2809
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2810
	ldr	q1, [x28, 240]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 240B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2811
	eor	v2.16b, v26.16b, v1.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q2, [x25, 240]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 240B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2812
	.loc 6 28 28 discriminator 1 view .LVU2813
	.loc 6 29 9 view .LVU2814
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2815
	ldr	q18, [x28, 256]	// vect__99.371, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 256B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2816
	eor	v1.16b, v30.16b, v18.16b	// vect__81.324, vect__81.324, vect__99.371
	str	q1, [x25, 256]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 256B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2817
	.loc 6 28 28 discriminator 1 view .LVU2818
	.loc 6 29 9 view .LVU2819
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2820
	ldr	d19, [x28, 272]	// vect__563.382, MEM <const vector(8) unsigned char> [(const uint8_t *)u_47(D) + 272B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2821
	eor	v0.8b, v27.8b, v19.8b	// vect__427.335, vect__427.335, vect__563.382
	str	d0, [x25, 272]	// vect__427.335, MEM <vector(8) unsigned char> [(uint8_t *)v_49(D) + 272B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2822
	.loc 6 28 28 discriminator 1 view .LVU2823
.LVL354:
	.loc 6 29 9 view .LVU2824
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2825
	ldrb	w15, [x28, 280]	//, MEM[(const uint8_t *)u_47(D) + 280B]
	eor	w0, w14, w15	// tmp570, MEM[(uint8_t *)v_49(D) + 280B], MEM[(const uint8_t *)u_47(D) + 280B]
	strb	w0, [x25, 280]	// tmp570, MEM[(uint8_t *)v_49(D) + 280B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2826
.LVL355:
	.loc 6 28 28 discriminator 1 view .LVU2827
.L43:
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2828
.LBE1397:
.LBE1396:
.LBB1399:
.LBB1400:
	.loc 6 29 9 is_stmt 1 view .LVU2829
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 is_stmt 0 view .LVU2830
	ldp	q22, q21, [x27, 32]	// vect__89.346, vect__89.346, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 32B]
.LBE1400:
.LBE1399:
.LBB1413:
.LBB1414:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2831
	add	x17, sp, 573440	// tmp1075,,
.LBE1414:
.LBE1413:
.LBB1428:
.LBB1401:
	ldp	q29, q28, [x28, 32]	// vect__91.349, vect__91.349, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 32B]
.LBE1401:
.LBE1428:
.LBB1429:
.LBB1415:
	add	x17, x17, 80	// tmp1075, tmp1075,
.LBE1415:
.LBE1429:
.LBB1430:
.LBB1402:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2832
	ldp	q24, q23, [x27]	// vect__89.346, vect__89.346, MEM <vector(16) unsigned char> [(uint8_t *)_19]
.LBE1402:
.LBE1430:
.LBB1431:
.LBB1416:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2833
	add	x13, sp, 573440	// tmp1084,,
.LBE1416:
.LBE1431:
.LBB1432:
.LBB1403:
	ldp	q31, q30, [x28]	// vect__91.349, vect__91.349, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D)]
.LBE1403:
.LBE1432:
.LBB1433:
.LBB1417:
	add	x13, x13, 80	// tmp1084, tmp1084,
.LBE1417:
.LBE1433:
.LBB1434:
.LBB1404:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2834
	ldp	q27, q26, [x27, 64]	// vect__89.346, vect__89.346, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 64B]
.LBE1404:
.LBE1434:
.LBE1470:
// src/voles.c:37:     for (unsigned i = 0; i < N / 4; i++) {
	.loc 4 37 28 discriminator 1 view .LVU2835
	add	w24, w24, 4	// ivtmp.442, ivtmp.442,
.LBB1471:
.LBB1435:
.LBB1405:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2836
	ldp	q20, q19, [x28, 64]	// vect__91.349, vect__91.349, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 64B]
.LBE1405:
.LBE1435:
.LBE1471:
// src/voles.c:37:     for (unsigned i = 0; i < N / 4; i++) {
	.loc 4 37 28 discriminator 1 view .LVU2837
	add	w26, w26, 88	// ivtmp.445, ivtmp.445,
.LBB1472:
.LBB1436:
.LBB1406:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2838
	eor	v22.16b, v22.16b, v29.16b	// vect__92.350, vect__89.346, vect__91.349
.LBE1406:
.LBE1436:
.LBE1472:
// src/voles.c:37:     for (unsigned i = 0; i < N / 4; i++) {
	.loc 4 37 28 discriminator 1 view .LVU2839
	add	w19, w19, 32	// ivtmp.453, ivtmp.453,
.LBB1473:
.LBB1437:
.LBB1407:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2840
	eor	v21.16b, v21.16b, v28.16b	// vect__92.350, vect__89.346, vect__91.349
	eor	v24.16b, v24.16b, v31.16b	// vect__92.350, vect__89.346, vect__91.349
	eor	v23.16b, v23.16b, v30.16b	// vect__92.350, vect__89.346, vect__91.349
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2841
	ldr	q18, [x27, 96]	// vect__89.346, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 96B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2842
	stp	q22, q21, [x27, 32]	// vect__92.350, vect__92.350, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 32B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2843
	ldr	q25, [x28, 96]	// vect__91.349, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 96B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2844
	stp	q24, q23, [x27]	// vect__92.350, vect__92.350, MEM <vector(16) unsigned char> [(uint8_t *)_19]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2845
	.loc 6 28 28 discriminator 1 view .LVU2846
	.loc 6 29 9 view .LVU2847
	.loc 6 28 57 discriminator 3 view .LVU2848
	.loc 6 28 28 discriminator 1 view .LVU2849
	.loc 6 29 9 view .LVU2850
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2851
	ldr	q22, [x28, 112]	// tmp1072, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 112B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2852
	ldr	q31, [x28, 128]	// vect__91.349, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 128B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2853
	eor	v27.16b, v27.16b, v20.16b	// vect__92.350, vect__89.346, vect__91.349
	ldp	q28, q20, [x27, 112]	// tmp1071, tmp1073, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 112B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2854
	ldr	q30, [x27, 144]	// vect__89.346, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 144B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2855
	ldr	q24, [x28, 144]	// vect__91.349, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 144B]
	ldr	q29, [x28, 160]	// vect__91.349, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 160B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2856
	eor	v26.16b, v26.16b, v19.16b	// vect__92.350, vect__89.346, vect__91.349
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2857
	ldr	q19, [x27, 160]	// vect__89.346, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 160B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2858
	eor	v18.16b, v18.16b, v25.16b	// vect__92.350, vect__89.346, vect__91.349
	eor	v21.16b, v28.16b, v22.16b	// vect__92.350, tmp1071, tmp1072
	stp	q27, q26, [x27, 64]	// vect__92.350, vect__92.350, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 64B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2859
	.loc 6 28 28 discriminator 1 view .LVU2860
	.loc 6 29 9 view .LVU2861
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2862
	eor	v25.16b, v20.16b, v31.16b	// vect__92.350, tmp1073, vect__91.349
	eor	v23.16b, v19.16b, v29.16b	// vect__92.350, vect__89.346, vect__91.349
	str	q18, [x27, 96]	// vect__92.350, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 96B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2863
	.loc 6 28 28 discriminator 1 view .LVU2864
	.loc 6 29 9 view .LVU2865
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2866
	eor	v27.16b, v30.16b, v24.16b	// vect__92.350, vect__89.346, vect__91.349
	stp	q21, q25, [x27, 112]	// vect__92.350, vect__92.350, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 112B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2867
	.loc 6 28 28 discriminator 1 view .LVU2868
	.loc 6 29 9 view .LVU2869
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2870
	stp	q27, q23, [x27, 144]	// vect__92.350, vect__92.350, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 144B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2871
	.loc 6 28 28 discriminator 1 view .LVU2872
	.loc 6 29 9 view .LVU2873
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 is_stmt 0 view .LVU2874
	ldr	d24, [x27, 272]	// vect__480.357, MEM <vector(8) unsigned char> [(uint8_t *)_19 + 272B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2875
	ldp	q27, q23, [x28, 176]	// vect__91.349, vect__91.349, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 176B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2876
	ldp	q25, q31, [x27, 176]	// vect__89.346, vect__89.346, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 176B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2877
	ldr	d26, [x28, 272]	// vect__482.360, MEM <const vector(8) unsigned char> [(const uint8_t *)u_47(D) + 272B]
	ldp	q22, q21, [x28, 208]	// vect__91.349, vect__91.349, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 208B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2878
	eor	v25.16b, v25.16b, v27.16b	// vect__92.350, vect__89.346, vect__91.349
	ldrb	w2, [x28, 280]	//, MEM[(const uint8_t *)u_47(D) + 280B]
	eor	v31.16b, v31.16b, v23.16b	// vect__92.350, vect__89.346, vect__91.349
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2879
	ldp	q30, q29, [x27, 208]	// vect__89.346, vect__89.346, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 208B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2880
	eor	v24.8b, v24.8b, v26.8b	// vect__483.361, vect__480.357, vect__482.360
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU2881
	ldp	q20, q19, [x27, 240]	// vect__89.346, vect__89.346, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 240B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2882
	stp	q25, q31, [x27, 176]	// vect__92.350, vect__92.350, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 176B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2883
	.loc 6 28 28 discriminator 1 view .LVU2884
	.loc 6 29 9 view .LVU2885
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2886
	ldr	q28, [x28, 240]	// vect__91.349, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 240B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2887
	str	d24, [x27, 272]	// vect__483.361, MEM <vector(8) unsigned char> [(uint8_t *)_19 + 272B]
	ldr	q23, [x28, 256]	// tmp1082, MEM <const vector(16) unsigned char> [(const uint8_t *)u_47(D) + 256B]
.LBE1407:
.LBE1437:
.LBB1438:
.LBB1418:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2888
	ldr	q18, [x17, 2048]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2]
	ldr	q27, [x17, 2064]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 16B]
	ldr	q26, [x17, 2080]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 32B]
	ldr	q25, [x17, 2096]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 48B]
.LBE1418:
.LBE1438:
.LBB1439:
.LBB1408:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2889
	eor	v30.16b, v30.16b, v22.16b	// vect__92.350, vect__89.346, vect__91.349
	eor	v29.16b, v29.16b, v21.16b	// vect__92.350, vect__89.346, vect__91.349
	eor	v20.16b, v20.16b, v28.16b	// vect__92.350, vect__89.346, vect__91.349
	eor	v19.16b, v19.16b, v23.16b	// vect__92.350, vect__89.346, tmp1082
.LBE1408:
.LBE1439:
.LBB1440:
.LBB1419:
	eor	v17.16b, v17.16b, v18.16b	// vect__84.328, vect__81.324, vect__83.327
	eor	v16.16b, v16.16b, v27.16b	// vect__84.328, vect__81.324, vect__83.327
.LBE1419:
.LBE1440:
.LBB1441:
.LBB1409:
	stp	q30, q29, [x27, 208]	// vect__92.350, vect__92.350, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 208B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2890
	.loc 6 28 28 discriminator 1 view .LVU2891
	.loc 6 29 9 view .LVU2892
.LBE1409:
.LBE1441:
.LBB1442:
.LBB1420:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2893
	eor	v15.16b, v15.16b, v26.16b	// vect__84.328, vect__81.324, vect__83.327
.LBE1420:
.LBE1442:
.LBB1443:
.LBB1410:
	str	q20, [x27, 240]	// vect__92.350, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 240B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2894
	.loc 6 28 28 discriminator 1 view .LVU2895
	.loc 6 29 9 view .LVU2896
.LBE1410:
.LBE1443:
.LBB1444:
.LBB1421:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2897
	eor	v14.16b, v14.16b, v25.16b	// vect__84.328, vect__81.324, vect__83.327
.LBE1421:
.LBE1444:
.LBB1445:
.LBB1411:
	str	q19, [x27, 256]	// vect__92.350, MEM <vector(16) unsigned char> [(uint8_t *)_19 + 256B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2898
	.loc 6 28 28 discriminator 1 view .LVU2899
	.loc 6 29 9 view .LVU2900
	.loc 6 28 57 discriminator 3 view .LVU2901
	.loc 6 28 28 discriminator 1 view .LVU2902
.LVL356:
	.loc 6 29 9 view .LVU2903
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2904
	ldrb	w18, [x20, -1]	//, MEM[(uint8_t *)_21 + -1B]
.LBE1411:
.LBE1445:
.LBB1446:
.LBB1422:
	stp	q17, q16, [x25]	// vect__84.328, vect__84.328, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D)]
.LBE1422:
.LBE1446:
.LBE1473:
// src/voles.c:37:     for (unsigned i = 0; i < N / 4; i++) {
	.loc 4 37 28 discriminator 1 view .LVU2905
	add	x27, x27, 562	// ivtmp.443, ivtmp.443,
.LVL357:
.LBB1474:
.LBB1447:
.LBB1412:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2906
	eor	w30, w18, w2	// tmp632, MEM[(uint8_t *)_21 + -1B], MEM[(const uint8_t *)u_47(D) + 280B]
	strb	w30, [x20, -1]	// tmp632, MEM[(uint8_t *)_21 + -1B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2907
.LVL358:
	.loc 6 28 28 discriminator 1 view .LVU2908
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2909
.LBE1412:
.LBE1447:
.LBB1448:
.LBB1423:
	.loc 6 29 9 is_stmt 1 view .LVU2910
	.loc 6 28 57 discriminator 3 view .LVU2911
	.loc 6 28 28 discriminator 1 view .LVU2912
	.loc 6 29 9 view .LVU2913
	.loc 6 28 57 discriminator 3 view .LVU2914
	.loc 6 28 28 discriminator 1 view .LVU2915
	.loc 6 29 9 view .LVU2916
	.loc 6 28 57 discriminator 3 view .LVU2917
	.loc 6 28 28 discriminator 1 view .LVU2918
	.loc 6 29 9 view .LVU2919
	.loc 6 28 57 discriminator 3 view .LVU2920
	.loc 6 28 28 discriminator 1 view .LVU2921
	.loc 6 29 9 view .LVU2922
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2923
	stp	q15, q14, [x25, 32]	// vect__84.328, vect__84.328, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 32B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2924
	ldr	q31, [x13, 2112]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 64B]
	ldr	q30, [x13, 2128]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 80B]
	ldr	q29, [x13, 2144]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 96B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2925
	eor	v13.16b, v13.16b, v31.16b	// vect__84.328, vect__81.324, vect__83.327
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2926
	ldr	d14, [x13, 2320]	// vect__429.338, MEM <const vector(8) unsigned char> [(const uint8_t *)&u2 + 272B]
	ldr	q28, [x13, 2160]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 112B]
	ldr	q24, [x13, 2176]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 128B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2927
	str	q13, [sp]	// vect__84.328, %sfp
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2928
	ldrb	w5, [x13, 2328]	// _454, MEM[(const uint8_t *)&u2 + 280B]
.LBE1423:
.LBE1448:
.LBB1449:
.LBB1450:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2929
	ldr	q13, [x20]	// tmp1113, MEM <vector(16) unsigned char> [(uint8_t *)_21]
.LBE1450:
.LBE1449:
.LBB1455:
.LBB1424:
	eor	w9, w5, w0	// tmp671, _454, MEM[(uint8_t *)v_49(D) + 280B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2930
	ldr	q23, [x13, 2192]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 144B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2931
	strb	w9, [x25, 280]	// tmp671, MEM[(uint8_t *)v_49(D) + 280B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2932
	ldr	q22, [x13, 2208]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 160B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2933
	eor	v0.8b, v0.8b, v14.8b	// vect__430.339, vect__427.335, vect__429.338
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2934
	ldr	q21, [x13, 2224]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 176B]
	ldr	q20, [x13, 2240]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 192B]
	ldr	q19, [x13, 2256]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 208B]
	ldr	q17, [x13, 2272]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 224B]
	ldr	q16, [x13, 2288]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 240B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2935
	eor	v12.16b, v12.16b, v30.16b	// vect__84.328, vect__81.324, vect__83.327
	eor	v11.16b, v11.16b, v29.16b	// vect__84.328, vect__81.324, vect__83.327
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2936
	ldr	q15, [x13, 2304]	// vect__83.327, MEM <const vector(16) unsigned char> [(const uint8_t *)&u2 + 256B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2937
	eor	v10.16b, v10.16b, v28.16b	// vect__84.328, vect__81.324, vect__83.327
	eor	v9.16b, v9.16b, v24.16b	// vect__84.328, vect__81.324, vect__83.327
	stp	q12, q11, [x25, 80]	// vect__84.328, vect__84.328, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 80B]
	ldr	q12, [sp]	// vect__84.328, %sfp
	eor	v8.16b, v8.16b, v23.16b	// vect__84.328, vect__81.324, vect__83.327
	stp	q10, q9, [x25, 112]	// vect__84.328, vect__84.328, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 112B]
	eor	v7.16b, v7.16b, v22.16b	// vect__84.328, vect__81.324, vect__83.327
	str	q12, [x25, 64]	// vect__84.328, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 64B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2938
	.loc 6 28 28 discriminator 1 view .LVU2939
	.loc 6 29 9 view .LVU2940
	.loc 6 28 57 discriminator 3 view .LVU2941
	.loc 6 28 28 discriminator 1 view .LVU2942
	.loc 6 29 9 view .LVU2943
	.loc 6 28 57 discriminator 3 view .LVU2944
	.loc 6 28 28 discriminator 1 view .LVU2945
	.loc 6 29 9 view .LVU2946
	.loc 6 28 57 discriminator 3 view .LVU2947
	.loc 6 28 28 discriminator 1 view .LVU2948
	.loc 6 29 9 view .LVU2949
	.loc 6 28 57 discriminator 3 view .LVU2950
	.loc 6 28 28 discriminator 1 view .LVU2951
	.loc 6 29 9 view .LVU2952
	.loc 6 28 57 discriminator 3 view .LVU2953
	.loc 6 28 28 discriminator 1 view .LVU2954
	.loc 6 29 9 view .LVU2955
	.loc 6 28 57 discriminator 3 view .LVU2956
	.loc 6 28 28 discriminator 1 view .LVU2957
	.loc 6 29 9 view .LVU2958
	.loc 6 28 57 discriminator 3 view .LVU2959
	.loc 6 28 28 discriminator 1 view .LVU2960
	.loc 6 29 9 view .LVU2961
	.loc 6 28 57 discriminator 3 view .LVU2962
	.loc 6 28 28 discriminator 1 view .LVU2963
	.loc 6 29 9 view .LVU2964
	.loc 6 28 57 discriminator 3 view .LVU2965
	.loc 6 28 28 discriminator 1 view .LVU2966
	.loc 6 29 9 view .LVU2967
	.loc 6 28 57 discriminator 3 view .LVU2968
	.loc 6 28 28 discriminator 1 view .LVU2969
	.loc 6 29 9 view .LVU2970
	.loc 6 28 57 discriminator 3 view .LVU2971
	.loc 6 28 28 discriminator 1 view .LVU2972
	.loc 6 29 9 view .LVU2973
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2974
	eor	v6.16b, v6.16b, v21.16b	// vect__84.328, vect__81.324, vect__83.327
	eor	v5.16b, v5.16b, v20.16b	// vect__84.328, vect__81.324, vect__83.327
	eor	v4.16b, v4.16b, v19.16b	// vect__84.328, vect__81.324, vect__83.327
	stp	q8, q7, [x25, 144]	// vect__84.328, vect__84.328, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 144B]
	eor	v3.16b, v3.16b, v17.16b	// vect__84.328, vect__81.324, vect__83.327
	eor	v2.16b, v2.16b, v16.16b	// vect__84.328, vect__81.324, vect__83.327
	stp	q6, q5, [x25, 176]	// vect__84.328, vect__84.328, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 176B]
.LBE1424:
.LBE1455:
.LBB1456:
.LBB1451:
	eor	v18.16b, v13.16b, v18.16b	// vect__76.306, tmp1113, vect__83.327
.LBE1451:
.LBE1456:
.LBB1457:
.LBB1425:
	eor	v1.16b, v1.16b, v15.16b	// vect__84.328, vect__81.324, vect__83.327
	stp	q4, q3, [x25, 208]	// vect__84.328, vect__84.328, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 208B]
	str	q2, [x25, 240]	// vect__84.328, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 240B]
.LBE1425:
.LBE1457:
.LBB1458:
.LBB1452:
	str	q18, [x20]	// vect__76.306, MEM <vector(16) unsigned char> [(uint8_t *)_21]
.LBE1452:
.LBE1458:
.LBB1459:
.LBB1426:
	str	q1, [x25, 256]	// vect__84.328, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 256B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2975
	.loc 6 28 28 discriminator 1 view .LVU2976
	.loc 6 29 9 view .LVU2977
.LBE1426:
.LBE1459:
.LBB1460:
.LBB1453:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 is_stmt 0 view .LVU2978
	ldp	q18, q13, [x20, 16]	// vect__73.302, vect__73.302, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 16B]
.LBE1453:
.LBE1460:
.LBB1461:
.LBB1427:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2979
	str	d0, [x25, 272]	// vect__430.339, MEM <vector(8) unsigned char> [(uint8_t *)v_49(D) + 272B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2980
	.loc 6 28 28 discriminator 1 view .LVU2981
.LVL359:
	.loc 6 29 9 view .LVU2982
	.loc 6 28 57 discriminator 3 view .LVU2983
	.loc 6 28 28 discriminator 1 view .LVU2984
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2985
.LBE1427:
.LBE1461:
.LBB1462:
.LBB1454:
	.loc 6 29 9 is_stmt 1 view .LVU2986
	.loc 6 28 57 discriminator 3 view .LVU2987
	.loc 6 28 28 discriminator 1 view .LVU2988
	.loc 6 29 9 view .LVU2989
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 is_stmt 0 view .LVU2990
	ldp	q12, q11, [x20, 48]	// vect__73.302, vect__73.302, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 48B]
	ldp	q10, q9, [x20, 80]	// vect__73.302, vect__73.302, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 80B]
	ldp	q8, q7, [x20, 112]	// vect__73.302, vect__73.302, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 112B]
	ldp	q6, q5, [x20, 144]	// vect__73.302, vect__73.302, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 144B]
	ldp	q4, q3, [x20, 176]	// vect__73.302, vect__73.302, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 176B]
	ldp	q2, q1, [x20, 208]	// vect__73.302, vect__73.302, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 208B]
	ldr	q0, [x20, 240]	// vect__73.302, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 240B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2991
	eor	v27.16b, v18.16b, v27.16b	// vect__76.306, vect__73.302, vect__83.327
	ldr	q18, [x20, 256]	// tmp1114, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 256B]
	eor	v26.16b, v13.16b, v26.16b	// vect__76.306, vect__73.302, vect__83.327
	eor	v25.16b, v12.16b, v25.16b	// vect__76.306, vect__73.302, vect__83.327
	eor	v31.16b, v11.16b, v31.16b	// vect__76.306, vect__73.302, vect__83.327
	eor	v30.16b, v10.16b, v30.16b	// vect__76.306, vect__73.302, vect__83.327
	eor	v29.16b, v9.16b, v29.16b	// vect__76.306, vect__73.302, vect__83.327
	stp	q27, q26, [x20, 16]	// vect__76.306, vect__76.306, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 16B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2992
	.loc 6 28 28 discriminator 1 view .LVU2993
	.loc 6 29 9 view .LVU2994
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2995
	eor	v28.16b, v8.16b, v28.16b	// vect__76.306, vect__73.302, vect__83.327
	stp	q25, q31, [x20, 48]	// vect__76.306, vect__76.306, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 48B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2996
	.loc 6 28 28 discriminator 1 view .LVU2997
	.loc 6 29 9 view .LVU2998
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2999
	eor	v24.16b, v7.16b, v24.16b	// vect__76.306, vect__73.302, vect__83.327
	stp	q30, q29, [x20, 80]	// vect__76.306, vect__76.306, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 80B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3000
	.loc 6 28 28 discriminator 1 view .LVU3001
	.loc 6 29 9 view .LVU3002
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3003
	eor	v23.16b, v6.16b, v23.16b	// vect__76.306, vect__73.302, vect__83.327
	eor	v22.16b, v5.16b, v22.16b	// vect__76.306, vect__73.302, vect__83.327
	eor	v21.16b, v4.16b, v21.16b	// vect__76.306, vect__73.302, vect__83.327
	stp	q28, q24, [x20, 112]	// vect__76.306, vect__76.306, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 112B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3004
	.loc 6 28 28 discriminator 1 view .LVU3005
	.loc 6 29 9 view .LVU3006
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3007
	eor	v20.16b, v3.16b, v20.16b	// vect__76.306, vect__73.302, vect__83.327
	eor	v19.16b, v2.16b, v19.16b	// vect__76.306, vect__73.302, vect__83.327
	stp	q23, q22, [x20, 144]	// vect__76.306, vect__76.306, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 144B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3008
	.loc 6 28 28 discriminator 1 view .LVU3009
	.loc 6 29 9 view .LVU3010
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3011
	eor	v17.16b, v1.16b, v17.16b	// vect__76.306, vect__73.302, vect__83.327
	eor	v16.16b, v0.16b, v16.16b	// vect__76.306, vect__73.302, vect__83.327
	stp	q21, q20, [x20, 176]	// vect__76.306, vect__76.306, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 176B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3012
	.loc 6 28 28 discriminator 1 view .LVU3013
	.loc 6 29 9 view .LVU3014
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3015
	eor	v15.16b, v18.16b, v15.16b	// vect__76.306, tmp1114, vect__83.327
	stp	q19, q17, [x20, 208]	// vect__76.306, vect__76.306, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 208B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3016
	.loc 6 28 28 discriminator 1 view .LVU3017
	.loc 6 29 9 view .LVU3018
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3019
	str	q16, [x20, 240]	// vect__76.306, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 240B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3020
	.loc 6 28 28 discriminator 1 view .LVU3021
	.loc 6 29 9 view .LVU3022
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3023
	str	q15, [x20, 256]	// vect__76.306, MEM <vector(16) unsigned char> [(uint8_t *)_21 + 256B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3024
	.loc 6 28 28 discriminator 1 view .LVU3025
	.loc 6 29 9 view .LVU3026
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 is_stmt 0 view .LVU3027
	ldr	d13, [x20, 272]	// vect__360.313, MEM <vector(8) unsigned char> [(uint8_t *)_21 + 272B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3028
	ldrb	w8, [x20, 280]	//, MEM[(uint8_t *)_21 + 280B]
	eor	v14.8b, v13.8b, v14.8b	// vect__363.317, vect__360.313, vect__429.338
	eor	w6, w5, w8	// tmp710, _454, MEM[(uint8_t *)_21 + 280B]
	strb	w6, [x20, 280]	// tmp710, MEM[(uint8_t *)_21 + 280B]
	str	d14, [x20, 272]	// vect__363.317, MEM <vector(8) unsigned char> [(uint8_t *)_21 + 272B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3029
	.loc 6 28 28 discriminator 1 view .LVU3030
.LVL360:
	.loc 6 29 9 view .LVU3031
	.loc 6 28 57 discriminator 3 view .LVU3032
	.loc 6 28 28 discriminator 1 view .LVU3033
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU3034
.LBE1454:
.LBE1462:
.LBE1474:
	.loc 4 37 38 is_stmt 1 discriminator 3 view .LVU3035
	.loc 4 37 28 discriminator 1 view .LVU3036
	add	x20, x20, 562	// ivtmp.449, ivtmp.449,
	cmp	w24, w23	// ivtmp.442, _768
	bne	.L44		//,
	mov	w21, w22	// N, N
.LVL361:
	.loc 4 37 28 is_stmt 0 discriminator 1 view .LVU3037
	mov	x23, x12	// tmp871, tmp871
	mov	w22, w3	// <retval>, <retval>
	add	x1, x25, 281	// ivtmp.427, v,
.LBE1477:
.LBB1478:
// src/voles.c:53:     for (unsigned j = 1; j < k; j++) {
	.loc 4 53 19 view .LVU3038
	mov	w26, 1	// j,
	mov	x24, -281	// tmp886,
.L46:
.LVL362:
.LBB1479:
	.loc 4 54 9 is_stmt 1 view .LVU3039
// src/voles.c:54:         unsigned const Ndiv2tothejplus1 = (N / (1 << (j + 1)));
	.loc 4 54 57 is_stmt 0 view .LVU3040
	add	w26, w26, 1	// j, j,
.LVL363:
// src/voles.c:54:         unsigned const Ndiv2tothejplus1 = (N / (1 << (j + 1)));
	.loc 4 54 24 view .LVU3041
	lsr	w3, w21, w26	// Ndiv2tothejplus1, N, j
.LVL364:
	.loc 4 55 9 is_stmt 1 view .LVU3042
.LBB1480:
	.loc 4 55 14 view .LVU3043
	.loc 4 55 32 discriminator 1 view .LVU3044
	cbz	w3, .L50	// Ndiv2tothejplus1,
.LVL365:
	.loc 4 55 32 is_stmt 0 discriminator 1 view .LVU3045
	uxtw	x12, w3	// Ndiv2tothejplus1, Ndiv2tothejplus1
	ldrb	w4, [x1, 280]	//, MEM[(uint8_t *)_557 + 280B]
	ldp	q19, q14, [x1]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557]
	mov	x2, x23	// ivtmp.416, tmp871
	mul	x7, x12, x24	// tmp713, Ndiv2tothejplus1, tmp886
	ldr	d15, [x1, 272]	// vect__128.291, MEM <vector(8) unsigned char> [(uint8_t *)_557 + 272B]
	ldp	q13, q12, [x1, 32]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 32B]
	sub	x19, x7, #1	// _448, tmp713,
	ldr	x0, [sp, 40]	// ivtmp.417, %sfp
	mov	x3, x23	// ivtmp.412, tmp871
.LVL366:
	.loc 4 55 32 discriminator 1 view .LVU3046
	ldp	q11, q10, [x1, 64]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 64B]
	mov	x6, -1	// ivtmp.413,
	ldp	q9, q8, [x1, 96]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 96B]
	ldp	q7, q6, [x1, 128]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 128B]
	ldp	q5, q4, [x1, 160]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 160B]
	ldp	q3, q2, [x1, 192]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 192B]
	ldp	q1, q0, [x1, 224]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 224B]
	ldr	q18, [x1, 256]	// vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 256B]
.LVL367:
	.p2align 3,,7
.L52:
	.loc 4 57 13 is_stmt 1 view .LVU3047
.LBB1481:
.LBI1481:
	.loc 6 26 20 view .LVU3048
	.loc 6 28 5 view .LVU3049
.LBB1482:
	.loc 6 28 10 view .LVU3050
	.loc 6 28 28 discriminator 1 view .LVU3051
	.loc 6 29 9 view .LVU3052
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3053
	ldp	q16, q31, [x0]	// MEM <const vector(16) unsigned char> [(const uint8_t *)_28], vect__144.283, MEM <const vector(16) unsigned char> [(const uint8_t *)_28]
	ldp	q30, q29, [x0, 32]	// vect__144.283, vect__144.283, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 32B]
	ldp	q28, q27, [x0, 64]	// vect__144.283, vect__144.283, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 64B]
	ldp	q26, q25, [x0, 96]	// vect__144.283, vect__144.283, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 96B]
	ldp	q24, q23, [x0, 128]	// vect__144.283, vect__144.283, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 128B]
	ldp	q22, q21, [x0, 160]	// vect__144.283, vect__144.283, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 160B]
	ldr	q20, [x0, 192]	// vect__144.283, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 192B]
	ldr	q17, [x0, 224]	// vect__144.283, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 224B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3054
	eor	v14.16b, v14.16b, v31.16b	// vect__142.280, vect__142.280, vect__144.283
	ldr	q31, [x0, 208]	// tmp1116, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 208B]
	eor	v13.16b, v13.16b, v30.16b	// vect__142.280, vect__142.280, vect__144.283
	ldr	q30, [x0, 240]	// tmp1117, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 240B]
	eor	v12.16b, v12.16b, v29.16b	// vect__142.280, vect__142.280, vect__144.283
	eor	v11.16b, v11.16b, v28.16b	// vect__142.280, vect__142.280, vect__144.283
	eor	v19.16b, v19.16b, v16.16b	// vect__142.280, vect__142.280, MEM <const vector(16) unsigned char> [(const uint8_t *)_28]
	eor	v10.16b, v10.16b, v27.16b	// vect__142.280, vect__142.280, vect__144.283
	eor	v9.16b, v9.16b, v26.16b	// vect__142.280, vect__142.280, vect__144.283
	stp	q13, q12, [x1, 32]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 32B]
	eor	v8.16b, v8.16b, v25.16b	// vect__142.280, vect__142.280, vect__144.283
	stp	q19, q14, [x1]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3055
	.loc 6 28 28 discriminator 1 view .LVU3056
	.loc 6 29 9 view .LVU3057
	.loc 6 28 57 discriminator 3 view .LVU3058
	.loc 6 28 28 discriminator 1 view .LVU3059
	.loc 6 29 9 view .LVU3060
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3061
	eor	v7.16b, v7.16b, v24.16b	// vect__142.280, vect__142.280, vect__144.283
	stp	q11, q10, [x1, 64]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 64B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3062
	.loc 6 28 28 discriminator 1 view .LVU3063
	.loc 6 29 9 view .LVU3064
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3065
	eor	v6.16b, v6.16b, v23.16b	// vect__142.280, vect__142.280, vect__144.283
	stp	q9, q8, [x1, 96]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 96B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3066
	.loc 6 28 28 discriminator 1 view .LVU3067
	.loc 6 29 9 view .LVU3068
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3069
	eor	v5.16b, v5.16b, v22.16b	// vect__142.280, vect__142.280, vect__144.283
	eor	v4.16b, v4.16b, v21.16b	// vect__142.280, vect__142.280, vect__144.283
	eor	v3.16b, v3.16b, v20.16b	// vect__142.280, vect__142.280, vect__144.283
	stp	q7, q6, [x1, 128]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 128B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3070
	.loc 6 28 28 discriminator 1 view .LVU3071
	.loc 6 29 9 view .LVU3072
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3073
	eor	v1.16b, v1.16b, v17.16b	// vect__142.280, vect__142.280, vect__144.283
	eor	v2.16b, v2.16b, v31.16b	// vect__142.280, vect__142.280, tmp1116
	stp	q5, q4, [x1, 160]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 160B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3074
	.loc 6 28 28 discriminator 1 view .LVU3075
	.loc 6 29 9 view .LVU3076
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3077
	eor	v0.16b, v0.16b, v30.16b	// vect__142.280, vect__142.280, tmp1117
	stp	q3, q2, [x1, 192]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 192B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3078
	.loc 6 28 28 discriminator 1 view .LVU3079
	.loc 6 29 9 view .LVU3080
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3081
	stp	q1, q0, [x1, 224]	// vect__142.280, vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 224B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3082
	.loc 6 28 28 discriminator 1 view .LVU3083
	.loc 6 29 9 view .LVU3084
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3085
	ldr	q29, [x0, 256]	// vect__144.283, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 256B]
	ldr	d28, [x0, 272]	// vect__94.294, MEM <const vector(8) unsigned char> [(const uint8_t *)_28 + 272B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3086
	ldrb	w10, [x0, 280]	//, MEM[(const uint8_t *)_28 + 280B]
	eor	v18.16b, v29.16b, v18.16b	// vect__142.280, vect__144.283, vect__142.280
	eor	v15.8b, v15.8b, v28.8b	// vect__128.291, vect__128.291, vect__94.294
	eor	w4, w4, w10	// tmp771, MEM[(uint8_t *)_557 + 280B], MEM[(const uint8_t *)_28 + 280B]
	strb	w4, [x1, 280]	// tmp771, MEM[(uint8_t *)_557 + 280B]
	str	q18, [x1, 256]	// vect__142.280, MEM <vector(16) unsigned char> [(uint8_t *)_557 + 256B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3087
	.loc 6 28 28 discriminator 1 view .LVU3088
	.loc 6 29 9 view .LVU3089
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3090
	str	d15, [x1, 272]	// vect__128.291, MEM <vector(8) unsigned char> [(uint8_t *)_557 + 272B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3091
	.loc 6 28 28 discriminator 1 view .LVU3092
.LVL368:
	.loc 6 29 9 view .LVU3093
	.loc 6 28 57 discriminator 3 view .LVU3094
	.loc 6 28 28 discriminator 1 view .LVU3095
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU3096
.LBE1482:
.LBE1481:
	.loc 4 58 13 is_stmt 1 view .LVU3097
.LBB1483:
.LBI1483:
	.loc 6 26 20 view .LVU3098
	.loc 6 28 5 view .LVU3099
.LBB1484:
	.loc 6 28 10 view .LVU3100
	.loc 6 28 28 discriminator 1 view .LVU3101
	cmp	x6, 295	// ivtmp.413,
	bls	.L59		//,
.LVL369:
	.loc 6 29 9 view .LVU3102
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 is_stmt 0 view .LVU3103
	ldr	q27, [x3]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30]
.LBE1484:
.LBE1483:
// src/voles.c:55:         for (unsigned i = 0; i < Ndiv2tothejplus1; i++) {
	.loc 4 55 32 discriminator 1 view .LVU3104
	sub	x6, x6, #281	// ivtmp.413, ivtmp.413,
.LBB1490:
.LBB1485:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3105
	eor	v16.16b, v27.16b, v16.16b	// vect__137.262, vect__133.258, MEM <const vector(16) unsigned char> [(const uint8_t *)_28]
	str	q16, [x2]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3106
	.loc 6 28 28 discriminator 1 view .LVU3107
	.loc 6 29 9 view .LVU3108
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3109
	ldr	q26, [x0, 16]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 16B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3110
	ldr	q25, [x3, 16]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 16B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3111
	eor	v24.16b, v25.16b, v26.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q24, [x2, 16]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 16B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3112
	.loc 6 28 28 discriminator 1 view .LVU3113
	.loc 6 29 9 view .LVU3114
.LBE1485:
.LBE1490:
// src/voles.c:55:         for (unsigned i = 0; i < Ndiv2tothejplus1; i++) {
	.loc 4 55 32 is_stmt 0 discriminator 1 view .LVU3115
	add	x2, x2, 281	// ivtmp.416, ivtmp.416,
.LVL370:
.LBB1491:
.LBB1486:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU3116
	ldr	q23, [x0, 32]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 32B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3117
	ldr	q22, [x3, 32]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 32B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3118
	eor	v21.16b, v22.16b, v23.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q21, [x2, -249]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 32B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3119
	.loc 6 28 28 discriminator 1 view .LVU3120
	.loc 6 29 9 view .LVU3121
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3122
	ldr	q20, [x0, 48]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 48B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3123
	ldr	q17, [x3, 48]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 48B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3124
	eor	v31.16b, v17.16b, v20.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q31, [x2, -233]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 48B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3125
	.loc 6 28 28 discriminator 1 view .LVU3126
	.loc 6 29 9 view .LVU3127
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3128
	ldr	q30, [x0, 64]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 64B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3129
	ldr	q29, [x3, 64]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 64B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3130
	eor	v28.16b, v29.16b, v30.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q28, [x2, -217]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 64B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3131
	.loc 6 28 28 discriminator 1 view .LVU3132
	.loc 6 29 9 view .LVU3133
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3134
	ldr	q27, [x0, 80]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 80B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3135
	ldr	q16, [x3, 80]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 80B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3136
	eor	v26.16b, v27.16b, v16.16b	// vect__137.262, vect__135.261, vect__133.258
	str	q26, [x2, -201]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 80B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3137
	.loc 6 28 28 discriminator 1 view .LVU3138
	.loc 6 29 9 view .LVU3139
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3140
	ldr	q25, [x0, 96]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 96B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3141
	ldr	q24, [x3, 96]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 96B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3142
	eor	v23.16b, v24.16b, v25.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q23, [x2, -185]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 96B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3143
	.loc 6 28 28 discriminator 1 view .LVU3144
	.loc 6 29 9 view .LVU3145
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3146
	ldr	q22, [x0, 112]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 112B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3147
	ldr	q21, [x3, 112]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 112B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3148
	eor	v20.16b, v22.16b, v21.16b	// vect__137.262, vect__135.261, vect__133.258
	str	q20, [x2, -169]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 112B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3149
	.loc 6 28 28 discriminator 1 view .LVU3150
	.loc 6 29 9 view .LVU3151
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3152
	ldr	q17, [x0, 128]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 128B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3153
	ldr	q31, [x3, 128]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 128B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3154
	eor	v30.16b, v31.16b, v17.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q30, [x2, -153]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 128B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3155
	.loc 6 28 28 discriminator 1 view .LVU3156
	.loc 6 29 9 view .LVU3157
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3158
	ldr	q29, [x0, 144]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 144B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3159
	ldr	q28, [x3, 144]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 144B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3160
	eor	v27.16b, v29.16b, v28.16b	// vect__137.262, vect__135.261, vect__133.258
	str	q27, [x2, -137]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 144B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3161
	.loc 6 28 28 discriminator 1 view .LVU3162
	.loc 6 29 9 view .LVU3163
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3164
	ldr	q16, [x0, 160]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 160B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3165
	ldr	q26, [x3, 160]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 160B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3166
	eor	v25.16b, v16.16b, v26.16b	// vect__137.262, vect__135.261, vect__133.258
	str	q25, [x2, -121]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 160B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3167
	.loc 6 28 28 discriminator 1 view .LVU3168
	.loc 6 29 9 view .LVU3169
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 is_stmt 0 view .LVU3170
	ldr	q24, [x3, 176]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 176B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU3171
	ldr	q23, [x0, 176]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 176B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3172
	eor	v22.16b, v24.16b, v23.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q22, [x2, -105]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 176B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3173
	.loc 6 28 28 discriminator 1 view .LVU3174
	.loc 6 29 9 view .LVU3175
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3176
	ldr	q21, [x0, 192]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 192B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3177
	ldr	q20, [x3, 192]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 192B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3178
	eor	v17.16b, v20.16b, v21.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q17, [x2, -89]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 192B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3179
	.loc 6 28 28 discriminator 1 view .LVU3180
	.loc 6 29 9 view .LVU3181
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3182
	ldr	q31, [x0, 208]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 208B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3183
	ldr	q30, [x3, 208]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 208B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3184
	eor	v29.16b, v30.16b, v31.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q29, [x2, -73]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 208B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3185
	.loc 6 28 28 discriminator 1 view .LVU3186
	.loc 6 29 9 view .LVU3187
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3188
	ldr	q28, [x0, 224]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 224B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3189
	ldr	q27, [x3, 224]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 224B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3190
	eor	v16.16b, v27.16b, v28.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q16, [x2, -57]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 224B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3191
	.loc 6 28 28 discriminator 1 view .LVU3192
	.loc 6 29 9 view .LVU3193
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3194
	ldr	q26, [x0, 240]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 240B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3195
	ldr	q25, [x3, 240]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 240B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3196
	eor	v24.16b, v25.16b, v26.16b	// vect__137.262, vect__133.258, vect__135.261
	str	q24, [x2, -41]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 240B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3197
	.loc 6 28 28 discriminator 1 view .LVU3198
	.loc 6 29 9 view .LVU3199
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3200
	ldr	q23, [x0, 256]	// vect__135.261, MEM <const vector(16) unsigned char> [(const uint8_t *)_28 + 256B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3201
	ldr	q22, [x3, 256]	// vect__133.258, MEM <vector(16) unsigned char> [(uint8_t *)_30 + 256B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3202
	eor	v21.16b, v23.16b, v22.16b	// vect__137.262, vect__135.261, vect__133.258
	str	q21, [x2, -25]	// vect__137.262, MEM <vector(16) unsigned char> [(uint8_t *)_29 + 256B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3203
	.loc 6 28 28 discriminator 1 view .LVU3204
	.loc 6 29 9 view .LVU3205
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU3206
	ldr	d20, [x0, 272]	// vect__262.272, MEM <const vector(8) unsigned char> [(const uint8_t *)_28 + 272B]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 21 view .LVU3207
	ldr	d17, [x3, 272]	// vect__264.269, MEM <vector(8) unsigned char> [(uint8_t *)_30 + 272B]
.LBE1486:
.LBE1491:
// src/voles.c:55:         for (unsigned i = 0; i < Ndiv2tothejplus1; i++) {
	.loc 4 55 32 discriminator 1 view .LVU3208
	add	x3, x3, 562	// ivtmp.412, ivtmp.412,
.LVL371:
.LBB1492:
.LBB1487:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3209
	eor	v31.8b, v20.8b, v17.8b	// vect__260.273, vect__262.272, vect__264.269
	str	d31, [x2, -9]	// vect__260.273, MEM <vector(8) unsigned char> [(uint8_t *)_29 + 272B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3210
	.loc 6 28 28 discriminator 1 view .LVU3211
.LVL372:
	.loc 6 29 9 view .LVU3212
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3213
	ldrb	w11, [x0, -1]	//, MEM[(uint8_t *)_28 + -1B]
	ldrb	w14, [x0, 280]	//, MEM[(const uint8_t *)_28 + 280B]
.LBE1487:
.LBE1492:
// src/voles.c:55:         for (unsigned i = 0; i < Ndiv2tothejplus1; i++) {
	.loc 4 55 32 discriminator 1 view .LVU3214
	add	x0, x0, 562	// ivtmp.417, ivtmp.417,
.LVL373:
.LBB1493:
.LBB1488:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3215
	eor	w15, w14, w11	// tmp828, MEM[(const uint8_t *)_28 + 280B], MEM[(uint8_t *)_28 + -1B]
	strb	w15, [x2, -1]	// tmp828, MEM[(uint8_t *)_29 + 280B]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3216
.LVL374:
	.loc 6 28 28 discriminator 1 view .LVU3217
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU3218
.LBE1488:
.LBE1493:
	.loc 4 55 53 is_stmt 1 discriminator 3 view .LVU3219
	.loc 4 55 32 discriminator 1 view .LVU3220
	cmp	x19, x6	// _448, ivtmp.413
	bne	.L52		//,
.LVL375:
.L50:
	.loc 4 55 32 is_stmt 0 discriminator 1 view .LVU3221
.LBE1480:
.LBE1479:
	.loc 4 53 28 is_stmt 1 discriminator 1 view .LVU3222
	ldr	w16, [sp, 64]	//, %sfp
	add	x1, x1, 281	// ivtmp.427, ivtmp.427,
	cmp	w26, w16	// j, iftmp.1_200
	bne	.L46		//,
.LVL376:
	.loc 4 53 28 is_stmt 0 discriminator 1 view .LVU3223
.LBE1478:
.LBB1497:
	.loc 4 61 28 is_stmt 1 discriminator 1 view .LVU3224
	cmp	w22, w26	// <retval>, j
	bls	.L53		//,
	.loc 4 62 9 view .LVU3225
.LVL377:
.LBB1498:
.LBI1498:
	.loc 2 57 1 view .LVU3226
.LBB1499:
	.loc 2 59 3 view .LVU3227
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:59:   return __builtin___memset_chk (__dest, __ch, __len,
	.loc 2 59 10 is_stmt 0 discriminator 1 view .LVU3228
	add	x0, x25, 3091	//, v,
.LVL378:
	.loc 2 59 10 discriminator 1 view .LVU3229
	mov	x2, 281	//,
	mov	w1, 0	//,
	bl	memset		//
.LVL379:
	.loc 2 59 10 discriminator 1 view .LVU3230
.LBE1499:
.LBE1498:
	.loc 4 61 35 is_stmt 1 discriminator 3 view .LVU3231
	.loc 4 61 28 discriminator 1 view .LVU3232
.L53:
	.loc 4 61 28 is_stmt 0 discriminator 1 view .LVU3233
.LBE1497:
	.loc 4 65 5 is_stmt 1 view .LVU3234
.LBB1500:
.LBI1500:
	.loc 2 26 1 view .LVU3235
.LBB1501:
	.loc 2 29 3 view .LVU3236
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:29:   return __builtin___memcpy_chk (__dest, __src, __len,
	.loc 2 29 10 is_stmt 0 discriminator 1 view .LVU3237
	mov	x0, x28	//, u
.LBE1501:
.LBE1500:
// src/voles.c:67: }
	.loc 4 67 1 view .LVU3238
	add	x25, sp, 573440	// tmp1119,,
.LVL380:
	.loc 4 67 1 view .LVU3239
	adrp	x28, :got:__stack_chk_guard	// tmp843,
	ldr	x28, [x28, :got_lo12:__stack_chk_guard]	// tmp843,
.LVL381:
.LBB1504:
.LBB1502:
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:29:   return __builtin___memcpy_chk (__dest, __src, __len,
	.loc 2 29 10 discriminator 1 view .LVU3240
	mov	x1, x23	//, tmp871
.LBE1502:
.LBE1504:
// src/voles.c:67: }
	.loc 4 67 1 view .LVU3241
	add	x25, x25, 80	// tmp1119, tmp1119,
.LBB1505:
.LBB1503:
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:29:   return __builtin___memcpy_chk (__dest, __src, __len,
	.loc 2 29 10 discriminator 1 view .LVU3242
	mov	x2, 281	//,
	bl	memcpy		//
.LVL382:
	.loc 2 29 10 discriminator 1 view .LVU3243
.LBE1503:
.LBE1505:
	.loc 4 66 5 is_stmt 1 view .LVU3244
// src/voles.c:67: }
	.loc 4 67 1 is_stmt 0 view .LVU3245
	ldr	x3, [x25, 2344]	// tmp983, D.7305
	ldr	x1, [x28]	// tmp984,
	subs	x3, x3, x1	// tmp983, tmp984
	mov	x1, 0	// tmp984
	bne	.L82		//,
	add	sp, sp, 2432	//,,
	.cfi_remember_state
	.cfi_def_cfa_offset 573440
	add	sp, sp, 573440	//,,
	.cfi_def_cfa_offset 0
	mov	w0, w22	//, <retval>
	ldp	x19, x20, [sp, 16]	//,,
	ldp	x21, x22, [sp, 32]	//,,
.LVL383:
	.loc 4 67 1 view .LVU3246
	ldp	x23, x24, [sp, 48]	//,,
	ldp	x25, x26, [sp, 64]	//,,
.LVL384:
	.loc 4 67 1 view .LVU3247
	ldp	x27, x28, [sp, 80]	//,,
	ldp	d8, d9, [sp, 96]	//,,
	ldp	d10, d11, [sp, 112]	//,,
	ldp	d12, d13, [sp, 128]	//,,
	ldp	d14, d15, [sp, 144]	//,,
	ldp	x29, x30, [sp], 160	//,,,
	.cfi_restore 30
	.cfi_restore 29
	.cfi_restore 27
	.cfi_restore 28
	.cfi_restore 25
	.cfi_restore 26
	.cfi_restore 23
	.cfi_restore 24
	.cfi_restore 21
	.cfi_restore 22
	.cfi_restore 19
	.cfi_restore 20
	.cfi_restore 78
	.cfi_restore 79
	.cfi_restore 76
	.cfi_restore 77
	.cfi_restore 74
	.cfi_restore 75
	.cfi_restore 72
	.cfi_restore 73
	ret	
.LVL385:
	.p2align 2,,3
.L59:
	.cfi_restore_state
.LBB1506:
.LBB1496:
.LBB1495:
.LBB1494:
.LBB1489:
	.loc 6 29 9 is_stmt 1 view .LVU3248
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3249
	ldrb	w17, [x0]	//, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU3250
	mov	x7, 1	// ivtmp.401,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3251
	ldrb	w18, [x3]	//, MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	eor	w27, w17, w18	// tmp832, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1], MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	strb	w27, [x2]	// tmp832, MEM[(uint8_t *)_29 + ivtmp.401_1377 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3252
.LVL386:
	.loc 6 28 28 discriminator 1 view .LVU3253
.L48:
	.loc 6 29 9 view .LVU3254
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3255
	ldrb	w30, [x0, x7]	//, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU3256
	add	x13, x7, 1	// tmp892, ivtmp.401,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3257
	ldrb	w5, [x3, x7]	//, MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU3258
	add	x9, x7, 2	// ivtmp.401, ivtmp.401,
	add	x8, x7, 3	// ivtmp.401, ivtmp.401,
	add	x20, x7, 4	// ivtmp.401, ivtmp.401,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3259
	eor	w12, w30, w5	// tmp948, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1], MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	strb	w12, [x2, x7]	// tmp948, MEM[(uint8_t *)_29 + ivtmp.401_1377 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3260
.LVL387:
	.loc 6 28 28 discriminator 1 view .LVU3261
	.loc 6 29 9 view .LVU3262
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU3263
	add	x27, x7, 5	// ivtmp.401, ivtmp.401,
	add	x11, x7, 6	// ivtmp.401, ivtmp.401,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3264
	ldrb	w14, [x0, x13]	//, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU3265
	add	x10, x7, 7	// ivtmp.401, ivtmp.401,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3266
	ldrb	w15, [x3, x13]	//, MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU3267
	add	x7, x7, 8	// ivtmp.401, ivtmp.401,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3268
	eor	w16, w14, w15	// tmp952, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1], MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	strb	w16, [x2, x13]	// tmp952, MEM[(uint8_t *)_29 + ivtmp.401_1377 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3269
.LVL388:
	.loc 6 28 28 discriminator 1 view .LVU3270
	.loc 6 29 9 view .LVU3271
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3272
	ldrb	w18, [x0, x9]	//, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1]
	ldrb	w17, [x3, x9]	//, MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	eor	w30, w18, w17	// tmp956, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1], MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	strb	w30, [x2, x9]	// tmp956, MEM[(uint8_t *)_29 + ivtmp.401_1377 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3273
.LVL389:
	.loc 6 28 28 discriminator 1 view .LVU3274
	.loc 6 29 9 view .LVU3275
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3276
	ldrb	w13, [x0, x8]	//, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1]
	ldrb	w5, [x3, x8]	//, MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	eor	w9, w13, w5	// tmp960, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1], MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	strb	w9, [x2, x8]	// tmp960, MEM[(uint8_t *)_29 + ivtmp.401_1377 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3277
.LVL390:
	.loc 6 28 28 discriminator 1 view .LVU3278
	.loc 6 29 9 view .LVU3279
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3280
	ldrb	w8, [x0, x20]	//, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1]
	ldrb	w12, [x3, x20]	//, MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	eor	w14, w8, w12	// tmp964, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1], MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	strb	w14, [x2, x20]	// tmp964, MEM[(uint8_t *)_29 + ivtmp.401_1377 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3281
.LVL391:
	.loc 6 28 28 discriminator 1 view .LVU3282
	.loc 6 29 9 view .LVU3283
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3284
	ldrb	w20, [x0, x27]	//, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1]
	ldrb	w15, [x3, x27]	//, MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	eor	w16, w20, w15	// tmp968, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1], MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	strb	w16, [x2, x27]	// tmp968, MEM[(uint8_t *)_29 + ivtmp.401_1377 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3285
.LVL392:
	.loc 6 28 28 discriminator 1 view .LVU3286
	.loc 6 29 9 view .LVU3287
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3288
	ldrb	w27, [x0, x11]	//, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1]
	ldrb	w18, [x3, x11]	//, MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	eor	w17, w27, w18	// tmp972, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1], MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	strb	w17, [x2, x11]	// tmp972, MEM[(uint8_t *)_29 + ivtmp.401_1377 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3289
.LVL393:
	.loc 6 28 28 discriminator 1 view .LVU3290
	.loc 6 29 9 view .LVU3291
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3292
	ldrb	w30, [x0, x10]	//, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1]
	ldrb	w11, [x3, x10]	//, MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	eor	w13, w30, w11	// tmp976, MEM[(const uint8_t *)_28 + ivtmp.401_1377 * 1], MEM[(uint8_t *)_30 + ivtmp.401_1377 * 1]
	strb	w13, [x2, x10]	// tmp976, MEM[(uint8_t *)_29 + ivtmp.401_1377 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3293
.LVL394:
	.loc 6 28 28 discriminator 1 view .LVU3294
	cmp	x7, 281	// ivtmp.401,
	bne	.L48		//,
.LVL395:
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU3295
.LBE1489:
.LBE1494:
	.loc 4 55 53 is_stmt 1 discriminator 3 view .LVU3296
	.loc 4 55 32 discriminator 1 view .LVU3297
	add	x3, x3, 562	// ivtmp.412, ivtmp.412,
.LVL396:
	.loc 4 55 32 is_stmt 0 discriminator 1 view .LVU3298
	sub	x6, x6, #281	// ivtmp.413, ivtmp.413,
	add	x2, x2, 281	// ivtmp.416, ivtmp.416,
	add	x0, x0, 562	// ivtmp.417, ivtmp.417,
	b	.L52		//
.LVL397:
.L40:
	.loc 4 55 32 discriminator 1 view .LVU3299
.LBE1495:
.LBE1496:
.LBE1506:
.LBB1507:
.LBB1475:
.LBB1463:
.LBB1376:
	.loc 5 120 9 is_stmt 1 view .LVU3300
	.loc 5 124 5 view .LVU3301
	.loc 5 124 5 is_stmt 0 view .LVU3302
.LBE1376:
.LBE1463:
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 72 discriminator 1 view .LVU3303
	add	w14, w19, 8	// tmp503, ivtmp.453,
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 21 discriminator 1 view .LVU3304
	add	w15, w19, 16	// tmp506, ivtmp.453,
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 21 discriminator 1 view .LVU3305
	ubfiz	x16, x19, 5, 32	// tmp501, ivtmp.453,,
.LBB1464:
.LBB1380:
// src/ggm_tree.h:120:         l_index =
	.loc 5 120 17 view .LVU3306
	mov	w17, -61415	//,
.LBE1380:
.LBE1464:
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 72 discriminator 1 view .LVU3307
	add	x30, x21, x14, lsl 5	// _9, ggm_tree, tmp503,
.LBB1465:
.LBB1381:
// src/ggm_tree.h:120:         l_index =
	.loc 5 120 17 view .LVU3308
	add	w18, w19, w17	// l_index, ivtmp.453,
.LBE1381:
.LBE1465:
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 21 discriminator 1 view .LVU3309
	add	x13, x21, x15, lsl 5	// _13, ggm_tree, tmp506,
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 21 discriminator 1 view .LVU3310
	add	x2, x21, x16	// _5, ggm_tree, tmp501
.LVL398:
.LBB1466:
	.loc 5 114 24 is_stmt 1 view .LVU3311
.LBB1385:
	.loc 5 115 5 view .LVU3312
	.loc 5 117 5 view .LVU3313
	.loc 5 120 9 view .LVU3314
	.loc 5 124 5 view .LVU3315
	.loc 5 124 5 is_stmt 0 view .LVU3316
.LBE1385:
.LBE1466:
.LBB1467:
	.loc 5 114 24 is_stmt 1 view .LVU3317
.LBB1372:
	.loc 5 115 5 view .LVU3318
	.loc 5 117 5 view .LVU3319
	.loc 5 120 9 view .LVU3320
	.loc 5 124 5 view .LVU3321
	.loc 5 124 5 is_stmt 0 view .LVU3322
.LBE1372:
.LBE1467:
.LBB1468:
	.loc 5 114 24 is_stmt 1 view .LVU3323
.LBB1382:
	.loc 5 115 5 view .LVU3324
	.loc 5 117 5 view .LVU3325
	.loc 5 120 9 view .LVU3326
	.loc 5 120 9 is_stmt 0 view .LVU3327
	b	.L41		//
.LVL399:
.L58:
	.loc 5 120 9 view .LVU3328
.LBE1382:
.LBE1468:
.LBB1469:
.LBB1398:
	.loc 6 29 9 is_stmt 1 view .LVU3329
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3330
	ldrb	w16, [x25]	//, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU3331
	mov	x0, 1	// ivtmp.432,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3332
	ldrb	w17, [x28]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	eor	w18, w16, w17	// tmp574, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	strb	w18, [x25]	// tmp574, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3333
.LVL400:
	.loc 6 28 28 discriminator 1 view .LVU3334
.L42:
	.loc 6 29 9 view .LVU3335
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3336
	ldrb	w30, [x25, x0]	//, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU3337
	add	x13, x0, 1	// tmp893, ivtmp.432,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3338
	ldrb	w5, [x28, x0]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU3339
	add	x9, x0, 2	// ivtmp.432, ivtmp.432,
	add	x8, x0, 3	// ivtmp.432, ivtmp.432,
	add	x7, x0, 4	// ivtmp.432, ivtmp.432,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3340
	eor	w6, w30, w5	// tmp916, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	strb	w6, [x25, x0]	// tmp916, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3341
.LVL401:
	.loc 6 28 28 discriminator 1 view .LVU3342
	.loc 6 29 9 view .LVU3343
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU3344
	add	x4, x0, 5	// ivtmp.432, ivtmp.432,
	add	x14, x0, 6	// ivtmp.432, ivtmp.432,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3345
	ldrb	w1, [x25, x13]	//, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU3346
	add	x2, x0, 7	// ivtmp.432, ivtmp.432,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3347
	ldrb	w10, [x28, x13]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU3348
	add	x0, x0, 8	// ivtmp.432, ivtmp.432,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU3349
	eor	w11, w1, w10	// tmp920, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	strb	w11, [x25, x13]	// tmp920, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3350
.LVL402:
	.loc 6 28 28 discriminator 1 view .LVU3351
	.loc 6 29 9 view .LVU3352
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3353
	ldrb	w15, [x25, x9]	//, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	ldrb	w16, [x28, x9]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	eor	w17, w15, w16	// tmp924, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	strb	w17, [x25, x9]	// tmp924, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3354
.LVL403:
	.loc 6 28 28 discriminator 1 view .LVU3355
	.loc 6 29 9 view .LVU3356
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3357
	ldrb	w18, [x25, x8]	//, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	ldrb	w30, [x28, x8]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	eor	w13, w18, w30	// tmp928, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	strb	w13, [x25, x8]	// tmp928, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3358
.LVL404:
	.loc 6 28 28 discriminator 1 view .LVU3359
	.loc 6 29 9 view .LVU3360
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3361
	ldrb	w5, [x25, x7]	//, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	ldrb	w9, [x28, x7]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	eor	w8, w5, w9	// tmp932, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	strb	w8, [x25, x7]	// tmp932, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3362
.LVL405:
	.loc 6 28 28 discriminator 1 view .LVU3363
	.loc 6 29 9 view .LVU3364
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3365
	ldrb	w6, [x25, x4]	//, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	ldrb	w7, [x28, x4]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	eor	w1, w6, w7	// tmp936, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	strb	w1, [x25, x4]	// tmp936, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3366
.LVL406:
	.loc 6 28 28 discriminator 1 view .LVU3367
	.loc 6 29 9 view .LVU3368
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3369
	ldrb	w4, [x25, x14]	//, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	ldrb	w10, [x28, x14]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	eor	w11, w4, w10	// tmp940, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	strb	w11, [x25, x14]	// tmp940, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3370
.LVL407:
	.loc 6 28 28 discriminator 1 view .LVU3371
	.loc 6 29 9 view .LVU3372
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU3373
	ldrb	w14, [x25, x2]	//, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	ldrb	w15, [x28, x2]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	eor	w16, w14, w15	// tmp944, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.432_652 * 1]
	strb	w16, [x25, x2]	// tmp944, MEM[(uint8_t *)v_49(D) + ivtmp.432_652 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU3374
.LVL408:
	.loc 6 28 28 discriminator 1 view .LVU3375
	cmp	x0, 281	// ivtmp.432,
	bne	.L42		//,
	ldp	q17, q16, [x25]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D)]
	ldp	q15, q14, [x25, 32]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 32B]
	ldp	q13, q12, [x25, 64]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 64B]
	ldp	q11, q10, [x25, 96]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 96B]
	ldp	q9, q8, [x25, 128]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 128B]
	ldp	q7, q6, [x25, 160]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 160B]
	ldp	q5, q4, [x25, 192]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 192B]
	ldp	q3, q2, [x25, 224]	// vect__81.324, vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 224B]
	ldr	q1, [x25, 256]	// vect__81.324, MEM <vector(16) unsigned char> [(uint8_t *)v_49(D) + 256B]
	ldr	d0, [x25, 272]	// vect__427.335, MEM <vector(8) unsigned char> [(uint8_t *)v_49(D) + 272B]
	ldrb	w0, [x25, 280]	//, MEM[(uint8_t *)v_49(D) + 280B]
	b	.L43		//
.LVL409:
.L56:
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU3376
.LBE1398:
.LBE1469:
.LBE1475:
.LBE1507:
.LBB1508:
.LBB1363:
// src/ggm_tree.h:156:     return (subtree < PERK_PARAM_TAU1 ? PERK_PARAM_KAPPA1 : PERK_PARAM_KAPPA2);
	.loc 5 156 59 discriminator 1 view .LVU3377
	mov	w1, 12	// iftmp.1_200,
.LVL410:
	.loc 5 156 59 discriminator 1 view .LVU3378
	mov	w27, 1024	// prephitmp_249,
.LBE1363:
.LBE1508:
// src/voles.c:31:     unsigned const mu = (subtree < PERK_PARAM_TAU_PRIME ? PERK_PARAM_MU1 : PERK_PARAM_MU2);
	.loc 4 31 74 discriminator 1 view .LVU3379
	mov	w22, w1	// <retval>, iftmp.1_200
// src/voles.c:30:     unsigned const N = 1 << k;
	.loc 4 30 20 view .LVU3380
	mov	w21, 4096	// N,
.LBB1509:
.LBB1364:
// src/ggm_tree.h:156:     return (subtree < PERK_PARAM_TAU1 ? PERK_PARAM_KAPPA1 : PERK_PARAM_KAPPA2);
	.loc 5 156 59 discriminator 1 view .LVU3381
	str	w1, [sp, 64]	// iftmp.1_200, %sfp
	b	.L39		//
.LVL411:
.L82:
	.loc 5 156 59 discriminator 1 view .LVU3382
.LBE1364:
.LBE1509:
// src/voles.c:67: }
	.loc 4 67 1 view .LVU3383
	bl	__stack_chk_fail		//
.LVL412:
	.cfi_endproc
.LFE82:
	.size	sig_perk_convert_to_vole, .-sig_perk_convert_to_vole
	.align	2
	.p2align 4,,11
	.global	sig_perk_vole_commit
	.type	sig_perk_vole_commit, %function

sig_perk_convert_to_vole:
.LVL278:
.LFB82:
	.file 4 "src/voles.c"
	.loc 4 27 62 is_stmt 1 view -0
	.cfi_startproc
	.loc 4 27 62 is_stmt 0 view .LVU2424
	stp	x29, x30, [sp, -96]!	//,,,
	.cfi_def_cfa_offset 96
	.cfi_offset 29, -96
	.cfi_offset 30, -88
	mov	x29, sp	//,
	sub	x13, sp, #524288	//,,
	.cfi_def_cfa 13, 524288
	stp	x19, x20, [sp, 16]	//,,
	stp	x21, x22, [sp, 32]	//,,
	stp	x23, x24, [sp, 48]	//,,
	stp	x25, x26, [sp, 64]	//,,
	stp	x27, x28, [sp, 80]	//,,
.LPSRL0:
	sub	sp, sp, 65536	//,
	str	xzr, [sp, 1024]	//,
	cmp	sp, x13	//,
	b.ne	.LPSRL0
	.cfi_def_cfa_register 31
	.cfi_offset 19, -80
	.cfi_offset 20, -72
	.cfi_offset 21, -64
	.cfi_offset 22, -56
	.cfi_offset 23, -48
	.cfi_offset 24, -40
	.cfi_offset 25, -32
	.cfi_offset 26, -24
	.cfi_offset 27, -16
	.cfi_offset 28, -8
	mov	x5, 51872	//,
	sub	sp, sp, x5	//,,
	.cfi_def_cfa_offset 576160
	str	xzr, [sp, 1024]	//,
	adrp	x7, :got:__stack_chk_guard	// tmp174,
	ldr	x7, [x7, :got_lo12:__stack_chk_guard]	// tmp174,
// src/voles.c:27:                                   const ggm_tree_t ggm_tree) {
	.loc 4 27 62 view .LVU2425
	add	x6, sp, 573440	// tmp605,,
	add	x6, x6, 64	// tmp605, tmp605,
	mov	w22, w2	// subtree, tmp501
	ldr	x2, [x7]	// tmp504,
	str	x2, [x6, 2648]	// tmp504, D.6939
	mov	x2, 0	// tmp504
.LVL279:
	.loc 4 27 62 view .LVU2426
	mov	x20, x0	// u, tmp499
	add	x2, sp, 95	// tmp165,,
	mov	x19, x1	// v, tmp500
	.loc 4 29 5 is_stmt 1 view .LVU2427
.LVL280:
.LBB1036:
.LBI1036:
	.file 5 "src/ggm_tree.h"
	.loc 5 155 24 view .LVU2428
.LBB1037:
	.loc 5 156 5 view .LVU2429
.LBE1037:
.LBE1036:
// src/voles.c:27:                                   const ggm_tree_t ggm_tree) {
	.loc 4 27 62 is_stmt 0 view .LVU2430
	mov	x25, x3	// salt, tmp502
	and	x24, x2, -32	// tmp167, tmp165,
.LBB1041:
.LBB1038:
// src/ggm_tree.h:156:     return (subtree < PERK_PARAM_TAU1 ? PERK_PARAM_KAPPA1 : PERK_PARAM_KAPPA2);
	.loc 5 156 59 view .LVU2431
	cmp	w22, 7	// subtree,
	bls	.L62		//,
.LVL281:
	.loc 5 156 59 view .LVU2432
.LBE1038:
.LBE1041:
	.loc 4 30 5 is_stmt 1 view .LVU2433
	.loc 4 31 5 view .LVU2434
// src/voles.c:31:     unsigned const mu = (subtree < PERK_PARAM_TAU_PRIME ? PERK_PARAM_MU1 : PERK_PARAM_MU2);
	.loc 4 31 74 is_stmt 0 view .LVU2435
	cmp	w22, 21	// subtree,
	mov	w26, 12	// tmp278,
	csel	w26, wzr, w26, hi	// <retval>,, tmp278,
	mov	w0, 2048	// N,
.LVL282:
	.loc 4 31 74 view .LVU2436
	mov	w21, 512	// prephitmp_258,
	mov	w27, 11	// iftmp.1_215,
	str	w0, [sp, 32]	// N, %sfp
.LVL283:
.L44:
	.loc 4 33 5 is_stmt 1 view .LVU2437
// src/voles.c:33:     perk_vole_data_t r[1 << (PERK_PARAM_KAPPA1 - 1U)] = {0};
	.loc 4 33 22 is_stmt 0 view .LVU2438
	add	x23, sp, 376	// tmp276,,
	mov	x2, 51200	//,
	mov	x0, x23	//, tmp276
	movk	x2, 0x8, lsl 16	//,,
	mov	w1, 0	//,
	str	x4, [sp]	// ggm_tree, %sfp
	bl	memset		//
.LVL284:
	.loc 4 37 5 is_stmt 1 view .LVU2439
.LBB1042:
	.loc 4 37 10 view .LVU2440
	.loc 4 37 28 discriminator 1 view .LVU2441
	sub	x28, x19, #1	// _147, v,
	add	w3, w22, 86016	// ivtmp.308, subtree,
	add	w5, w22, 66	// ivtmp.301, subtree,
.LBB1043:
.LBB1044:
.LBB1045:
// src/ggm_tree.h:124:     return l_index + LEAVES_SEEDS_OFFSET;
	.loc 5 124 20 is_stmt 0 view .LVU2442
	mov	w8, w26	// <retval>, <retval>
	add	x22, sp, 573440	// tmp275,,
.LVL285:
	.loc 5 124 20 view .LVU2443
	ldr	x26, [sp]	// ggm_tree, %sfp
.LVL286:
	.loc 5 124 20 view .LVU2444
	lsl	w7, w21, 2	// _222, prephitmp_258,
	mov	x11, x23	// tmp276, tmp276
	mov	w4, w27	// iftmp.1_215, iftmp.1_215
.LBE1045:
.LBE1044:
.LBE1043:
.LBE1042:
// src/voles.c:33:     perk_vole_data_t r[1 << (PERK_PARAM_KAPPA1 - 1U)] = {0};
	.loc 4 33 22 view .LVU2445
	mov	w12, 0	// ivtmp.297,
	add	x21, sp, 656	// ivtmp.300,,
	add	w3, w3, 4095	// ivtmp.308, ivtmp.308,
	add	x22, x22, 2424	// tmp275, tmp275,
.LBB1106:
.LBB1104:
.LBB1049:
.LBB1046:
// src/ggm_tree.h:124:     return l_index + LEAVES_SEEDS_OFFSET;
	.loc 5 124 20 view .LVU2446
	mov	x23, x19	// v, v
	mov	w27, w12	// ivtmp.297, ivtmp.297
.LBE1046:
.LBE1049:
.LBB1050:
.LBB1051:
// src/ggm_tree.h:120:         l_index =
	.loc 5 120 17 view .LVU2447
	mov	w10, -61415	// tmp280,
.LBE1051:
.LBE1050:
.LBB1056:
.LBB1057:
// src/ggm_tree.h:124:     return l_index + LEAVES_SEEDS_OFFSET;
	.loc 5 124 20 view .LVU2448
	mov	w9, 61373	// tmp281,
.LVL287:
.L51:
	.loc 5 124 20 view .LVU2449
.LBE1057:
.LBE1056:
	.loc 4 38 9 is_stmt 1 view .LVU2450
	.loc 4 40 9 view .LVU2451
.LBB1060:
.LBI1056:
	.loc 5 114 24 view .LVU2452
.LBB1058:
	.loc 5 115 5 view .LVU2453
	.loc 5 117 5 view .LVU2454
// src/ggm_tree.h:117:     if (leaf < (1 << PERK_PARAM_KAPPA2)) {
	.loc 5 117 8 is_stmt 0 view .LVU2455
	cmp	w27, 2047	// ivtmp.297,
	bhi	.L45		//,
	.loc 5 118 9 is_stmt 1 view .LVU2456
.LVL288:
	.loc 5 124 5 view .LVU2457
	.loc 5 124 5 is_stmt 0 view .LVU2458
.LBE1058:
.LBE1060:
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 21 discriminator 1 view .LVU2459
	add	w30, w5, w9	// tmp182, ivtmp.301, tmp281
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 72 discriminator 1 view .LVU2460
	mov	w13, 61395	//,
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 21 discriminator 1 view .LVU2461
	mov	w6, 61417	//,
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 72 discriminator 1 view .LVU2462
	add	w2, w5, w13	// tmp186, ivtmp.301,
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 21 discriminator 1 view .LVU2463
	add	w19, w5, w6	// tmp190, ivtmp.301,
.LBB1061:
.LBB1052:
// src/ggm_tree.h:118:         l_index = (leaf * PERK_PARAM_TAU) + subtree;
	.loc 5 118 17 view .LVU2464
	mov	w10, w5	// l_index, ivtmp.301
.LBE1052:
.LBE1061:
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 21 discriminator 1 view .LVU2465
	add	x18, x26, x30, lsl 5	// _5, ggm_tree, tmp182,
.LVL289:
.LBB1062:
.LBI1044:
	.loc 5 114 24 is_stmt 1 view .LVU2466
.LBB1047:
	.loc 5 115 5 view .LVU2467
	.loc 5 117 5 view .LVU2468
	.loc 5 118 9 view .LVU2469
	.loc 5 124 5 view .LVU2470
	.loc 5 124 5 is_stmt 0 view .LVU2471
.LBE1047:
.LBE1062:
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 72 discriminator 1 view .LVU2472
	add	x16, x26, x2, lsl 5	// _9, ggm_tree, tmp186,
.LVL290:
.LBB1063:
.LBI1063:
	.loc 5 114 24 is_stmt 1 view .LVU2473
.LBB1064:
	.loc 5 115 5 view .LVU2474
	.loc 5 117 5 view .LVU2475
	.loc 5 118 9 view .LVU2476
	.loc 5 124 5 view .LVU2477
	.loc 5 124 5 is_stmt 0 view .LVU2478
.LBE1064:
.LBE1063:
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 21 discriminator 1 view .LVU2479
	add	x17, x26, x19, lsl 5	// _13, ggm_tree, tmp190,
.LVL291:
.LBB1066:
.LBI1050:
	.loc 5 114 24 is_stmt 1 view .LVU2480
.LBB1053:
	.loc 5 115 5 view .LVU2481
	.loc 5 117 5 view .LVU2482
	.loc 5 118 9 view .LVU2483
.L46:
	.loc 5 124 5 view .LVU2484
	.loc 5 124 5 is_stmt 0 view .LVU2485
.LBE1053:
.LBE1066:
	.loc 4 43 9 is_stmt 1 view .LVU2486
	.loc 4 45 9 view .LVU2487
.LBB1067:
.LBI1067:
	.loc 3 63 20 view .LVU2488
	.loc 3 64 5 view .LVU2489
.LBE1067:
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 72 is_stmt 0 discriminator 1 view .LVU2490
	mov	w0, 61439	//,
	add	w12, w10, w0	// tmp203, l_index,
.LBB1088:
.LBB1068:
.LBB1069:
// src/vole_prg2_aes.h:57:     uint8_t buffer[n_blocks][PERK_PRG2_BLOCK_BYTES] __attribute__((aligned(32))) = {0};
	.loc 3 57 13 view .LVU2491
	mov	x2, 288	//,
	mov	w1, 0	//,
.LBE1069:
.LBE1068:
.LBE1088:
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 72 discriminator 1 view .LVU2492
	add	x9, x26, x12, lsl 5	// _17, ggm_tree, tmp203,
.LBB1089:
.LBB1074:
.LBB1072:
// src/vole_prg2_aes.h:57:     uint8_t buffer[n_blocks][PERK_PRG2_BLOCK_BYTES] __attribute__((aligned(32))) = {0};
	.loc 3 57 13 view .LVU2493
	mov	x0, x24	//, tmp167
	stp	x9, x18, [sp]	// _17, _5, %sfp
.LBE1072:
.LBE1074:
.LBE1089:
// src/voles.c:43:         uint8_t* out[] = {r[2 * i + 0], u, r[2 * i + 1], u2};  // use u as tmp
	.loc 4 43 27 view .LVU2494
	sub	x19, x21, #280	// _19, ivtmp.300,
.LVL292:
.LBB1090:
.LBB1075:
.LBI1068:
	.loc 3 56 20 is_stmt 1 view .LVU2495
.LBB1073:
	.loc 3 57 5 view .LVU2496
	stp	x16, x17, [sp, 16]	// _9, _13, %sfp
	stp	w5, w3, [sp, 36]	// ivtmp.301, ivtmp.308, %sfp
	stp	w4, w7, [sp, 44]	// iftmp.1_215, _222, %sfp
	str	w8, [sp, 52]	// <retval>, %sfp
	str	x11, [sp, 56]	// tmp276, %sfp
// src/vole_prg2_aes.h:57:     uint8_t buffer[n_blocks][PERK_PRG2_BLOCK_BYTES] __attribute__((aligned(32))) = {0};
	.loc 3 57 13 is_stmt 0 view .LVU2497
	bl	memset		//
.LVL293:
	.loc 3 59 5 is_stmt 1 view .LVU2498
	ldr	x2, [sp, 8]	// _5, %sfp
	mov	x1, x25	//, salt
	mov	x0, x24	//, tmp167
	bl	expand_share.constprop.0		//
.LVL294:
	.loc 3 60 5 view .LVU2499
.LBB1070:
.LBI1070:
	.loc 2 26 1 view .LVU2500
.LBB1071:
	.loc 2 29 3 view .LVU2501
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:29:   return __builtin___memcpy_chk (__dest, __src, __len,
	.loc 2 29 10 is_stmt 0 discriminator 1 view .LVU2502
	mov	x1, x24	//, tmp167
	mov	x2, 281	//,
	mov	x0, x19	//, _19
	bl	memcpy		//
.LVL295:
	.loc 2 29 10 discriminator 1 view .LVU2503
.LBE1071:
.LBE1070:
.LBE1073:
.LBE1075:
	.loc 3 65 5 is_stmt 1 view .LVU2504
.LBB1076:
.LBI1076:
	.loc 3 56 20 view .LVU2505
.LBB1077:
	.loc 3 57 5 view .LVU2506
// src/vole_prg2_aes.h:57:     uint8_t buffer[n_blocks][PERK_PRG2_BLOCK_BYTES] __attribute__((aligned(32))) = {0};
	.loc 3 57 13 is_stmt 0 view .LVU2507
	mov	x2, 288	//,
	mov	w1, 0	//,
	mov	x0, x24	//, tmp167
	bl	memset		//
.LVL296:
	.loc 3 59 5 is_stmt 1 view .LVU2508
	ldr	x2, [sp, 16]	// _9, %sfp
	mov	x1, x25	//, salt
	mov	x0, x24	//, tmp167
	bl	expand_share.constprop.0		//
.LVL297:
	.loc 3 60 5 view .LVU2509
.LBB1078:
.LBI1078:
	.loc 2 26 1 view .LVU2510
.LBB1079:
	.loc 2 29 3 view .LVU2511
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:29:   return __builtin___memcpy_chk (__dest, __src, __len,
	.loc 2 29 10 is_stmt 0 discriminator 1 view .LVU2512
	mov	x1, x24	//, tmp167
	mov	x2, 281	//,
	mov	x0, x20	//, u
	bl	memcpy		//
.LVL298:
	.loc 2 29 10 discriminator 1 view .LVU2513
.LBE1079:
.LBE1078:
.LBE1077:
.LBE1076:
	.loc 3 66 5 is_stmt 1 view .LVU2514
.LBB1080:
.LBI1080:
	.loc 3 56 20 view .LVU2515
.LBB1081:
	.loc 3 57 5 view .LVU2516
// src/vole_prg2_aes.h:57:     uint8_t buffer[n_blocks][PERK_PRG2_BLOCK_BYTES] __attribute__((aligned(32))) = {0};
	.loc 3 57 13 is_stmt 0 view .LVU2517
	mov	x2, 288	//,
	mov	w1, 0	//,
	mov	x0, x24	//, tmp167
	bl	memset		//
.LVL299:
	.loc 3 59 5 is_stmt 1 view .LVU2518
	ldr	x2, [sp, 24]	// _13, %sfp
	mov	x1, x25	//, salt
	mov	x0, x24	//, tmp167
	bl	expand_share.constprop.0		//
.LVL300:
	.loc 3 60 5 view .LVU2519
.LBB1082:
.LBI1082:
	.loc 2 26 1 view .LVU2520
.LBB1083:
	.loc 2 29 3 view .LVU2521
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:29:   return __builtin___memcpy_chk (__dest, __src, __len,
	.loc 2 29 10 is_stmt 0 discriminator 1 view .LVU2522
	mov	x1, x24	//, tmp167
	mov	x2, 281	//,
	add	x0, x21, 1	//, ivtmp.300,
.LVL301:
	.loc 2 29 10 discriminator 1 view .LVU2523
	bl	memcpy		//
.LVL302:
	.loc 2 29 10 discriminator 1 view .LVU2524
.LBE1083:
.LBE1082:
.LBE1081:
.LBE1080:
	.loc 3 67 5 is_stmt 1 view .LVU2525
.LBB1084:
.LBI1084:
	.loc 3 56 20 view .LVU2526
.LBB1085:
	.loc 3 57 5 view .LVU2527
// src/vole_prg2_aes.h:57:     uint8_t buffer[n_blocks][PERK_PRG2_BLOCK_BYTES] __attribute__((aligned(32))) = {0};
	.loc 3 57 13 is_stmt 0 view .LVU2528
	mov	x2, 288	//,
	mov	w1, 0	//,
	mov	x0, x24	//, tmp167
	bl	memset		//
.LVL303:
	.loc 3 59 5 is_stmt 1 view .LVU2529
	ldr	x2, [sp]	//, %sfp
	mov	x1, x25	//, salt
	mov	x0, x24	//, tmp167
	bl	expand_share.constprop.0		//
.LVL304:
	.loc 3 60 5 view .LVU2530
.LBB1086:
.LBI1086:
	.loc 2 26 1 view .LVU2531
.LBB1087:
	.loc 2 29 3 view .LVU2532
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:29:   return __builtin___memcpy_chk (__dest, __src, __len,
	.loc 2 29 10 is_stmt 0 discriminator 1 view .LVU2533
	mov	x1, x24	//, tmp167
	mov	x0, x22	//, tmp275
	mov	x2, 281	//,
	bl	memcpy		//
.LVL305:
	.loc 2 29 10 discriminator 1 view .LVU2534
.LBE1087:
.LBE1086:
.LBE1085:
.LBE1084:
.LBE1090:
	.loc 4 47 9 is_stmt 1 view .LVU2535
.LBB1091:
.LBI1091:
	.file 6 "src/voles.h"
	.loc 6 26 20 view .LVU2536
	.loc 6 28 5 view .LVU2537
.LBB1092:
	.loc 6 28 10 view .LVU2538
	.loc 6 28 28 discriminator 1 view .LVU2539
	.loc 6 29 9 view .LVU2540
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2541
	ldrb	w3, [x23]	//, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2542
	mov	x0, 1	// ivtmp.287,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2543
	ldrb	w4, [x20]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	mov	w9, 61373	// tmp281,
	ldr	x11, [sp, 56]	// tmp276, %sfp
	eor	w8, w3, w4	// tmp236, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	ldp	w5, w3, [sp, 36]	//,, %sfp
	strb	w8, [x23]	// tmp236, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2544
.LVL306:
	.loc 6 28 28 discriminator 1 view .LVU2545
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2546
	ldp	w4, w7, [sp, 44]	//,, %sfp
	mov	w10, -61415	// tmp280,
	ldr	w8, [sp, 52]	//, %sfp
.LVL307:
	.p2align 3,,7
.L47:
	.loc 6 29 9 is_stmt 1 view .LVU2547
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2548
	ldrb	w16, [x23, x0]	//, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2549
	add	x1, x0, 1	// tmp290, ivtmp.287,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2550
	ldrb	w17, [x20, x0]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2551
	add	x15, x0, 2	// ivtmp.287, ivtmp.287,
	add	x14, x0, 3	// ivtmp.287, ivtmp.287,
	add	x18, x0, 4	// ivtmp.287, ivtmp.287,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2552
	eor	w30, w16, w17	// tmp294, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	strb	w30, [x23, x0]	// tmp294, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2553
.LVL308:
	.loc 6 28 28 discriminator 1 view .LVU2554
	.loc 6 29 9 view .LVU2555
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2556
	add	x12, x0, 5	// ivtmp.287, ivtmp.287,
	add	x6, x0, 6	// ivtmp.287, ivtmp.287,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2557
	ldrb	w13, [x23, x1]	//, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2558
	add	x2, x0, 7	// ivtmp.287, ivtmp.287,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2559
	ldrb	w16, [x20, x1]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2560
	add	x0, x0, 8	// ivtmp.287, ivtmp.287,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2561
	eor	w17, w13, w16	// tmp298, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	strb	w17, [x23, x1]	// tmp298, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2562
.LVL309:
	.loc 6 28 28 discriminator 1 view .LVU2563
	.loc 6 29 9 view .LVU2564
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2565
	ldrb	w1, [x23, x15]	//, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	ldrb	w30, [x20, x15]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	eor	w13, w1, w30	// tmp302, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	strb	w13, [x23, x15]	// tmp302, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2566
.LVL310:
	.loc 6 28 28 discriminator 1 view .LVU2567
	.loc 6 29 9 view .LVU2568
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2569
	ldrb	w16, [x23, x14]	//, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	ldrb	w15, [x20, x14]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	eor	w17, w16, w15	// tmp306, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	strb	w17, [x23, x14]	// tmp306, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2570
.LVL311:
	.loc 6 28 28 discriminator 1 view .LVU2571
	.loc 6 29 9 view .LVU2572
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2573
	ldrb	w1, [x23, x18]	//, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	ldrb	w14, [x20, x18]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	eor	w30, w1, w14	// tmp310, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	strb	w30, [x23, x18]	// tmp310, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2574
.LVL312:
	.loc 6 28 28 discriminator 1 view .LVU2575
	.loc 6 29 9 view .LVU2576
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2577
	ldrb	w18, [x23, x12]	//, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	ldrb	w13, [x20, x12]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	eor	w16, w18, w13	// tmp314, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	strb	w16, [x23, x12]	// tmp314, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2578
.LVL313:
	.loc 6 28 28 discriminator 1 view .LVU2579
	.loc 6 29 9 view .LVU2580
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2581
	ldrb	w15, [x23, x6]	//, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	ldrb	w12, [x20, x6]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	eor	w17, w15, w12	// tmp318, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	strb	w17, [x23, x6]	// tmp318, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2582
.LVL314:
	.loc 6 28 28 discriminator 1 view .LVU2583
	.loc 6 29 9 view .LVU2584
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2585
	ldrb	w1, [x23, x2]	//, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	ldrb	w6, [x20, x2]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	eor	w14, w1, w6	// tmp322, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.287_152 * 1]
	strb	w14, [x23, x2]	// tmp322, MEM[(uint8_t *)v_49(D) + ivtmp.287_152 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2586
.LVL315:
	.loc 6 28 28 discriminator 1 view .LVU2587
	cmp	x0, 281	// ivtmp.287,
	bne	.L47		//,
.LVL316:
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2588
.LBE1092:
.LBE1091:
.LBB1093:
.LBB1094:
	.loc 6 29 9 is_stmt 1 view .LVU2589
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2590
	ldrb	w30, [x19]	//, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2591
	mov	x0, 1	// ivtmp.279,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2592
	ldrb	w2, [x20]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	eor	w18, w30, w2	// tmp240, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	strb	w18, [x19]	// tmp240, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2593
.LVL317:
	.loc 6 28 28 discriminator 1 view .LVU2594
	.p2align 3,,7
.L48:
	.loc 6 29 9 view .LVU2595
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2596
	ldrb	w16, [x19, x0]	//, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2597
	add	x1, x0, 1	// tmp289, ivtmp.279,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2598
	ldrb	w12, [x20, x0]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2599
	add	x15, x0, 2	// ivtmp.279, ivtmp.279,
	add	x14, x0, 3	// ivtmp.279, ivtmp.279,
	add	x13, x0, 4	// ivtmp.279, ivtmp.279,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2600
	eor	w17, w16, w12	// tmp326, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	strb	w17, [x19, x0]	// tmp326, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2601
.LVL318:
	.loc 6 28 28 discriminator 1 view .LVU2602
	.loc 6 29 9 view .LVU2603
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2604
	ldrb	w30, [x20, x1]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2605
	add	x12, x0, 5	// ivtmp.279, ivtmp.279,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2606
	ldrb	w18, [x19, x1]	//, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2607
	add	x6, x0, 6	// ivtmp.279, ivtmp.279,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2608
	ldrb	w16, [x20, x15]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2609
	add	x2, x0, 7	// ivtmp.279, ivtmp.279,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2610
	eor	w17, w18, w30	// tmp330, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	strb	w17, [x19, x1]	// tmp330, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2611
.LVL319:
	.loc 6 28 28 discriminator 1 view .LVU2612
	.loc 6 29 9 view .LVU2613
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2614
	ldrb	w30, [x20, x14]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2615
	add	x0, x0, 8	// ivtmp.279, ivtmp.279,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2616
	ldrb	w1, [x19, x15]	//, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	ldrb	w18, [x20, x13]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	eor	w16, w1, w16	// tmp334, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	strb	w16, [x19, x15]	// tmp334, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2617
.LVL320:
	.loc 6 28 28 discriminator 1 view .LVU2618
	.loc 6 29 9 view .LVU2619
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2620
	ldrb	w17, [x20, x12]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	ldrb	w1, [x19, x14]	//, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	ldrb	w15, [x20, x6]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	eor	w30, w1, w30	// tmp338, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	strb	w30, [x19, x14]	// tmp338, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2621
.LVL321:
	.loc 6 28 28 discriminator 1 view .LVU2622
	.loc 6 29 9 view .LVU2623
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2624
	ldrb	w14, [x20, x2]	//, MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	ldrb	w16, [x19, x13]	//, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	eor	w18, w16, w18	// tmp342, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	strb	w18, [x19, x13]	// tmp342, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2625
.LVL322:
	.loc 6 28 28 discriminator 1 view .LVU2626
	.loc 6 29 9 view .LVU2627
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2628
	ldrb	w13, [x19, x12]	//, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	eor	w17, w13, w17	// tmp346, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	strb	w17, [x19, x12]	// tmp346, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2629
.LVL323:
	.loc 6 28 28 discriminator 1 view .LVU2630
	.loc 6 29 9 view .LVU2631
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2632
	ldrb	w12, [x19, x6]	//, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	eor	w1, w12, w15	// tmp350, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	strb	w1, [x19, x6]	// tmp350, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2633
.LVL324:
	.loc 6 28 28 discriminator 1 view .LVU2634
	.loc 6 29 9 view .LVU2635
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2636
	ldrb	w6, [x19, x2]	//, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	eor	w15, w6, w14	// tmp354, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1], MEM[(const uint8_t *)u_47(D) + ivtmp.279_150 * 1]
	strb	w15, [x19, x2]	// tmp354, MEM[(uint8_t *)_19 + ivtmp.279_150 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2637
.LVL325:
	.loc 6 28 28 discriminator 1 view .LVU2638
	cmp	x0, 281	// ivtmp.279,
	bne	.L48		//,
.LVL326:
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2639
.LBE1094:
.LBE1093:
.LBB1095:
.LBB1096:
	.loc 6 29 9 is_stmt 1 view .LVU2640
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2641
	ldrb	w2, [x28, 1]	//, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2642
	mov	x0, 2	// ivtmp.272,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2643
	ldrb	w19, [x22]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	eor	w30, w2, w19	// tmp246, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	strb	w30, [x28, 1]	// tmp246, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2644
.LVL327:
	.loc 6 28 28 discriminator 1 view .LVU2645
	.p2align 3,,7
.L49:
	.loc 6 29 9 view .LVU2646
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2647
	add	x16, x22, x0	// tmp356, tmp275, ivtmp.272
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2648
	ldrb	w18, [x28, x0]	//, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2649
	add	x1, x0, 1	// tmp288, ivtmp.272,
	add	x14, x0, 2	// ivtmp.272, ivtmp.272,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2650
	add	x6, x22, x1	// tmp361, tmp275, tmp288
	add	x30, x22, x14	// tmp366, tmp275, ivtmp.272
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2651
	ldrb	w17, [x16, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2652
	add	x13, x0, 3	// ivtmp.272, ivtmp.272,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2653
	add	x15, x22, x13	// tmp371, tmp275, ivtmp.272
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2654
	add	x12, x0, 4	// ivtmp.272, ivtmp.272,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2655
	eor	w19, w18, w17	// tmp359, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	strb	w19, [x28, x0]	// tmp359, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2656
.LVL328:
	.loc 6 28 28 discriminator 1 view .LVU2657
	.loc 6 29 9 view .LVU2658
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2659
	ldrb	w19, [x6, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2660
	add	x17, x22, x12	// tmp376, tmp275, ivtmp.272
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2661
	ldrb	w2, [x28, x1]	//, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2662
	add	x6, x0, 5	// ivtmp.272, ivtmp.272,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2663
	ldrb	w18, [x30, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2664
	add	x16, x22, x6	// tmp381, tmp275, ivtmp.272
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2665
	eor	w30, w2, w19	// tmp364, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	strb	w30, [x28, x1]	// tmp364, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2666
.LVL329:
	.loc 6 28 28 discriminator 1 view .LVU2667
	.loc 6 29 9 view .LVU2668
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2669
	ldrb	w19, [x15, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2670
	add	x2, x0, 6	// ivtmp.272, ivtmp.272,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2671
	ldrb	w1, [x28, x14]	//, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2672
	add	x15, x22, x2	// tmp386, tmp275, ivtmp.272
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2673
	ldrb	w17, [x17, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2674
	add	x30, x0, 7	// ivtmp.272, ivtmp.272,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2675
	eor	w18, w1, w18	// tmp369, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	strb	w18, [x28, x14]	// tmp369, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2676
.LVL330:
	.loc 6 28 28 discriminator 1 view .LVU2677
	.loc 6 29 9 view .LVU2678
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2679
	ldrb	w16, [x16, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2680
	add	x0, x0, 8	// ivtmp.272, ivtmp.272,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2681
	ldrb	w14, [x28, x13]	//, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	ldrb	w1, [x15, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2682
	add	x15, x22, x30	// tmp391, tmp275, ivtmp.272
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2683
	eor	w19, w14, w19	// tmp374, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	strb	w19, [x28, x13]	// tmp374, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2684
.LVL331:
	.loc 6 28 28 discriminator 1 view .LVU2685
	.loc 6 29 9 view .LVU2686
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2687
	ldrb	w13, [x28, x12]	//, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	ldrb	w18, [x15, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	eor	w17, w13, w17	// tmp379, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	strb	w17, [x28, x12]	// tmp379, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2688
.LVL332:
	.loc 6 28 28 discriminator 1 view .LVU2689
	.loc 6 29 9 view .LVU2690
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2691
	ldrb	w12, [x28, x6]	//, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	eor	w16, w12, w16	// tmp384, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	strb	w16, [x28, x6]	// tmp384, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2692
.LVL333:
	.loc 6 28 28 discriminator 1 view .LVU2693
	.loc 6 29 9 view .LVU2694
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2695
	ldrb	w6, [x28, x2]	//, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	eor	w14, w6, w1	// tmp389, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	strb	w14, [x28, x2]	// tmp389, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2696
.LVL334:
	.loc 6 28 28 discriminator 1 view .LVU2697
	.loc 6 29 9 view .LVU2698
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2699
	ldrb	w2, [x28, x30]	//, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	eor	w1, w2, w18	// tmp394, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.272_130 * 1]
	strb	w1, [x28, x30]	// tmp394, MEM[(uint8_t *)_147 + ivtmp.272_130 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2700
.LVL335:
	.loc 6 28 28 discriminator 1 view .LVU2701
	cmp	x0, 282	// ivtmp.272,
	bne	.L49		//,
.LVL336:
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2702
.LBE1096:
.LBE1095:
.LBB1097:
.LBB1098:
	.loc 6 29 9 is_stmt 1 view .LVU2703
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2704
	ldrb	w15, [x21, 1]	//, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2705
	mov	x0, 2	// ivtmp.264,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2706
	ldrb	w30, [x22]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	eor	w19, w15, w30	// tmp252, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	strb	w19, [x21, 1]	// tmp252, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2707
.LVL337:
	.loc 6 28 28 discriminator 1 view .LVU2708
	.p2align 3,,7
.L50:
	.loc 6 29 9 view .LVU2709
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 is_stmt 0 view .LVU2710
	add	x18, x22, x0	// tmp396, tmp275, ivtmp.264
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2711
	ldrb	w2, [x21, x0]	//, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2712
	add	x1, x0, 1	// tmp287, ivtmp.264,
	add	x14, x0, 2	// ivtmp.264, ivtmp.264,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2713
	add	x6, x22, x1	// tmp401, tmp275, tmp287
	add	x16, x22, x14	// tmp406, tmp275, ivtmp.264
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2714
	ldrb	w17, [x18, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2715
	add	x13, x0, 3	// ivtmp.264, ivtmp.264,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2716
	add	x30, x22, x13	// tmp411, tmp275, ivtmp.264
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2717
	add	x12, x0, 4	// ivtmp.264, ivtmp.264,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2718
	eor	w15, w2, w17	// tmp399, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	strb	w15, [x21, x0]	// tmp399, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2719
.LVL338:
	.loc 6 28 28 discriminator 1 view .LVU2720
	.loc 6 29 9 view .LVU2721
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2722
	ldrb	w19, [x6, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2723
	add	x17, x22, x12	// tmp416, tmp275, ivtmp.264
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2724
	ldrb	w2, [x21, x1]	//, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2725
	add	x6, x0, 5	// ivtmp.264, ivtmp.264,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2726
	ldrb	w18, [x16, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2727
	add	x16, x22, x6	// tmp421, tmp275, ivtmp.264
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2728
	eor	w15, w2, w19	// tmp404, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	strb	w15, [x21, x1]	// tmp404, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2729
.LVL339:
	.loc 6 28 28 discriminator 1 view .LVU2730
	.loc 6 29 9 view .LVU2731
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2732
	ldrb	w30, [x30, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2733
	add	x19, x0, 6	// ivtmp.264, ivtmp.264,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2734
	ldrb	w1, [x21, x14]	//, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2735
	add	x2, x22, x19	// tmp426, tmp275, ivtmp.264
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2736
	ldrb	w17, [x17, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	eor	w18, w1, w18	// tmp409, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	strb	w18, [x21, x14]	// tmp409, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2737
.LVL340:
	.loc 6 28 28 discriminator 1 view .LVU2738
	.loc 6 29 9 view .LVU2739
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2740
	ldrb	w16, [x16, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2741
	add	x1, x0, 7	// ivtmp.264, ivtmp.264,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2742
	ldrb	w14, [x21, x13]	//, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2743
	add	x0, x0, 8	// ivtmp.264, ivtmp.264,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2744
	ldrb	w15, [x2, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 30 view .LVU2745
	add	x2, x22, x1	// tmp431, tmp275, ivtmp.264
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2746
	eor	w30, w14, w30	// tmp414, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	strb	w30, [x21, x13]	// tmp414, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2747
.LVL341:
	.loc 6 28 28 discriminator 1 view .LVU2748
	.loc 6 29 9 view .LVU2749
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2750
	ldrb	w13, [x21, x12]	//, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	ldrb	w18, [x2, -1]	//, MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	eor	w17, w13, w17	// tmp419, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	strb	w17, [x21, x12]	// tmp419, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2751
.LVL342:
	.loc 6 28 28 discriminator 1 view .LVU2752
	.loc 6 29 9 view .LVU2753
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2754
	ldrb	w12, [x21, x6]	//, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	eor	w16, w12, w16	// tmp424, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	strb	w16, [x21, x6]	// tmp424, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2755
.LVL343:
	.loc 6 28 28 discriminator 1 view .LVU2756
	.loc 6 29 9 view .LVU2757
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2758
	ldrb	w6, [x21, x19]	//, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	eor	w14, w6, w15	// tmp429, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	strb	w14, [x21, x19]	// tmp429, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2759
.LVL344:
	.loc 6 28 28 discriminator 1 view .LVU2760
	.loc 6 29 9 view .LVU2761
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2762
	ldrb	w19, [x21, x1]	//, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	eor	w15, w19, w18	// tmp434, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1], MEM[(const uint8_t *)&u2 + -1B + ivtmp.264_78 * 1]
	strb	w15, [x21, x1]	// tmp434, MEM[(uint8_t *)_94 + ivtmp.264_78 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2763
.LVL345:
	.loc 6 28 28 discriminator 1 view .LVU2764
	cmp	x0, 282	// ivtmp.264,
	bne	.L50		//,
.LVL346:
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2765
.LBE1098:
.LBE1097:
.LBE1104:
	.loc 4 37 38 is_stmt 1 discriminator 3 view .LVU2766
	.loc 4 37 28 discriminator 1 view .LVU2767
	add	w27, w27, 4	// ivtmp.297, ivtmp.297,
	add	x21, x21, 562	// ivtmp.300, ivtmp.300,
.LVL347:
	.loc 4 37 28 is_stmt 0 discriminator 1 view .LVU2768
	add	w5, w5, 88	// ivtmp.301, ivtmp.301,
	add	w3, w3, 32	// ivtmp.308, ivtmp.308,
	cmp	w27, w7	// ivtmp.297, _222
	bne	.L51		//,
	mov	w25, w4	// iftmp.1_215, iftmp.1_215
.LVL348:
	.loc 4 37 28 discriminator 1 view .LVU2769
	mov	w24, w8	// <retval>, <retval>
	mov	x22, x11	// tmp276, tmp276
	mov	x28, x23	// v, v
	add	x0, x23, 281	// ivtmp.260, v,
.LBE1106:
.LBB1107:
// src/voles.c:53:     for (unsigned j = 1; j < k; j++) {
	.loc 4 53 19 view .LVU2770
	mov	w26, 1	// j,
	mov	w23, 281	// tmp279,
.LVL349:
.L53:
.LBB1108:
	.loc 4 54 9 is_stmt 1 view .LVU2771
// src/voles.c:54:         unsigned const Ndiv2tothejplus1 = (N / (1 << (j + 1)));
	.loc 4 54 24 is_stmt 0 view .LVU2772
	ldr	w9, [sp, 32]	//, %sfp
// src/voles.c:54:         unsigned const Ndiv2tothejplus1 = (N / (1 << (j + 1)));
	.loc 4 54 57 view .LVU2773
	add	w26, w26, 1	// j, j,
.LVL350:
// src/voles.c:54:         unsigned const Ndiv2tothejplus1 = (N / (1 << (j + 1)));
	.loc 4 54 24 view .LVU2774
	lsr	w10, w9, w26	// Ndiv2tothejplus1, N, j
.LVL351:
	.loc 4 55 9 is_stmt 1 view .LVU2775
.LBB1109:
	.loc 4 55 14 view .LVU2776
	.loc 4 55 32 discriminator 1 view .LVU2777
	cbz	w10, .L58	// Ndiv2tothejplus1,
.LVL352:
	.loc 4 55 32 is_stmt 0 discriminator 1 view .LVU2778
	umaddl	x11, w10, w23, x22	// _38, Ndiv2tothejplus1, tmp279, tmp276
	mov	x3, x22	// ivtmp.250, tmp276
	mov	x4, x22	// ivtmp.252, tmp276
.LVL353:
.L57:
	.loc 4 57 13 is_stmt 1 view .LVU2779
.LBB1110:
.LBB1111:
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2780
	ldrb	w7, [x0]	//, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
.LBE1111:
.LBE1110:
// src/voles.c:57:             xor_vole(v[j], v[j], r[2 * i + 1]);
	.loc 4 57 35 view .LVU2781
	add	x1, x3, 281	// _28, ivtmp.250,
.LVL354:
.LBB1113:
.LBI1110:
	.loc 6 26 20 is_stmt 1 view .LVU2782
	.loc 6 28 5 view .LVU2783
.LBB1112:
	.loc 6 28 10 view .LVU2784
	.loc 6 28 28 discriminator 1 view .LVU2785
	.loc 6 29 9 view .LVU2786
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2787
	ldrb	w8, [x3, 281]	//, MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2788
	mov	x2, 1	// ivtmp.240,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2789
	eor	w30, w7, w8	// tmp258, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1], MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	strb	w30, [x0]	// tmp258, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2790
.LVL355:
	.loc 6 28 28 discriminator 1 view .LVU2791
	.p2align 3,,7
.L55:
	.loc 6 29 9 view .LVU2792
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2793
	ldrb	w13, [x0, x2]	//, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2794
	add	x17, x2, 1	// tmp286, ivtmp.240,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2795
	ldrb	w18, [x1, x2]	//, MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2796
	add	x12, x2, 2	// ivtmp.240, ivtmp.240,
	add	x14, x2, 3	// ivtmp.240, ivtmp.240,
	add	x19, x2, 4	// ivtmp.240, ivtmp.240,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2797
	eor	w16, w13, w18	// tmp438, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1], MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	strb	w16, [x0, x2]	// tmp438, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2798
.LVL356:
	.loc 6 28 28 discriminator 1 view .LVU2799
	.loc 6 29 9 view .LVU2800
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2801
	ldrb	w27, [x1, x17]	//, MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2802
	add	x21, x2, 5	// ivtmp.240, ivtmp.240,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2803
	ldrb	w15, [x0, x17]	//, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2804
	add	x9, x2, 6	// ivtmp.240, ivtmp.240,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2805
	ldrb	w10, [x1, x12]	//, MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2806
	add	x6, x2, 7	// ivtmp.240, ivtmp.240,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2807
	eor	w5, w15, w27	// tmp442, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1], MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	strb	w5, [x0, x17]	// tmp442, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2808
.LVL357:
	.loc 6 28 28 discriminator 1 view .LVU2809
	.loc 6 29 9 view .LVU2810
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2811
	ldrb	w7, [x1, x14]	//, MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2812
	add	x2, x2, 8	// ivtmp.240, ivtmp.240,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2813
	ldrb	w8, [x0, x12]	//, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	ldrb	w30, [x1, x19]	//, MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	eor	w13, w8, w10	// tmp446, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1], MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	strb	w13, [x0, x12]	// tmp446, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2814
.LVL358:
	.loc 6 28 28 discriminator 1 view .LVU2815
	.loc 6 29 9 view .LVU2816
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2817
	ldrb	w17, [x1, x21]	//, MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	ldrb	w18, [x0, x14]	//, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	ldrb	w12, [x1, x9]	//, MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	eor	w16, w18, w7	// tmp450, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1], MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	strb	w16, [x0, x14]	// tmp450, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2818
.LVL359:
	.loc 6 28 28 discriminator 1 view .LVU2819
	.loc 6 29 9 view .LVU2820
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2821
	ldrb	w14, [x1, x6]	//, MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	ldrb	w27, [x0, x19]	//, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	eor	w15, w27, w30	// tmp454, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1], MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	strb	w15, [x0, x19]	// tmp454, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2822
.LVL360:
	.loc 6 28 28 discriminator 1 view .LVU2823
	.loc 6 29 9 view .LVU2824
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2825
	ldrb	w19, [x0, x21]	//, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	eor	w10, w19, w17	// tmp458, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1], MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	strb	w10, [x0, x21]	// tmp458, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2826
.LVL361:
	.loc 6 28 28 discriminator 1 view .LVU2827
	.loc 6 29 9 view .LVU2828
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2829
	ldrb	w21, [x0, x9]	//, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	eor	w5, w21, w12	// tmp462, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1], MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	strb	w5, [x0, x9]	// tmp462, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2830
.LVL362:
	.loc 6 28 28 discriminator 1 view .LVU2831
	.loc 6 29 9 view .LVU2832
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2833
	ldrb	w9, [x0, x6]	//, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	eor	w7, w9, w14	// tmp466, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1], MEM[(const uint8_t *)_28 + ivtmp.240_267 * 1]
	strb	w7, [x0, x6]	// tmp466, MEM[(uint8_t *)_263 + ivtmp.240_267 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2834
.LVL363:
	.loc 6 28 28 discriminator 1 view .LVU2835
	cmp	x2, 281	// ivtmp.240,
	bne	.L55		//,
.LVL364:
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2836
.LBE1112:
.LBE1113:
	.loc 4 58 13 is_stmt 1 view .LVU2837
.LBB1114:
.LBI1114:
	.loc 6 26 20 view .LVU2838
	.loc 6 28 5 view .LVU2839
.LBB1115:
	.loc 6 28 10 view .LVU2840
	.loc 6 28 28 discriminator 1 view .LVU2841
	.loc 6 29 9 view .LVU2842
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2843
	ldrb	w8, [x3]	//, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2844
	mov	x2, 1	// ivtmp.231,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2845
	ldrb	w6, [x1]	//, MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	eor	w30, w8, w6	// tmp262, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1], MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	strb	w30, [x4]	// tmp262, MEM[(uint8_t *)_29 + ivtmp.231_269 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2846
.LVL365:
	.loc 6 28 28 discriminator 1 view .LVU2847
	.p2align 3,,7
.L56:
	.loc 6 29 9 view .LVU2848
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2849
	ldrb	w13, [x3, x2]	//, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2850
	add	x17, x2, 1	// tmp285, ivtmp.231,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2851
	ldrb	w18, [x1, x2]	//, MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2852
	add	x12, x2, 2	// ivtmp.231, ivtmp.231,
	add	x14, x2, 3	// ivtmp.231, ivtmp.231,
	add	x27, x2, 4	// ivtmp.231, ivtmp.231,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2853
	eor	w16, w13, w18	// tmp470, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1], MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	strb	w16, [x4, x2]	// tmp470, MEM[(uint8_t *)_29 + ivtmp.231_269 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2854
.LVL366:
	.loc 6 28 28 discriminator 1 view .LVU2855
	.loc 6 29 9 view .LVU2856
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2857
	add	x19, x2, 5	// ivtmp.231, ivtmp.231,
	add	x21, x2, 6	// ivtmp.231, ivtmp.231,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2858
	ldrb	w15, [x3, x17]	//, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2859
	add	x6, x2, 7	// ivtmp.231, ivtmp.231,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2860
	ldrb	w10, [x1, x17]	//, MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
// src/voles.h:28:     for (unsigned i = 0; i < sizeof(perk_vole_data_t); i++) {
	.loc 6 28 28 discriminator 1 view .LVU2861
	add	x2, x2, 8	// ivtmp.231, ivtmp.231,
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 view .LVU2862
	eor	w5, w15, w10	// tmp474, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1], MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	strb	w5, [x4, x17]	// tmp474, MEM[(uint8_t *)_29 + ivtmp.231_269 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2863
.LVL367:
	.loc 6 28 28 discriminator 1 view .LVU2864
	.loc 6 29 9 view .LVU2865
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2866
	ldrb	w9, [x3, x12]	//, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1]
	ldrb	w7, [x1, x12]	//, MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	eor	w8, w9, w7	// tmp478, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1], MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	strb	w8, [x4, x12]	// tmp478, MEM[(uint8_t *)_29 + ivtmp.231_269 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2867
.LVL368:
	.loc 6 28 28 discriminator 1 view .LVU2868
	.loc 6 29 9 view .LVU2869
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2870
	ldrb	w30, [x3, x14]	//, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1]
	ldrb	w13, [x1, x14]	//, MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	eor	w17, w30, w13	// tmp482, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1], MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	strb	w17, [x4, x14]	// tmp482, MEM[(uint8_t *)_29 + ivtmp.231_269 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2871
.LVL369:
	.loc 6 28 28 discriminator 1 view .LVU2872
	.loc 6 29 9 view .LVU2873
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2874
	ldrb	w18, [x3, x27]	//, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1]
	ldrb	w12, [x1, x27]	//, MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	eor	w14, w18, w12	// tmp486, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1], MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	strb	w14, [x4, x27]	// tmp486, MEM[(uint8_t *)_29 + ivtmp.231_269 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2875
.LVL370:
	.loc 6 28 28 discriminator 1 view .LVU2876
	.loc 6 29 9 view .LVU2877
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2878
	ldrb	w27, [x3, x19]	//, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1]
	ldrb	w16, [x1, x19]	//, MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	eor	w15, w27, w16	// tmp490, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1], MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	strb	w15, [x4, x19]	// tmp490, MEM[(uint8_t *)_29 + ivtmp.231_269 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2879
.LVL371:
	.loc 6 28 28 discriminator 1 view .LVU2880
	.loc 6 29 9 view .LVU2881
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2882
	ldrb	w19, [x3, x21]	//, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1]
	ldrb	w10, [x1, x21]	//, MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	eor	w5, w19, w10	// tmp494, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1], MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	strb	w5, [x4, x21]	// tmp494, MEM[(uint8_t *)_29 + ivtmp.231_269 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2883
.LVL372:
	.loc 6 28 28 discriminator 1 view .LVU2884
	.loc 6 29 9 view .LVU2885
// src/voles.h:29:         out[i] = in0[i] ^ in1[i];
	.loc 6 29 16 is_stmt 0 view .LVU2886
	ldrb	w21, [x3, x6]	//, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1]
	ldrb	w9, [x1, x6]	//, MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	eor	w7, w21, w9	// tmp498, MEM[(uint8_t *)_30 + ivtmp.231_269 * 1], MEM[(const uint8_t *)_28 + ivtmp.231_269 * 1]
	strb	w7, [x4, x6]	// tmp498, MEM[(uint8_t *)_29 + ivtmp.231_269 * 1]
	.loc 6 28 57 is_stmt 1 discriminator 3 view .LVU2887
.LVL373:
	.loc 6 28 28 discriminator 1 view .LVU2888
	cmp	x2, 281	// ivtmp.231,
	bne	.L56		//,
.LVL374:
	.loc 6 28 28 is_stmt 0 discriminator 1 view .LVU2889
.LBE1115:
.LBE1114:
	.loc 4 55 53 is_stmt 1 discriminator 3 view .LVU2890
	.loc 4 55 32 discriminator 1 view .LVU2891
	add	x4, x4, 281	// ivtmp.252, ivtmp.252,
.LVL375:
	.loc 4 55 32 is_stmt 0 discriminator 1 view .LVU2892
	add	x3, x3, 562	// ivtmp.250, ivtmp.250,
	cmp	x11, x4	// _38, ivtmp.252
	bne	.L57		//,
.LVL376:
.L58:
	.loc 4 55 32 discriminator 1 view .LVU2893
.LBE1109:
.LBE1108:
	.loc 4 53 28 is_stmt 1 discriminator 1 view .LVU2894
	add	x0, x0, 281	// ivtmp.260, ivtmp.260,
	cmp	w26, w25	// j, iftmp.1_215
	bne	.L53		//,
.LVL377:
	.loc 4 53 28 is_stmt 0 discriminator 1 view .LVU2895
.LBE1107:
.LBB1116:
	.loc 4 61 28 is_stmt 1 discriminator 1 view .LVU2896
	cmp	w24, w26	// <retval>, j
	bls	.L59		//,
	.loc 4 62 9 view .LVU2897
.LVL378:
.LBB1117:
.LBI1117:
	.loc 2 57 1 view .LVU2898
.LBB1118:
	.loc 2 59 3 view .LVU2899
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:59:   return __builtin___memset_chk (__dest, __ch, __len,
	.loc 2 59 10 is_stmt 0 discriminator 1 view .LVU2900
	add	x0, x28, 3091	//, v,
.LVL379:
	.loc 2 59 10 discriminator 1 view .LVU2901
	mov	x2, 281	//,
	mov	w1, 0	//,
	bl	memset		//
.LVL380:
	.loc 2 59 10 discriminator 1 view .LVU2902
.LBE1118:
.LBE1117:
	.loc 4 61 35 is_stmt 1 discriminator 3 view .LVU2903
	.loc 4 61 28 discriminator 1 view .LVU2904
.L59:
	.loc 4 61 28 is_stmt 0 discriminator 1 view .LVU2905
.LBE1116:
	.loc 4 65 5 is_stmt 1 view .LVU2906
.LBB1119:
.LBI1119:
	.loc 2 26 1 view .LVU2907
.LBB1120:
	.loc 2 29 3 view .LVU2908
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:29:   return __builtin___memcpy_chk (__dest, __src, __len,
	.loc 2 29 10 is_stmt 0 discriminator 1 view .LVU2909
	mov	x0, x20	//, u
.LBE1120:
.LBE1119:
// src/voles.c:67: }
	.loc 4 67 1 view .LVU2910
	add	x25, sp, 573440	// tmp611,,
	adrp	x20, :got:__stack_chk_guard	// tmp273,
	ldr	x20, [x20, :got_lo12:__stack_chk_guard]	// tmp273,
.LVL381:
.LBB1123:
.LBB1121:
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:29:   return __builtin___memcpy_chk (__dest, __src, __len,
	.loc 2 29 10 discriminator 1 view .LVU2911
	mov	x1, x22	//, tmp276
.LBE1121:
.LBE1123:
// src/voles.c:67: }
	.loc 4 67 1 view .LVU2912
	add	x25, x25, 64	// tmp611, tmp611,
.LBB1124:
.LBB1122:
// /usr/include/aarch64-linux-gnu/bits/string_fortified.h:29:   return __builtin___memcpy_chk (__dest, __src, __len,
	.loc 2 29 10 discriminator 1 view .LVU2913
	mov	x2, 281	//,
	bl	memcpy		//
.LVL382:
	.loc 2 29 10 discriminator 1 view .LVU2914
.LBE1122:
.LBE1124:
	.loc 4 66 5 is_stmt 1 view .LVU2915
// src/voles.c:67: }
	.loc 4 67 1 is_stmt 0 view .LVU2916
	ldr	x3, [x25, 2648]	// tmp505, D.6939
	ldr	x1, [x20]	// tmp506,
	subs	x3, x3, x1	// tmp505, tmp506
	mov	x1, 0	// tmp506
	bne	.L123		//,
	add	sp, sp, 2720	//,,
	.cfi_remember_state
	.cfi_def_cfa_offset 573440
	add	sp, sp, 573440	//,,
	.cfi_def_cfa_offset 0
	mov	w0, w24	//, <retval>
	ldp	x19, x20, [sp, 16]	//,,
	ldp	x21, x22, [sp, 32]	//,,
	ldp	x23, x24, [sp, 48]	//,,
	ldp	x25, x26, [sp, 64]	//,,
.LVL383:
	.loc 4 67 1 view .LVU2917
	ldp	x27, x28, [sp, 80]	//,,
.LVL384:
	.loc 4 67 1 view .LVU2918
	ldp	x29, x30, [sp], 96	//,,,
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
	ret	
.LVL385:
.L45:
	.cfi_restore_state
.LBB1125:
.LBB1105:
.LBB1099:
.LBB1059:
	.loc 5 120 9 is_stmt 1 view .LVU2919
	.loc 5 124 5 view .LVU2920
	.loc 5 124 5 is_stmt 0 view .LVU2921
.LBE1059:
.LBE1099:
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 72 discriminator 1 view .LVU2922
	add	w9, w3, 8	// tmp195, ivtmp.308,
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 21 discriminator 1 view .LVU2923
	add	w15, w3, 16	// tmp198, ivtmp.308,
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 21 discriminator 1 view .LVU2924
	ubfiz	x14, x3, 5, 32	// tmp193, ivtmp.308,,
.LBB1100:
.LBB1054:
// src/ggm_tree.h:120:         l_index =
	.loc 5 120 17 view .LVU2925
	add	w10, w3, w10	// l_index, ivtmp.308, tmp280
.LBE1054:
.LBE1100:
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 72 discriminator 1 view .LVU2926
	add	x16, x26, x9, lsl 5	// _9, ggm_tree, tmp195,
// src/voles.c:42:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 2)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 3)]};
	.loc 4 42 21 discriminator 1 view .LVU2927
	add	x17, x26, x15, lsl 5	// _13, ggm_tree, tmp198,
// src/voles.c:41:             ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 0)], ggm_tree[ggm_tree_leaf_index(subtree, 4 * i + 1)],
	.loc 4 41 21 discriminator 1 view .LVU2928
	add	x18, x26, x14	// _5, ggm_tree, tmp193
.LVL386:
.LBB1101:
	.loc 5 114 24 is_stmt 1 view .LVU2929
.LBB1048:
	.loc 5 115 5 view .LVU2930
	.loc 5 117 5 view .LVU2931
	.loc 5 120 9 view .LVU2932
	.loc 5 124 5 view .LVU2933
	.loc 5 124 5 is_stmt 0 view .LVU2934
.LBE1048:
.LBE1101:
.LBB1102:
	.loc 5 114 24 is_stmt 1 view .LVU2935
.LBB1065:
	.loc 5 115 5 view .LVU2936
	.loc 5 117 5 view .LVU2937
	.loc 5 120 9 view .LVU2938
	.loc 5 124 5 view .LVU2939
	.loc 5 124 5 is_stmt 0 view .LVU2940
.LBE1065:
.LBE1102:
.LBB1103:
	.loc 5 114 24 is_stmt 1 view .LVU2941
.LBB1055:
	.loc 5 115 5 view .LVU2942
	.loc 5 117 5 view .LVU2943
	.loc 5 120 9 view .LVU2944
	.loc 5 120 9 is_stmt 0 view .LVU2945
	b	.L46		//
.LVL387:
.L62:
	.loc 5 120 9 view .LVU2946
.LBE1055:
.LBE1103:
.LBE1105:
.LBE1125:
.LBB1126:
.LBB1039:
// src/ggm_tree.h:156:     return (subtree < PERK_PARAM_TAU1 ? PERK_PARAM_KAPPA1 : PERK_PARAM_KAPPA2);
	.loc 5 156 59 discriminator 1 view .LVU2947
	mov	w27, 12	// iftmp.1_215,
.LBE1039:
.LBE1126:
// src/voles.c:30:     unsigned const N = 1 << k;
	.loc 4 30 20 view .LVU2948
	mov	w1, 4096	// N,
.LVL388:
// src/voles.c:31:     unsigned const mu = (subtree < PERK_PARAM_TAU_PRIME ? PERK_PARAM_MU1 : PERK_PARAM_MU2);
	.loc 4 31 74 discriminator 1 view .LVU2949
	mov	w26, w27	// <retval>, iftmp.1_215
.LBB1127:
.LBB1040:
	mov	w21, 1024	// prephitmp_258,
.LBE1040:
.LBE1127:
// src/voles.c:30:     unsigned const N = 1 << k;
	.loc 4 30 20 view .LVU2950
	str	w1, [sp, 32]	// N, %sfp
	b	.L44		//
.LVL389:
.L123:
// src/voles.c:67: }
	.loc 4 67 1 view .LVU2951
	bl	__stack_chk_fail		//
.LVL390:
	.cfi_endproc
.LFE82:
	.size	sig_perk_convert_to_vole, .-sig_perk_convert_to_vole
	.align	2
	.p2align 4,,11
	.global	sig_perk_vole_commit
	.type	sig_perk_vole_commit, %function

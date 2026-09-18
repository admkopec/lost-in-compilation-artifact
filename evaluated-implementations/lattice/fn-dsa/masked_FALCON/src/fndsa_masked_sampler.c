/* Falcon masked-SamplerZ adapter for the c-fn-dsa FFSampling engine. */

#include "sign_inner.h"

#include "gadgets.h"
#include "secfpr.h"
#include "utils.h"

static uint64_t
next_shake_u64(void *ctx)
{
	return shake_next_u64((shake_context *)ctx);
}

int32_t
sampler_next(sampler_state *ss, fpr mu, fpr isigma)
{
	maskedb_t masked_mu;
	maskedb_t masked_isigma;
	maskedb_t masked_z;
	uint64_t z;

	/*
	 * The semantic stream feeds Falcon's 72-bit BaseSampler, sign bit and
	 * Bernoulli test.  mask_pc is consumed only by sharing/refresh gadgets.
	 */
	masked_falcon_set_random_sources(
		next_shake_u64, &ss->pc, next_shake_u64, &ss->mask_pc);
	MaskB(masked_mu, mu);
	MaskB(masked_isigma, isigma);
	SamplerZ_isigma(masked_z, masked_mu, masked_isigma, ss->logn);
	UnmaskB(&z, masked_z);
	masked_falcon_clear_random_sources();

	/* Deliberately do not unpoison z: the sample remains secret. */
	return (int32_t)fpr_rint((fpr)z);
}

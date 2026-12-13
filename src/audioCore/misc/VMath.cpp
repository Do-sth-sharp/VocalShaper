/*****************************************************************/ /**
 * \file	VMath.cpp
 * \brief	Vectorized Math Operations
 * 
 * \author	Github@FangCunWuChang
 * \date	December 2026
 * \details	This file contains vectorized math operations for audio processing.
 *			This file is a part of the VocalShaper project.
 *********************************************************************/

#include "VMath.h"

#if VS_SIMD_SSE3 || VS_SIMD_AVX2 || VS_SIMD_AVX512F
#include <immintrin.h>
#endif//VS_SIMD_SSE3 || VS_SIMD_AVX2 || VS_SIMD_AVX512F

#if VS_SIMD_ARM_NEON
#include <arm_neon.h>
#endif//VS_SIMD_ARM_NEON

#if VS_SIMD_ARM_SVE
#include <arm_sve.h>
#include <cpuinfo_aarch64.h>
#endif//VS_SIMD_ARM_SVE

#if VS_SIMD_ARM_SME
#include <arm_sme.h>
#include <cpuinfo_aarch64.h>
#endif//VS_SIMD_ARM_SME

namespace vMath {
static void copyDataNormal(float* dst, const float* src, int length) {
	std::memcpy(dst, src, length * sizeof(float));
}

static void addDataNormal(float* dst, const float* src, int length) {
	for (int i = 0; i < length; i++) {
		dst[i] = dst[i] + src[i];
	}
}

static void fillDataNormal(float* dst, float data, int length) {
	for (int i = 0; i < length; i++) {
		dst[i] = data;
	}
}

static void averageDataNormal(float* dst, const float* src, int length) {
	for (int i = 0; i < length; i++) {
		dst[i] = (dst[i] + src[i]) / 2.f;
	}
}

static float RMSNormal(const float* src, int length) {
	float sum = 0.0;
	for (int i = 0; i < length; i++) {
		sum += src[i] * src[i];
	}

	float mean = sum / length;
	return std::sqrt(mean);
}

static void resampleNormal(int start, float* dst, const float* src,
						   int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	double ratio = srcSampleRate / dstSampleRate;

	dstLength = std::min(dstLength, (int)(srcLength / ratio));

	for (int i = start; i < dstLength; i++) {
		double srcIndex = i * ratio;
		int srcIndexLeft = std::floor(srcIndex);
		int srcIndexRight = std::ceil(srcIndex);
		double srcPer = srcIndex - srcIndexLeft;

		dst[i] = src[srcIndexLeft] * (1 - srcPer) + src[srcIndexRight] * srcPer;
	}
}

static void gainNormal(float* dst, const float* src, float gain, int length) {
	for (int i = 0; i < length; i++) {
		dst[i] = src[i] * gain;
	}
}

static void gainRampNormal(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	if (length <= 1) {
		// Special case: use average gain to avoid division by zero
		float gain = (gainStart + gainEnd) * 0.5f;
		for (int i = 0; i < length; i++) {
			dst[i] = src[i] * gain;
		}
		return;
	}

	for (int i = 0; i < length; i++) {
		float gain = gainStart + (gainEnd - gainStart) * (i / (float)(length - 1));
		dst[i] = src[i] * gain;
	}
}

#if VS_SIMD_ARM_NEON
VS_SIMD_TARGET_ARM_NEON
static void copyDataNeon(float* dst, const float* src, int length) {
	int clipSize = sizeof(float32x4_t) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	for (int i = 0; i < clipMax; i += clipSize) {
		float32x4_t data = vld1q_f32(&(src[i]));
		vst1q_f32(&(dst[i]), data);
	}

	copyDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_ARM_NEON
static void addDataNeon(float* dst, const float* src, int length) {
	int clipSize = sizeof(float32x4_t) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	for (int i = 0; i < clipMax; i += clipSize) {
		float32x4_t data0 = vld1q_f32(&(dst[i]));
		float32x4_t data1 = vld1q_f32(&(src[i]));
		float32x4_t result = vaddq_f32(data0, data1);
		vst1q_f32(&(dst[i]), result);
	}

	addDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_ARM_NEON
static void fillDataNeon(float* dst, float data, int length) {
	int clipSize = sizeof(float32x4_t) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	float32x4_t dataV = vdupq_n_f32(data);
	for (int i = 0; i < clipMax; i += clipSize) {
		vst1q_f32(&(dst[i]), dataV);
	}

	fillDataNormal(&(dst[clipMax]), data, length - clipMax);
}

VS_SIMD_TARGET_ARM_NEON
static void averageDataNeon(float* dst, const float* src, int length) {
	int clipSize = sizeof(float32x4_t) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	for (int i = 0; i < clipMax; i += clipSize) {
		float32x4_t data0 = vld1q_f32(&(dst[i]));
		float32x4_t data1 = vld1q_f32(&(src[i]));
		float32x4_t sum = vaddq_f32(data0, data1);
		float32x4_t result = vmulq_n_f32(sum, 0.5f);
		vst1q_f32(&(dst[i]), result);
	}

	averageDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_ARM_NEON
static float RMSNeon(const float* src, int length) {
	int clipSize = sizeof(float32x4_t) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	float32x4_t sumV = vdupq_n_f32(0.0f);
	for (int i = 0; i < clipMax; i += clipSize) {
		float32x4_t data = vld1q_f32(&(src[i]));
		float32x4_t dataSq = vmulq_f32(data, data);
		sumV = vaddq_f32(sumV, dataSq);
	}

	float sum = vaddvq_f32(sumV);
	for (int i = clipMax; i < length; i++) {
		sum += src[i] * src[i];
	}

	float mean = sum / length;
	return std::sqrt(mean);
}

VS_SIMD_TARGET_ARM_NEON
static float32x4_t vgatherq_f32(const float* src, int32x4_t index) {
	int32_t idx[4];
	vst1q_s32(idx, index);

	if (idx[1] == idx[0] + 1 && idx[2] == idx[1] + 1 && idx[3] == idx[2] + 1) {
		return vld1q_f32(&src[idx[0]]);
	}

	if (idx[0] == idx[1] && idx[1] == idx[2] && idx[2] == idx[3]) {
		return vdupq_n_f32(src[idx[0]]);
	}

	float tmp[4];
	tmp[0] = src[idx[0]];
	tmp[1] = src[idx[1]];
	tmp[2] = src[idx[2]];
	tmp[3] = src[idx[3]];
	return vld1q_f32(tmp);
};

VS_SIMD_TARGET_ARM_NEON
static void resampleNeon(int start, float* dst, const float* src,
	int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	double ratio = srcSampleRate / dstSampleRate;

	dstLength = std::min(dstLength, (int)(srcLength / ratio));

	int clipSize = sizeof(float32x4_t) / sizeof(float);
	int clipNum = (dstLength - start) / clipSize;
	int clipMax = start + clipNum * clipSize;

	float32x4_t oneV = vdupq_n_f32(1.0f);
	float32x4_t zeroV = vdupq_n_f32(0.0f);
	int32x4_t oneI = vdupq_n_s32(1);

	float increaseList[4] = { 0, 1, 2, 3 };
	float32x4_t increaseV = vld1q_f32(increaseList);

	for (int i = start; i < clipMax; i += clipSize) {
		float32x4_t baseIndex = vdupq_n_f32((float)i);
		float32x4_t index = vaddq_f32(baseIndex, increaseV);

		float32x4_t srcIndex = vmulq_n_f32(index, ratio);

		float32x4_t srcIndexLeft = vrndmq_f32(srcIndex);
		float32x4_t srcIndexRight = vrndpq_f32(srcIndex);

		int32x4_t srcIndexLeftI = vcvtq_s32_f32(srcIndexLeft);
		int32x4_t srcIndexRightI = vcvtq_s32_f32(srcIndexRight);

		float32x4_t srcPer = vsubq_f32(srcIndex, srcIndexLeft);

		float32x4_t srcLeftValues = vgatherq_f32(src, srcIndexLeftI);
		float32x4_t srcRightValues = vgatherq_f32(src, srcIndexRightI);
		float32x4_t rLeft = vsubq_f32(oneV, srcPer);
		float32x4_t rRight = vsubq_f32(srcPer, zeroV);
		float32x4_t dstLeftValues = vmulq_f32(srcLeftValues, rLeft);
		float32x4_t dstRightValues = vmulq_f32(srcRightValues, rRight);
		float32x4_t result = vaddq_f32(dstLeftValues, dstRightValues);

		vst1q_f32(&(dst[i]), result);
	}

	resampleNormal(clipMax, dst, src, dstLength, srcLength, dstSampleRate, srcSampleRate);
}

VS_SIMD_TARGET_ARM_NEON
static void gainNeon(float* dst, const float* src, float gain, int length) {
	int clipSize = sizeof(float32x4_t) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	float32x4_t gainV = vdupq_n_f32(gain);
	for (int i = 0; i < clipMax; i += clipSize) {
		float32x4_t data = vld1q_f32(&(src[i]));
		float32x4_t result = vmulq_f32(data, gainV);
		vst1q_f32(&(dst[i]), result);
	}

	gainNormal(&(dst[clipMax]), &(src[clipMax]), gain, length - clipMax);
}

VS_SIMD_TARGET_ARM_NEON
static void gainRampNeon(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	if (length <= 1) {
		// Special case: use average gain to avoid division by zero
		float gain = (gainStart + gainEnd) * 0.5f;
		for (int i = 0; i < length; i++) {
			dst[i] = src[i] * gain;
		}
		return;
	}

	int clipSize = sizeof(float32x4_t) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	float32x4_t gainStartV = vdupq_n_f32(gainStart);
	float32x4_t gainEndV = vdupq_n_f32(gainEnd);
	const float increaseArr[4] = {0.f, 1.f, 2.f, 3.f};
	float32x4_t increase = vld1q_f32(increaseArr);
	float32x4_t lengthV = vdupq_n_f32((float)(length - 1));

	for (int i = 0; i < clipMax; i += clipSize) {
		float32x4_t base = vdupq_n_f32((float)i);
		float32x4_t index = vaddq_f32(base, increase);

		float32x4_t ratio = vdivq_f32(index, lengthV);

		float32x4_t gainDiff = vsubq_f32(gainEndV, gainStartV);
		float32x4_t gainV = vmlaq_f32(gainStartV, gainDiff, ratio);

		float32x4_t data = vld1q_f32(&(src[i]));
		float32x4_t result = vmulq_f32(data, gainV);
		vst1q_f32(&(dst[i]), result);
	}

	gainRampNormal(&(dst[clipMax]), &(src[clipMax]),
				   gainStart + (gainEnd - gainStart) * (clipMax / (float)(length - 1)),
				   gainEnd, length - clipMax);
}

#else//VS_SIMD_ARM_NEON
static void copyDataNeon(float* dst, const float* src, int length) {
	copyDataNormal(dst, src, length);
}

static void addDataNeon(float* dst, const float* src, int length) {
	addDataNormal(dst, src, length);
}

static void fillDataNeon(float* dst, float data, int length) {
	fillDataNormal(dst, data, length);
}

static void averageDataNeon(float* dst, const float* src, int length) {
	averageDataNormal(dst, src, length);
}

static float RMSNeon(const float* src, int length) {
	return RMSNormal(src, length);
}

static void resampleNeon(int start, float* dst, const float* src,
						 int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	resampleNormal(start, dst, src, dstLength, srcLength, dstSampleRate, srcSampleRate);
}

static void gainNeon(float* dst, const float* src, float gain, int length) {
	gainNormal(dst, src, gain, length);
}

static void gainRampNeon(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	gainRampNormal(dst, src, gainStart, gainEnd, length);
}

#endif//VS_SIMD_ARM_NEON

#if VS_SIMD_ARM_SME
VS_SIMD_TARGET_ARM_SME
static void copyDataSME(float* dst, const float* src, int length) {
	for (int i = 0; i < length; i += svcntsw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svfloat32_t data = svld1(pred, &(src[i]));
		svst1(pred, &(dst[i]), data);
	}
}

VS_SIMD_TARGET_ARM_SME
static void addDataSME(float* dst, const float* src, int length) {
	for (int i = 0; i < length; i += svcntsw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svfloat32_t data0 = svld1(pred, &(dst[i]));
		svfloat32_t data1 = svld1(pred, &(src[i]));
		svfloat32_t result = svadd_f32_m(pred, data0, data1);
		svst1(pred, &(dst[i]), result);
	}
}

VS_SIMD_TARGET_ARM_SME
static void fillDataSME(float* dst, float data, int length) {
	svfloat32_t dataV = svdup_f32(data);
	for (int i = 0; i < length; i += svcntsw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svst1(pred, &(dst[i]), dataV);
	}
}

VS_SIMD_TARGET_ARM_SME
static void averageDataSME(float* dst, const float* src, int length) {
	for (int i = 0; i < length; i += svcntsw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svfloat32_t data0 = svld1(pred, &(dst[i]));
		svfloat32_t data1 = svld1(pred, &(src[i]));
		svfloat32_t sum = svadd_f32_m(pred, data0, data1);
		svfloat32_t result = svmul_n_f32_m(pred, sum, 0.5f);
		svst1(pred, &(dst[i]), result);
	}
}

VS_SIMD_TARGET_ARM_SME
static float RMSSME(const float* src, int length)
__arm_streaming __arm_inout("za") {
	if (length <= 0) { return 0.0f; }

	svzero_za();
	const svbool_t rowPred = svwhilelt_b32(0, 1);

	for (int i = 0; i < length; i += svcntsw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svfloat32_t data = svld1(pred, &(src[i]));
		svfloat32_t dataSq = svmul_f32_m(pred, data, data);
		// One-hot row vector maps accumulation to ZA row 0, producing a matrix-backed vector sum.
		svmopa_za32_f32_m(0, rowPred, pred, svdup_n_f32(1.0f), dataSq);
	}

	svfloat32_t row0 = svread_hor_za32_f32_m(svdup_n_f32(0.0f), svptrue_b32(), 0, 0);
	float sum = svaddv_f32(svptrue_b32(), row0);

	float mean = sum / length;
	return std::sqrt(mean);
}

VS_SIMD_TARGET_ARM_SME
static void resampleSME(int start, float* dst, const float* src,
	int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	double ratio = srcSampleRate / dstSampleRate;

	dstLength = std::min(dstLength, (int)(srcLength / ratio));

	svfloat32_t oneV = svdup_f32(1.0f);
	svfloat32_t zeroV = svdup_f32(0.0f);

	for (int i = start; i < dstLength; i += svcntsw()) {
		svbool_t pred = svwhilelt_b32(i, dstLength);

		svint32_t indexI = svindex_s32(i, 1);
		svfloat32_t index = svcvt_f32_s32_x(pred, indexI);

		svfloat32_t srcIndex = svmul_n_f32_x(pred, index, (float)ratio);

		svfloat32_t srcIndexLeft = svrintm_f32_x(pred, srcIndex);
		svfloat32_t srcIndexRight = svrintp_f32_x(pred, srcIndex);

		svint32_t srcIndexLeftI = svcvt_s32_f32_x(pred, srcIndexLeft);
		svint32_t srcIndexRightI = svcvt_s32_f32_x(pred, srcIndexRight);

		svfloat32_t srcPer = svsub_f32_m(pred, srcIndex, srcIndexLeft);

		svfloat32_t srcLeftValues = svld1_gather_s32offset_f32(pred, src, srcIndexLeftI);
		svfloat32_t srcRightValues = svld1_gather_s32offset_f32(pred, src, srcIndexRightI);
		svfloat32_t rLeft = svsub_f32_m(pred, oneV, srcPer);
		svfloat32_t rRight = svsub_f32_m(pred, srcPer, zeroV);
		svfloat32_t dstLeftValues = svmul_f32_m(pred, srcLeftValues, rLeft);
		svfloat32_t dstRightValues = svmul_f32_m(pred, srcRightValues, rRight);
		svfloat32_t result = svadd_f32_m(pred, dstLeftValues, dstRightValues);
		svst1(pred, &(dst[i]), result);
	}
}

VS_SIMD_TARGET_ARM_SME
static void gainSME(float* dst, const float* src, float gain, int length) {
	svfloat32_t gainV = svdup_f32(gain);
	for (int i = 0; i < length; i += svcntsw()) {
		svbool_t pred = svwhilelt_b32(i, length);
		svfloat32_t data = svld1(pred, &(src[i]));
		svfloat32_t result = svmul_f32_m(pred, data, gainV);
		svst1(pred, &(dst[i]), result);
	}
}

VS_SIMD_TARGET_ARM_SME
static void gainRampSME(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	if (length <= 1) {
		float gain = (gainStart + gainEnd) * 0.5f;
		for (int i = 0; i < length; i++) {
			dst[i] = src[i] * gain;
		}
		return;
	}

	svfloat32_t gainStartV = svdup_f32(gainStart);
	svfloat32_t gainEndV = svdup_f32(gainEnd);
	svfloat32_t lengthV = svdup_f32((float)(length - 1));

	for (int i = 0; i < length; i += svcntsw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svint32_t indexI = svindex_s32(i, 1);
		svfloat32_t index = svcvt_f32_s32_x(pred, indexI);

		svfloat32_t ratio = svdiv_f32_x(pred, index, lengthV);

		svfloat32_t gainDiff = svsub_f32_m(pred, gainEndV, gainStartV);
		svfloat32_t gainV = svmla_f32_m(pred, gainStartV, gainDiff, ratio);
		svfloat32_t data = svld1(pred, &(src[i]));
		svfloat32_t result = svmul_f32_m(pred, data, gainV);
		svst1(pred, &(dst[i]), result);
	}
}

#else//VS_SIMD_ARM_SME
static void copyDataSME(float* dst, const float* src, int length) {
	copyDataNeon(dst, src, length);
}

static void addDataSME(float* dst, const float* src, int length) {
	addDataNeon(dst, src, length);
}

static void fillDataSME(float* dst, float data, int length) {
	fillDataNeon(dst, data, length);
}

static void averageDataSME(float* dst, const float* src, int length) {
	averageDataNeon(dst, src, length);
}

static float RMSSME(const float* src, int length) {
	return RMSNeon(src, length);
}

static void resampleSME(int start, float* dst, const float* src,
						int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	resampleNeon(start, dst, src, dstLength, srcLength, dstSampleRate, srcSampleRate);
}

static void gainSME(float* dst, const float* src, float gain, int length) {
	gainNeon(dst, src, gain, length);
}

static void gainRampSME(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	gainRampNeon(dst, src, gainStart, gainEnd, length);
}

#endif//VS_SIMD_ARM_SME

#if VS_SIMD_ARM_SVE
VS_SIMD_TARGET_ARM_SVE
static void copyDataSVE(float* dst, const float* src, int length) {
	for (int i = 0; i < length; i += svcntw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svfloat32_t data = svld1(pred, &(src[i]));
		svst1(pred, &(dst[i]), data);
	}
}

VS_SIMD_TARGET_ARM_SVE
static void addDataSVE(float* dst, const float* src, int length) {
	for (int i = 0; i < length; i += svcntw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svfloat32_t data0 = svld1(pred, &(dst[i]));
		svfloat32_t data1 = svld1(pred, &(src[i]));
		svfloat32_t result = svadd_f32_m(pred, data0, data1);
		svst1(pred, &(dst[i]), result);
	}
}

VS_SIMD_TARGET_ARM_SVE
static void fillDataSVE(float* dst, float data, int length) {
	svfloat32_t dataV = svdup_f32(data);
	for (int i = 0; i < length; i += svcntw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svst1(pred, &(dst[i]), dataV);
	}
}

VS_SIMD_TARGET_ARM_SVE
static void averageDataSVE(float* dst, const float* src, int length) {
	for (int i = 0; i < length; i += svcntw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svfloat32_t data0 = svld1(pred, &(dst[i]));
		svfloat32_t data1 = svld1(pred, &(src[i]));
		svfloat32_t sum = svadd_f32_m(pred, data0, data1);
		svfloat32_t result = svmul_n_f32_m(pred, sum, 0.5f);
		svst1(pred, &(dst[i]), result);
	}
}

VS_SIMD_TARGET_ARM_SVE
static float RMSSVE(const float* src, int length) {
	svfloat32_t sumV = svdup_n_f32(0.0f);
	for (int i = 0; i < length; i += svcntw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svfloat32_t data = svld1(pred, &(src[i]));
		svfloat32_t dataSq = svmul_f32_m(pred, data, data);

		sumV = svadd_f32_m(pred, sumV, dataSq);
	}
	float sum = svaddv_f32(svptrue_b32(), sumV);

	float mean = sum / length;
	return std::sqrt(mean);
}

VS_SIMD_TARGET_ARM_SVE
static void resampleSVE(int start, float* dst, const float* src,
	int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	double ratio = srcSampleRate / dstSampleRate;

	dstLength = std::min(dstLength, (int)(srcLength / ratio));

	svfloat32_t oneV = svdup_f32(1.0f);
	svfloat32_t zeroV = svdup_f32(0.0f);
	svint32_t oneI = svdup_s32(1);

	for (int i = start; i < dstLength; i += svcntw()) {
		svbool_t pred = svwhilelt_b32(i, dstLength);

		svint32_t indexI = svindex_s32(i, 1);
		svfloat32_t index = svcvt_f32_s32_m(index, pred, indexI);

		svfloat32_t srcIndex = svmul_n_f32_m(pred, index, ratio);

		svfloat32_t srcIndexLeft = svrintm_f32_m(srcIndexLeft, pred, srcIndex);
		svfloat32_t srcIndexRight = svrintp_f32_m(srcIndexRight, pred, srcIndex);

		svint32_t srcIndexLeftI = svcvt_s32_f32_m(srcIndexLeftI, pred, srcIndexLeft);
		svint32_t srcIndexRightI = svcvt_s32_f32_m(srcIndexRightI, pred, srcIndexRight);

		svfloat32_t srcPer = svsub_f32_m(pred, srcIndex, srcIndexLeft);

		svfloat32_t srcLeftValues = svld1_gather_s32offset_f32(pred, src, srcIndexLeftI);
		svfloat32_t srcRightValues = svld1_gather_s32offset_f32(pred, src, srcIndexRightI);
		svfloat32_t rLeft = svsub_f32_m(pred, oneV, srcPer);
		svfloat32_t rRight = svsub_f32_m(pred, srcPer, zeroV);
		svfloat32_t dstLeftValues = svmul_f32_m(pred, srcLeftValues, rLeft);
		svfloat32_t dstRightValues = svmul_f32_m(pred, srcRightValues, rRight);
		svfloat32_t result = svadd_f32_m(pred, dstLeftValues, dstRightValues);

		svst1(pred, &(dst[i]), result);
	}
}

VS_SIMD_TARGET_ARM_SVE
static void gainSVE(float* dst, const float* src, float gain, int length) {
	svfloat32_t gainV = svdup_f32(gain);
	for (int i = 0; i < length; i += svcntw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svfloat32_t data = svld1(pred, &(src[i]));
		svfloat32_t result = svmul_f32_m(pred, data, gainV);
		svst1(pred, &(dst[i]), result);
	}
}

VS_SIMD_TARGET_ARM_SVE
static void gainRampSVE(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	if (length <= 1) {
		// Special case: use average gain to avoid division by zero
		float gain = (gainStart + gainEnd) * 0.5f;
		for (int i = 0; i < length; i++) {
			dst[i] = src[i] * gain;
		}
		return;
	}

	svfloat32_t gainStartV = svdup_f32(gainStart);
	svfloat32_t gainEndV = svdup_f32(gainEnd);
	svfloat32_t lengthV = svdup_f32((float)(length - 1));

	for (int i = 0; i < length; i += svcntw()) {
		svbool_t pred = svwhilelt_b32(i, length);

		svint32_t indexI = svindex_s32(i, 1);
		svfloat32_t index = svcvt_f32_s32_m(index, pred, indexI);

		svfloat32_t ratio = svdiv_f32_m(pred, index, lengthV);

		svfloat32_t gainDiff = svsub_f32_m(pred, gainEndV, gainStartV);
		svfloat32_t gainV = svmla_f32_m(pred, gainStartV, gainDiff, ratio);

		svfloat32_t data = svld1(pred, &(src[i]));
		svfloat32_t result = svmul_f32_m(pred, data, gainV);
		svst1(pred, &(dst[i]), result);
	}
}

#else//VS_SIMD_ARM_SVE
static void copyDataSVE(float* dst, const float* src, int length) {
	copyDataNeon(dst, src, length);
}

static void addDataSVE(float* dst, const float* src, int length) {
	addDataNeon(dst, src, length);
}

static void fillDataSVE(float* dst, float data, int length) {
	fillDataNeon(dst, data, length);
}

static void averageDataSVE(float* dst, const float* src, int length) {
	averageDataNeon(dst, src, length);
}

static float RMSSVE(const float* src, int length) {
	return RMSNeon(src, length);
}

static void resampleSVE(int start, float* dst, const float* src,
						int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	resampleNeon(start, dst, src, dstLength, srcLength, dstSampleRate, srcSampleRate);
}

static void gainSVE(float* dst, const float* src, float gain, int length) {
	gainNeon(dst, src, gain, length);
}

static void gainRampSVE(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	gainRampNeon(dst, src, gainStart, gainEnd, length);
}

#endif//VS_SIMD_ARM_SVE

#if VS_SIMD_SSE3
VS_SIMD_TARGET_SSE3
static void copyDataSSE3(float* dst, const float* src, int length) {
	int clipSize = sizeof(__m128) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	for (int i = 0; i < clipMax; i += clipSize) {
		__m128 data = _mm_loadu_ps(&(src[i]));
		_mm_storeu_ps(&(dst[i]), data);
	}

	copyDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_SSE3
static void addDataSSE3(float* dst, const float* src, int length) {
	int clipSize = sizeof(__m128) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	for (int i = 0; i < clipMax; i += clipSize) {
		__m128 data0 = _mm_loadu_ps(&(dst[i]));
		__m128 data1 = _mm_loadu_ps(&(src[i]));
		__m128 result = _mm_add_ps(data0, data1);
		_mm_storeu_ps(&(dst[i]), result);
	}

	addDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_SSE3
static void fillDataSSE3(float* dst, float data, int length) {
	int clipSize = sizeof(__m128) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m128 dataV = _mm_set1_ps(data);
	for (int i = 0; i < clipMax; i += clipSize) {
		_mm_storeu_ps(&(dst[i]), dataV);
	}

	fillDataNormal(&(dst[clipMax]), data, length - clipMax);
}

VS_SIMD_TARGET_SSE3
static void averageDataSSE3(float* dst, const float* src, int length) {
	int clipSize = sizeof(__m128) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m128 averV = _mm_set1_ps(0.5f);
	for (int i = 0; i < clipMax; i += clipSize) {
		__m128 data0 = _mm_loadu_ps(&(dst[i]));
		__m128 data1 = _mm_loadu_ps(&(src[i]));
		__m128 sum = _mm_add_ps(data0, data1);
		__m128 result = _mm_mul_ps(sum, averV);
		_mm_storeu_ps(&(dst[i]), result);
	}

	averageDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_SSE3
static float _mm_sum(__m128 v) {
	__m128 shuf = _mm_hadd_ps(v, v);// [a+b, c+d, a+b, c+d]
	shuf = _mm_hadd_ps(shuf, shuf); // [(a+b)+(c+d), ...]
	return _mm_cvtss_f32(shuf);
}

VS_SIMD_TARGET_SSE3
static float RMSSSE3(const float* src, int length) {
	int clipSize = sizeof(__m128) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m128 sumV = _mm_set1_ps(0.0f);
	for (int i = 0; i < clipMax; i += clipSize) {
		__m128 data = _mm_loadu_ps(&(src[i]));
		__m128 dataSq = _mm_mul_ps(data, data);
		sumV = _mm_add_ps(sumV, dataSq);
	}

	float sum = _mm_sum(sumV);
	for (int i = clipMax; i < length; i++) {
		sum += src[i] * src[i];
	}

	float mean = sum / length;
	return std::sqrt(mean);
}

#if !VS_SIMD_AVX2
VS_SIMD_TARGET_SSE3
static __m128 _mm_i32gather_ps_impl(const float* base_addr, __m128i indices, int scale) {
	alignas(16) int idx[4];
	_mm_store_si128((__m128i*)idx, indices);

	// 按照 scale（通常为 sizeof(float) = 4）加载4个标量
	float v0 = *(const float*)((const char*)base_addr + idx[0] * scale);
	float v1 = *(const float*)((const char*)base_addr + idx[1] * scale);
	float v2 = *(const float*)((const char*)base_addr + idx[2] * scale);
	float v3 = *(const float*)((const char*)base_addr + idx[3] * scale);

	// 组装成一个 __m128
	return _mm_set_ps(v3, v2, v1, v0);
}

#endif//VS_SIMD_AVX2
#if VS_SIMD_AVX2
VS_SIMD_TARGET_AVX2
#endif//VS_SIMD_AVX2
VS_SIMD_TARGET_SSE3
static void resampleSSE3(int start, float* dst, const float* src,
	int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	double ratio = srcSampleRate / dstSampleRate;

	dstLength = std::min(dstLength, (int)(srcLength / ratio));

	int clipSize = sizeof(__m128) / sizeof(float);
	int clipNum = (dstLength - start) / clipSize;
	int clipMax = start + clipNum * clipSize;

	__m128 oneV = _mm_set1_ps(1.0f);
	__m128 zeroV = _mm_set1_ps(0.0f);
#if VS_MSVC
	_MM_ALIGN16 float increaseList[4] = { 0, 1, 2, 3 };
	__m128 increaseV = _mm_load_ps(increaseList);
#else
	float increaseList[4] = { 0, 1, 2, 3 };
	__m128 increaseV = _mm_loadu_ps(increaseList);
#endif
	__m128 ratioV = _mm_set1_ps(ratio);
	for (int i = start; i < clipMax; i += clipSize) {
		__m128 baseIndex = _mm_set1_ps((float)i);
		__m128 index = _mm_add_ps(baseIndex, increaseV);

		__m128 srcIndex = _mm_mul_ps(index, ratioV);
		
		// Convert float indices to integers using truncation.
		__m128i srcIndexTruncI = _mm_cvttps_epi32(srcIndex);
		__m128 srcIndexTrunc = _mm_cvtepi32_ps(srcIndexTruncI);

		// Calculate floor(srcIndex).
		__m128i srcIndexLeftI = _mm_sub_epi32(
			srcIndexTruncI,
			_mm_and_si128(
				_mm_castps_si128(_mm_cmpgt_ps(srcIndexTrunc, srcIndex)),
				_mm_set1_epi32(1)
			)
		);

		// Calculate ceil(srcIndex).
		__m128i srcIndexRightI = _mm_add_epi32(
			srcIndexTruncI,
			_mm_and_si128(
				_mm_castps_si128(_mm_cmplt_ps(srcIndexTrunc, srcIndex)),
				_mm_set1_epi32(1)
			)
		);

		__m128 srcIndexLeft = _mm_cvtepi32_ps(srcIndexLeftI);
		__m128 srcPer = _mm_sub_ps(srcIndex, srcIndexLeft);

#if VS_SIMD_AVX2
		__m128 srcLeftValues = _mm_i32gather_ps(src, srcIndexLeftI, sizeof(float));
		__m128 srcRightValues = _mm_i32gather_ps(src, srcIndexRightI, sizeof(float));
#else //VS_SIMD_AVX2
		__m128 srcLeftValues = _mm_i32gather_ps_impl(src, srcIndexLeftI, sizeof(float));
		__m128 srcRightValues = _mm_i32gather_ps_impl(src, srcIndexRightI, sizeof(float));
#endif//VS_SIMD_AVX2

		__m128 rLeft = _mm_sub_ps(oneV, srcPer);
		__m128 rRight = _mm_sub_ps(srcPer, zeroV);
		__m128 dstLeftValues = _mm_mul_ps(srcLeftValues, rLeft);
		__m128 dstRightValues = _mm_mul_ps(srcRightValues, rRight);
		__m128 result = _mm_add_ps(dstLeftValues, dstRightValues);

		_mm_storeu_ps(&(dst[i]), result);
	}

	resampleNormal(clipMax, dst, src, dstLength, srcLength, dstSampleRate, srcSampleRate);
}

VS_SIMD_TARGET_SSE3
static void gainSSE3(float* dst, const float* src, float gain, int length) {
	int clipSize = sizeof(__m128) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m128 gainV = _mm_set1_ps(gain);
	for (int i = 0; i < clipMax; i += clipSize) {
		__m128 data = _mm_loadu_ps(&(src[i]));
		__m128 result = _mm_mul_ps(data, gainV);
		_mm_storeu_ps(&(dst[i]), result);
	}

	gainNormal(&(dst[clipMax]), &(src[clipMax]), gain, length - clipMax);
}

VS_SIMD_TARGET_SSE3
static void gainRampSSE3(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	if (length <= 1) {
		// Special case: use average gain to avoid division by zero
		float gain = (gainStart + gainEnd) * 0.5f;
		for (int i = 0; i < length; i++) {
			dst[i] = src[i] * gain;
		}
		return;
	}

	int clipSize = sizeof(__m128) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m128 gainStartV = _mm_set1_ps(gainStart);
	__m128 gainEndV = _mm_set1_ps(gainEnd);
#if VS_MSVC
	_MM_ALIGN16 float increaseList[4] = {0, 1, 2, 3};
	__m128 increaseV = _mm_load_ps(increaseList);
#else
	float increaseList[4] = {0, 1, 2, 3};
	__m128 increaseV = _mm_loadu_ps(increaseList);
#endif
	__m128 lengthV = _mm_set1_ps((float)(length - 1));

	for (int i = 0; i < clipMax; i += clipSize) {
		__m128 base = _mm_set1_ps((float)i);
		__m128 index = _mm_add_ps(base, increaseV);

		__m128 ratio = _mm_div_ps(index, lengthV);

		__m128 gainDiff = _mm_sub_ps(gainEndV, gainStartV);
		__m128 gainV = _mm_add_ps(gainStartV, _mm_mul_ps(gainDiff, ratio));

		__m128 data = _mm_loadu_ps(&(src[i]));
		__m128 result = _mm_mul_ps(data, gainV);
		_mm_storeu_ps(&(dst[i]), result);
	}

	gainRampNormal(&(dst[clipMax]), &(src[clipMax]),
				   gainStart + (gainEnd - gainStart) * (clipMax / (float)(length - 1)),
				   gainEnd, length - clipMax);
}

#else//VS_SIMD_SSE3
static void copyDataSSE3(float* dst, const float* src, int length) {
	copyDataNormal(dst, src, length);
}

static void addDataSSE3(float* dst, const float* src, int length) {
	addDataNormal(dst, src, length);
}

static void fillDataSSE3(float* dst, float data, int length) {
	fillDataNormal(dst, data, length);
}

static void averageDataSSE3(float* dst, const float* src, int length) {
	averageDataNormal(dst, src, length);
}

static float RMSSSE3(const float* src, int length) {
	return RMSNormal(src, length);
}

static void resampleSSE3(int start, float* dst, const float* src,
						 int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	resampleNormal(start, dst, src, dstLength, srcLength, dstSampleRate, srcSampleRate);
}

static void gainSSE3(float* dst, const float* src, float gain, int length) {
	gainNormal(dst, src, gain, length);
}

static void gainRampSSE3(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	gainRampNormal(dst, src, gainStart, gainEnd, length);
}

#endif//VS_SIMD_SSE3

#if VS_SIMD_AVX2
VS_SIMD_TARGET_AVX2
static void copyDataAVX2(float* dst, const float* src, int length) {
	int clipSize = sizeof(__m256) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	for (int i = 0; i < clipMax; i += clipSize) {
		__m256 data = _mm256_loadu_ps(&(src[i]));
		_mm256_storeu_ps(&(dst[i]), data);
	}

	copyDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_AVX2
static void addDataAVX2(float* dst, const float* src, int length) {
	int clipSize = sizeof(__m256) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	for (int i = 0; i < clipMax; i += clipSize) {
		__m256 data0 = _mm256_loadu_ps(&(dst[i]));
		__m256 data1 = _mm256_loadu_ps(&(src[i]));
		__m256 result = _mm256_add_ps(data0, data1);
		_mm256_storeu_ps(&(dst[i]), result);
	}

	addDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_AVX2
static void fillDataAVX2(float* dst, float data, int length) {
	int clipSize = sizeof(__m256) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m256 dataV = _mm256_set1_ps(data);
	for (int i = 0; i < clipMax; i += clipSize) {
		_mm256_storeu_ps(&(dst[i]), dataV);
	}

	fillDataNormal(&(dst[clipMax]), data, length - clipMax);
}

VS_SIMD_TARGET_AVX2
static void averageDataAVX2(float* dst, const float* src, int length) {
	int clipSize = sizeof(__m256) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m256 averV = _mm256_set1_ps(0.5f);
	for (int i = 0; i < clipMax; i += clipSize) {
		__m256 data0 = _mm256_loadu_ps(&(dst[i]));
		__m256 data1 = _mm256_loadu_ps(&(src[i]));
		__m256 sum = _mm256_add_ps(data0, data1);
		__m256 result = _mm256_mul_ps(sum, averV);
		_mm256_storeu_ps(&(dst[i]), result);
	}

	averageDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_AVX2
static float _mm256_sum(__m256 v) {
	__m128 low = _mm256_castps256_ps128(v);
	__m128 high = _mm256_extractf128_ps(v, 1);

	__m128 sum128 = _mm_add_ps(low, high);
	return _mm_sum(sum128);
}

VS_SIMD_TARGET_AVX2
static float RMSAVX2(const float* src, int length) {
	int clipSize = sizeof(__m256) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m256 sumV = _mm256_set1_ps(0.0f);
	for (int i = 0; i < clipMax; i += clipSize) {
		__m256 data = _mm256_loadu_ps(&(src[i]));
		__m256 dataSq = _mm256_mul_ps(data, data);
		sumV = _mm256_add_ps(sumV, dataSq);
	}

	float sum = _mm256_sum(sumV);
	for (int i = clipMax; i < length; i++) {
		sum += src[i] * src[i];
	}

	float mean = sum / length;
	return std::sqrt(mean);
}

VS_SIMD_TARGET_AVX2
static void resampleAVX2(int start, float* dst, const float* src,
	int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	double ratio = srcSampleRate / dstSampleRate;

	dstLength = std::min(dstLength, (int)(srcLength / ratio));

	int clipSize = sizeof(__m256) / sizeof(float);
	int clipNum = (dstLength - start) / clipSize;
	int clipMax = start + clipNum * clipSize;

	__m256 oneV = _mm256_set1_ps(1.0f);
	__m256 zeroV = _mm256_set1_ps(0.0f);
	float increaseList[8] = { 0, 1, 2, 3, 4, 5, 6, 7 };
	__m256 increaseV = _mm256_loadu_ps(increaseList);
	__m256 ratioV = _mm256_set1_ps(ratio);
	for (int i = start; i < clipMax; i += clipSize) {
		__m256 baseIndex = _mm256_set1_ps((float)i);
		__m256 index = _mm256_add_ps(baseIndex, increaseV);

		__m256 srcIndex = _mm256_mul_ps(index, ratioV);
		__m256 srcIndexLeft = _mm256_floor_ps(srcIndex);
		__m256 srcIndexRight = _mm256_ceil_ps(srcIndex);
		__m256 srcPer = _mm256_sub_ps(srcIndex, srcIndexLeft);

		__m256i srcIndexLeftI = _mm256_cvtps_epi32(srcIndexLeft);
		__m256i srcIndexRightI = _mm256_cvtps_epi32(srcIndexRight);

		__m256 srcLeftValues = _mm256_i32gather_ps(src, srcIndexLeftI, sizeof(float));
		__m256 srcRightValues = _mm256_i32gather_ps(src, srcIndexRightI, sizeof(float));
		__m256 rLeft = _mm256_sub_ps(oneV, srcPer);
		__m256 rRight = _mm256_sub_ps(srcPer, zeroV);
		__m256 dstLeftValues = _mm256_mul_ps(srcLeftValues, rLeft);
		__m256 dstRightValues = _mm256_mul_ps(srcRightValues, rRight);
		__m256 result = _mm256_add_ps(dstLeftValues, dstRightValues);

		_mm256_storeu_ps(&(dst[i]), result);
	}

	resampleNormal(clipMax, dst, src, dstLength, srcLength, dstSampleRate, srcSampleRate);
}

VS_SIMD_TARGET_AVX2
static void gainAVX2(float* dst, const float* src, float gain, int length) {
	int clipSize = sizeof(__m256) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m256 gainV = _mm256_set1_ps(gain);
	for (int i = 0; i < clipMax; i += clipSize) {
		__m256 data = _mm256_loadu_ps(&(src[i]));
		__m256 result = _mm256_mul_ps(data, gainV);
		_mm256_storeu_ps(&(dst[i]), result);
	}

	gainNormal(&(dst[clipMax]), &(src[clipMax]), gain, length - clipMax);
}

VS_SIMD_TARGET_AVX2
static void gainRampAVX2(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	if (length <= 1) {
		// Special case: use average gain to avoid division by zero
		float gain = (gainStart + gainEnd) * 0.5f;
		for (int i = 0; i < length; i++) {
			dst[i] = src[i] * gain;
		}
		return;
	}

	int clipSize = sizeof(__m256) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m256 gainStartV = _mm256_set1_ps(gainStart);
	__m256 gainEndV = _mm256_set1_ps(gainEnd);
	float increaseList[8] = {0, 1, 2, 3, 4, 5, 6, 7};
	__m256 increaseV = _mm256_loadu_ps(increaseList);
	__m256 lengthV = _mm256_set1_ps((float)(length - 1));

	for (int i = 0; i < clipMax; i += clipSize) {
		__m256 base = _mm256_set1_ps((float)i);
		__m256 index = _mm256_add_ps(base, increaseV);

		__m256 ratio = _mm256_div_ps(index, lengthV);

		__m256 gainDiff = _mm256_sub_ps(gainEndV, gainStartV);
		__m256 gainV = _mm256_add_ps(gainStartV, _mm256_mul_ps(gainDiff, ratio));

		__m256 data = _mm256_loadu_ps(&(src[i]));
		__m256 result = _mm256_mul_ps(data, gainV);
		_mm256_storeu_ps(&(dst[i]), result);
	}

	gainRampNormal(&(dst[clipMax]), &(src[clipMax]),
				   gainStart + (gainEnd - gainStart) * (clipMax / (float)(length - 1)),
				   gainEnd, length - clipMax);
}

#else//VS_SIMD_AVX2
static void copyDataAVX2(float* dst, const float* src, int length) {
	copyDataSSE3(dst, src, length);
}

static void addDataAVX2(float* dst, const float* src, int length) {
	addDataSSE3(dst, src, length);
}

static void fillDataAVX2(float* dst, float data, int length) {
	fillDataSSE3(dst, data, length);
}

static void averageDataAVX2(float* dst, const float* src, int length) {
	averageDataSSE3(dst, src, length);
}

static float RMSAVX2(const float* src, int length) {
	return RMSSSE3(src, length);
}

static void resampleAVX2(int start, float* dst, const float* src,
						 int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	resampleSSE3(start, dst, src, dstLength, srcLength, dstSampleRate, srcSampleRate);
}

static void gainAVX2(float* dst, const float* src, float gain, int length) {
	gainSSE3(dst, src, gain, length);
}

static void gainRampAVX2(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	gainRampSSE3(dst, src, gainStart, gainEnd, length);
}

#endif//VS_SIMD_AVX2

#if VS_SIMD_AVX512F
VS_SIMD_TARGET_AVX512F
static void copyDataAVX512(float* dst, const float* src, int length) {
	int clipSize = sizeof(__m512) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	for (int i = 0; i < clipMax; i += clipSize) {
		__m512 data = _mm512_loadu_ps(&(src[i]));
		_mm512_storeu_ps(&(dst[i]), data);
	}

	copyDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_AVX512F
static void addDataAVX512(float* dst, const float* src, int length) {
	int clipSize = sizeof(__m512) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	for (int i = 0; i < clipMax; i += clipSize) {
		__m512 data0 = _mm512_loadu_ps(&(dst[i]));
		__m512 data1 = _mm512_loadu_ps(&(src[i]));
		__m512 result = _mm512_add_ps(data0, data1);
		_mm512_storeu_ps(&(dst[i]), result);
	}

	addDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_AVX512F
static void fillDataAVX512(float* dst, float data, int length) {
	int clipSize = sizeof(__m512) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m512 dataV = _mm512_set1_ps(data);
	for (int i = 0; i < clipMax; i += clipSize) {
		_mm512_storeu_ps(&(dst[i]), dataV);
	}

	fillDataNormal(&(dst[clipMax]), data, length - clipMax);
}

VS_SIMD_TARGET_AVX512F
static float RMSAVX512(const float* src, int length) {
	int clipSize = sizeof(__m512) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m512 sumV = _mm512_set1_ps(0.0f);
	for (int i = 0; i < clipMax; i += clipSize) {
		__m512 data = _mm512_loadu_ps(&(src[i]));
		__m512 dataSq = _mm512_mul_ps(data, data);
		sumV = _mm512_add_ps(sumV, dataSq);
	}

	float sum = _mm512_reduce_add_ps(sumV);
	for (int i = clipMax; i < length; i++) {
		sum += src[i] * src[i];
	}

	float mean = sum / length;
	return std::sqrt(mean);
}

VS_SIMD_TARGET_AVX512F
static void averageDataAVX512(float* dst, const float* src, int length) {
	int clipSize = sizeof(__m512) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m512 averV = _mm512_set1_ps(0.5f);
	for (int i = 0; i < clipMax; i += clipSize) {
		__m512 data0 = _mm512_loadu_ps(&(dst[i]));
		__m512 data1 = _mm512_loadu_ps(&(src[i]));
		__m512 sum = _mm512_add_ps(data0, data1);
		__m512 result = _mm512_mul_ps(sum, averV);
		_mm512_storeu_ps(&(dst[i]), result);
	}

	averageDataNormal(&(dst[clipMax]), &(src[clipMax]), length - clipMax);
}

VS_SIMD_TARGET_AVX512F
static void resampleAVX512(int start, float* dst, const float* src,
	int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	double ratio = srcSampleRate / dstSampleRate;

	dstLength = std::min(dstLength, (int)(srcLength / ratio));

	int clipSize = sizeof(__m512) / sizeof(float);
	int clipNum = (dstLength - start) / clipSize;
	int clipMax = start + clipNum * clipSize;

	__m512 oneV = _mm512_set1_ps(1.0f);
	__m512 zeroV = _mm512_set1_ps(0.0f);
	float increaseList[16] = {
		0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 };
	__m512 increaseV = _mm512_loadu_ps(increaseList);
	__m512 ratioV = _mm512_set1_ps(ratio);
	for (int i = start; i < clipMax; i += clipSize) {
		__m512 baseIndex = _mm512_set1_ps((float)i);
		__m512 index = _mm512_add_ps(baseIndex, increaseV);

		__m512 srcIndex = _mm512_mul_ps(index, ratioV);
		__m512 srcIndexLeft = _mm512_floor_ps(srcIndex);
		__m512 srcIndexRight = _mm512_ceil_ps(srcIndex);
		__m512 srcPer = _mm512_sub_ps(srcIndex, srcIndexLeft);

		__m512i srcIndexLeftI = _mm512_cvtps_epi32(srcIndexLeft);
		__m512i srcIndexRightI = _mm512_cvtps_epi32(srcIndexRight);

		__m512 srcLeftValues = _mm512_i32gather_ps(srcIndexLeftI, src, sizeof(float));
		__m512 srcRightValues = _mm512_i32gather_ps(srcIndexRightI, src, sizeof(float));
		__m512 rLeft = _mm512_sub_ps(oneV, srcPer);
		__m512 rRight = _mm512_sub_ps(srcPer, zeroV);
		__m512 dstLeftValues = _mm512_mul_ps(srcLeftValues, rLeft);
		__m512 dstRightValues = _mm512_mul_ps(srcRightValues, rRight);
		__m512 result = _mm512_add_ps(dstLeftValues, dstRightValues);

		_mm512_storeu_ps(&(dst[i]), result);
	}

	resampleNormal(clipMax, dst, src, dstLength, srcLength, dstSampleRate, srcSampleRate);
}

VS_SIMD_TARGET_AVX512F
static void gainAVX512(float* dst, const float* src, float gain, int length) {
	int clipSize = sizeof(__m512) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m512 gainV = _mm512_set1_ps(gain);
	for (int i = 0; i < clipMax; i += clipSize) {
		__m512 data = _mm512_loadu_ps(&(src[i]));
		__m512 result = _mm512_mul_ps(data, gainV);
		_mm512_storeu_ps(&(dst[i]), result);
	}

	gainNormal(&(dst[clipMax]), &(src[clipMax]), gain, length - clipMax);
}

VS_SIMD_TARGET_AVX512F
static void gainRampAVX512(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	if (length <= 1) {
		// Special case: use average gain to avoid division by zero
		float gain = (gainStart + gainEnd) * 0.5f;
		for (int i = 0; i < length; i++) {
			dst[i] = src[i] * gain;
		}
		return;
	}

	int clipSize = sizeof(__m512) / sizeof(float);
	int clipNum = length / clipSize;
	int clipMax = clipNum * clipSize;

	__m512 gainStartV = _mm512_set1_ps(gainStart);
	__m512 gainEndV = _mm512_set1_ps(gainEnd);
	float increaseList[16] = {
		0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15};
	__m512 increaseV = _mm512_loadu_ps(increaseList);
	__m512 lengthV = _mm512_set1_ps((float)(length - 1));

	for (int i = 0; i < clipMax; i += clipSize) {
		__m512 base = _mm512_set1_ps((float)i);
		__m512 index = _mm512_add_ps(base, increaseV);

		__m512 ratio = _mm512_div_ps(index, lengthV);

		__m512 gainDiff = _mm512_sub_ps(gainEndV, gainStartV);
		__m512 gainV = _mm512_add_ps(gainStartV, _mm512_mul_ps(gainDiff, ratio));

		__m512 data = _mm512_loadu_ps(&(src[i]));
		__m512 result = _mm512_mul_ps(data, gainV);
		_mm512_storeu_ps(&(dst[i]), result);
	}

	gainRampNormal(&(dst[clipMax]), &(src[clipMax]),
				   gainStart + (gainEnd - gainStart) * (clipMax / (float)(length - 1)),
				   gainEnd, length - clipMax);
}

#else//VS_SIMD_AVX512F
static void copyDataAVX512(float* dst, const float* src, int length) {
	copyDataAVX2(dst, src, length);
}

static void addDataAVX512(float* dst, const float* src, int length) {
	addDataAVX2(dst, src, length);
}

static void fillDataAVX512(float* dst, float data, int length) {
	fillDataAVX2(dst, data, length);
}

static void averageDataAVX512(float* dst, const float* src, int length) {
	averageDataAVX2(dst, src, length);
}

static float RMSAVX512(const float* src, int length) {
	return RMSAVX2(src, length);
}

static void resampleAVX512(int start, float* dst, const float* src,
						   int dstLength, int srcLength, double dstSampleRate, double srcSampleRate) {
	resampleAVX2(start, dst, src, dstLength, srcLength, dstSampleRate, srcSampleRate);
}

static void gainAVX512(float* dst, const float* src, float gain, int length) {
	gainAVX2(dst, src, gain, length);
}

static void gainRampAVX512(float* dst, const float* src, float gainStart, float gainEnd, int length) {
	gainRampAVX2(dst, src, gainStart, gainEnd, length);
}

#endif//VS_SIMD_AVX512F

static bool hasSVE() {
#if VS_SIMD_ARM_SVE
	auto info = cpu_features::GetAarch64Info();
	return info.features.sve > 0;

#else //VS_SIMD_ARM_SVE
	return false;
#endif//VS_SIMD_ARM_SVE
}

static bool hasSME() {
#if VS_SIMD_ARM_SME
	auto info = cpu_features::GetAarch64Info();
	return info.features.sme > 0;

#else //VS_SIMD_ARM_SME
	return false;
#endif//VS_SIMD_ARM_SME
}

static InsType type = InsType::Normal;
static auto copyData = copyDataNormal;
static auto addData = addDataNormal;
static auto fillData = fillDataNormal;
static auto averageData = averageDataNormal;
static auto RMS = RMSNormal;
static auto resample = resampleNormal;
static auto gain = gainNormal;
static auto gainRamp = gainRampNormal;

void setInsType(InsType type) {
	/** Check And Fallback */
	if (type == InsType::AVX512 && !juce::SystemStats::hasAVX512F()) {
		type = InsType::AVX2;
	}
	if (type == InsType::AVX2 && !juce::SystemStats::hasAVX2()) {
		type = InsType::SSE3;
	}
	if (type == InsType::SSE3 && !juce::SystemStats::hasSSE3()) {
		type = InsType::Normal;
	}
	if (type == InsType::SME && !hasSME()) {
		type = InsType::Neon;
	}

	if (type == InsType::SVE && !hasSVE()) {
		type = InsType::Neon;
	}
	if (type == InsType::Neon && !juce::SystemStats::hasNeon()) {
		type = InsType::Normal;
	}
	vMath::type = type;

	/** Set Functions */
	constexpr std::array<decltype(vMath::copyData), InsType::MaxNum> copyDataList = {vMath::copyDataNormal, vMath::copyDataSSE3, vMath::copyDataAVX2, vMath::copyDataAVX512, copyDataNeon, copyDataSME, copyDataSVE};
	constexpr std::array<decltype(vMath::addData), InsType::MaxNum> addDataList = {vMath::addDataNormal, vMath::addDataSSE3, vMath::addDataAVX2, vMath::addDataAVX512, addDataNeon, addDataSME, addDataSVE};
	constexpr std::array<decltype(vMath::fillData), InsType::MaxNum> fillDataList = {vMath::fillDataNormal, vMath::fillDataSSE3, vMath::fillDataAVX2, vMath::fillDataAVX512, fillDataNeon, fillDataSME, fillDataSVE};
	constexpr std::array<decltype(vMath::averageData), InsType::MaxNum> averageDataList = {vMath::averageDataNormal, vMath::averageDataSSE3, vMath::averageDataAVX2, vMath::averageDataAVX512, averageDataNeon, averageDataSME, averageDataSVE};
	constexpr std::array<decltype(vMath::RMS), InsType::MaxNum> RMSList = {vMath::RMSNormal, RMSSSE3, RMSAVX2, RMSAVX512, RMSNeon, RMSSME, RMSSVE};
	constexpr std::array<decltype(vMath::resample), InsType::MaxNum> resampleList = {vMath::resampleNormal, vMath::resampleSSE3, vMath::resampleAVX2, vMath::resampleAVX512, resampleNeon, resampleSME, resampleSVE};
	constexpr std::array<decltype(vMath::gain), InsType::MaxNum> gainList = {vMath::gainNormal, gainSSE3, gainAVX2, gainAVX512, gainNeon, gainSME, gainSVE};
	constexpr std::array<decltype(vMath::gainRamp), InsType::MaxNum> gainRampList = {vMath::gainRampNormal, gainRampSSE3, gainRampAVX2, gainRampAVX512, gainRampNeon, gainRampSME, gainRampSVE};

	vMath::copyData = copyDataList[type];
	vMath::addData = addDataList[type];
	vMath::fillData = fillDataList[type];
	vMath::averageData = averageDataList[type];
	vMath::RMS = RMSList[type];
	vMath::resample = resampleList[type];
	vMath::gain = gainList[type];
	vMath::gainRamp = gainRampList[type];
}

InsType getInsType() {
	return vMath::type;
}

constexpr std::array<const char*, InsType::MaxNum> insTypeNameList{
	"Normal", "SSE3", "AVX2", "AVX512", "Neon", "SME", "SVE"};

const juce::String getInsTypeName() {
	return vMath::insTypeNameList[(int)(vMath::getInsType())];
}

const juce::StringArray getAllInsTypeName() {
	juce::StringArray result;
	for (auto s : insTypeNameList) {
		result.add(juce::String{s});
	}
	return result;
}

void copyAudioData(juce::AudioSampleBuffer& dst, const juce::AudioSampleBuffer& src,
				   int dstStartSample, int srcStartSample, int length) {
	int channels = std::min(dst.getNumChannels(), src.getNumChannels());
	for (int i = 0; i < channels; i++) {
		copyAudioData(dst, src, dstStartSample, srcStartSample, i, i, length);
	}
}

void copyAudioData(juce::AudioSampleBuffer& dst, const juce::AudioSampleBuffer& src,
				   int dstStartSample, int srcStartSample, int dstChannel, int srcChannel, int length) {
	auto wPtr = dst.getWritePointer(dstChannel);
	auto rPtr = src.getReadPointer(srcChannel);

	copyAudioData(wPtr, rPtr, dstStartSample, srcStartSample, length);
}

void copyAudioData(float* dst, const float* src,
				   int dstStartSample, int srcStartSample, int length) {
	if (!dst || !src) { return; }

	vMath::copyData(&(dst[dstStartSample]), &(src[srcStartSample]), length);
}

void addAudioData(juce::AudioSampleBuffer& dst, const juce::AudioSampleBuffer& src,
				  int dstStartSample, int srcStartSample, int dstChannel, int srcChannel, int length) {
	auto wPtr = dst.getWritePointer(dstChannel);
	auto rPtr = src.getReadPointer(srcChannel);
	if (!wPtr || !rPtr) { return; }

	vMath::addData(&(wPtr[dstStartSample]), &(rPtr[srcStartSample]), length);
}

void fillAudioData(juce::AudioSampleBuffer& dst, float data,
				   int dstStartSample, int dstChannel, int length) {
	auto wPtr = dst.getWritePointer(dstChannel);
	if (!wPtr) { return; }

	vMath::fillData(&(wPtr[dstStartSample]), data, length);
}

void zeroAudioData(juce::AudioSampleBuffer& dst,
				   int dstStartSample, int dstChannel, int length) {
	fillAudioData(dst, 0.f, dstStartSample, dstChannel, length);
}
void zeroAllAudioChannels(juce::AudioSampleBuffer& dst,
						  int dstStartSample, int length) {
	for (int i = 0; i < dst.getNumChannels(); i++) {
		zeroAudioData(dst, dstStartSample, i, length);
	}
}
void zeroAllAudioDataOnChannel(juce::AudioSampleBuffer& dst, int dstChannel) {
	zeroAudioData(dst, 0, dstChannel, dst.getNumSamples());
}
void zeroAllAudioData(juce::AudioSampleBuffer& dst) {
	for (int i = 0; i < dst.getNumChannels(); i++) {
		zeroAllAudioDataOnChannel(dst, i);
	}
}

float getAudioRMS(const juce::AudioSampleBuffer& src, int channel) {
	return getAudioRMS(src, channel, src.getNumSamples());
}

float getAudioRMS(const juce::AudioSampleBuffer& src, int channel, int length) {
	auto rPtr = src.getReadPointer(channel);
	if (!rPtr) { return 0.0f; }

	return vMath::RMS(&(rPtr[0]), length);
}

void resampleAudioData(juce::AudioSampleBuffer& dst, const juce::AudioSampleBuffer& src,
					   int dstStartSample, int srcStartSample, int dstLength,
					   double dstSampleRate, double srcSampleRate) {
	int dstChannels = dst.getNumChannels();
	int srcChannels = src.getNumChannels();
	int channels = std::min(dstChannels, srcChannels);
	for (int i = 0; i < channels; i++) {
		resampleAudioData(dst, src, dstStartSample, srcStartSample,
						  i, i, dstLength, dstSampleRate, srcSampleRate);
	}
}
void resampleAudioData(juce::AudioSampleBuffer& dst, const juce::AudioSampleBuffer& src,
					   int dstStartSample, int srcStartSample, int dstChannel, int srcChannel, int dstLength,
					   double dstSampleRate, double srcSampleRate) {
	auto wPtr = dst.getWritePointer(dstChannel);
	auto rPtr = src.getReadPointer(srcChannel);
	if (!wPtr || !rPtr) { return; }

	vMath::resample(0, &(wPtr[dstStartSample]), &(rPtr[srcStartSample]), dstLength,
					src.getNumSamples() - srcStartSample, dstSampleRate, srcSampleRate);
}

void setAudioGain(juce::AudioSampleBuffer& dst, float gain) {
	for (int i = 0; i < dst.getNumChannels(); i++) {
		setAudioGain(dst, gain, i);
	}
}

void setAudioGain(juce::AudioSampleBuffer& dst, float gain, int channel) {
	setAudioGain(dst, gain, channel, dst.getNumSamples());
}

void setAudioGain(juce::AudioSampleBuffer& dst, float gain, int channel, int length) {
	auto wPtr = dst.getWritePointer(channel);
	if (!wPtr) { return; }

	vMath::gain(&(wPtr[0]), &(wPtr[0]), gain, length);
}

void setAudioGainRamp(juce::AudioSampleBuffer& dst, float startGain, float endGain) {
	for (int i = 0; i < dst.getNumChannels(); i++) {
		setAudioGainRamp(dst, startGain, endGain, i);
	}
}

void setAudioGainRamp(juce::AudioSampleBuffer& dst, float startGain, float endGain, int channel) {
	setAudioGainRamp(dst, startGain, endGain, channel, dst.getNumSamples());
}

void setAudioGainRamp(juce::AudioSampleBuffer& dst, float startGain, float endGain, int channel, int length) {
	auto wPtr = dst.getWritePointer(channel);
	if (!wPtr) { return; }

	vMath::gainRamp(&(wPtr[0]), &(wPtr[0]), startGain, endGain, length);
}

}// namespace vMath

/*****************************************************************/ /**
 * \file	VMath.hpp
 * \brief	Vectorized Math Operations
 * 
 * \author	Github@FangCunWuChang
 * \date	December 2026
 * \details	This file contains vectorized math operations for audio processing.
 *			This file is a part of the VocalShaper project.
 *********************************************************************/

#pragma once

#include <JuceHeader.h>
#include "../Platform.h"

namespace vMath {
enum InsType {
	Normal,
	SSE3,
	AVX2,
	AVX512,
	Neon,
	SME,
	SVE,
	MaxNum
};

void setInsType(InsType type);
InsType getInsType();
const juce::String getInsTypeName();
const juce::StringArray getAllInsTypeName();

void copyAudioData(juce::AudioSampleBuffer& dst, const juce::AudioSampleBuffer& src,
				   int dstStartSample, int srcStartSample, int length);
void copyAudioData(juce::AudioSampleBuffer& dst, const juce::AudioSampleBuffer& src,
				   int dstStartSample, int srcStartSample, int dstChannel, int srcChannel, int length);
void copyAudioData(float* dst, const float* src,
				   int dstStartSample, int srcStartSample, int length);
void addAudioData(juce::AudioSampleBuffer& dst, const juce::AudioSampleBuffer& src,
				  int dstStartSample, int srcStartSample, int dstChannel, int srcChannel, int length);
void fillAudioData(juce::AudioSampleBuffer& dst, float data,
				   int dstStartSample, int dstChannel, int length);

void zeroAudioData(juce::AudioSampleBuffer& dst,
				   int dstStartSample, int dstChannel, int length);
void zeroAllAudioChannels(juce::AudioSampleBuffer& dst,
						  int dstStartSample, int length);
void zeroAllAudioDataOnChannel(juce::AudioSampleBuffer& dst, int dstChannel);
void zeroAllAudioData(juce::AudioSampleBuffer& dst);

float getAudioRMS(const juce::AudioSampleBuffer& src, int channel);
float getAudioRMS(const juce::AudioSampleBuffer& src, int channel, int length);

void resampleAudioData(juce::AudioSampleBuffer& dst, const juce::AudioSampleBuffer& src,
					   int dstStartSample, int srcStartSample, int dstLength,
					   double dstSampleRate, double srcSampleRate);
void resampleAudioData(juce::AudioSampleBuffer& dst, const juce::AudioSampleBuffer& src,
					   int dstStartSample, int srcStartSample, int dstChannel, int srcChannel, int dstLength,
					   double dstSampleRate, double srcSampleRate);

void setAudioGain(juce::AudioSampleBuffer& dst, float gain);
void setAudioGain(juce::AudioSampleBuffer& dst, float gain, int channel);
void setAudioGain(juce::AudioSampleBuffer& dst, float gain, int channel, int length);

void setAudioGainRamp(juce::AudioSampleBuffer& dst, float startGain, float endGain);
void setAudioGainRamp(juce::AudioSampleBuffer& dst, float startGain, float endGain, int channel);
void setAudioGainRamp(juce::AudioSampleBuffer& dst, float startGain, float endGain, int channel, int length);


}// namespace vMath
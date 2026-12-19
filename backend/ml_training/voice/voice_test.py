import librosa

audio, sample_rate = librosa.load("audio.wav", sr=None)

print("Audio loaded successfully!")
print("Sample Rate:", sample_rate)
print("Audio Duration:", len(audio) / sample_rate, "seconds")
import numpy as np

energy = np.mean(audio ** 2)

print("Voice Energy:", energy)
#pitch

pitch, magnitude = librosa.piptrack(y=audio, sr=sample_rate)

pitch_values = pitch[pitch > 0]

average_pitch = np.mean(pitch_values)

print("Average Pitch:", average_pitch, "Hz")
mfcc = librosa.feature.mfcc(
    y=audio,
    sr=sample_rate,
    n_mfcc=13
)

print("MFCC Shape:", mfcc.shape)
mfcc_mean = np.mean(mfcc, axis=1)

print("MFCC Mean:")
print(mfcc_mean)
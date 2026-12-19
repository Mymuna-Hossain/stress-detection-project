
import librosa
import numpy as np
import joblib

# Load the saved model
saved = joblib.load("voice_model.pkl")
model = saved["model"]

# Audio file to analyze
audio_file = "audio - Copy.wav"

# Extract features from this audio only
audio, sr = librosa.load(audio_file, sr=None)

energy = np.mean(audio ** 2)

pitch_values = librosa.yin(
    audio, fmin=50, fmax=2000, sr=sr
)
average_pitch = np.mean(pitch_values)

mfcc = librosa.feature.mfcc(
    y=audio, sr=sr, n_mfcc=13
)
mfcc_mean = np.mean(mfcc, axis=1)

features = pd_features = np.array(
    [[energy, average_pitch, *mfcc_mean]]
)

# Predict emotion
predicted_emotion = model.predict(features)[0]

stress_mapping = {
    "calm": 10,
    "happy": 20,
    "neutral": 25,
    "surprised": 40,
    "sad": 50,
    "disgust": 60,
    "angry": 75,
    "fearful": 85
}

score = stress_mapping.get(predicted_emotion, 25)

if score < 40:
    level = "Low"
elif score < 70:
    level = "Moderate"
else:
    level = "High"

print("Predicted Emotion:", predicted_emotion)
print("Estimated Score:", score)
print("Estimated Level:", level)

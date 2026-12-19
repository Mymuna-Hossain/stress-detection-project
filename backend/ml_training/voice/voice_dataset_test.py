import os

dataset_path = os.path.expanduser(
    "~/Downloads/Audio_Speech_Actors_01-24"
)

print("Dataset exists:", os.path.exists(dataset_path))
actor_path = os.path.join(dataset_path, "Actor_01")

print("Actor_01 exists:", os.path.exists(actor_path))
files = os.listdir(actor_path)

print("Number of files:", len(files))
print("First file:", files[0])
audio_file = os.path.join(actor_path, files[0])

print("Audio file path:")
print(audio_file)
import librosa

audio, sample_rate = librosa.load(audio_file, sr=None)

print("Audio loaded successfully!")
print("Sample rate:", sample_rate)
print("Audio length:", len(audio))
import numpy as np

energy = np.mean(audio ** 2)

pitch = librosa.yin(
    audio,
    fmin=50,
    fmax=2000,
    sr=sample_rate
)

mfcc = librosa.feature.mfcc(
    y=audio,
    sr=sample_rate,
    n_mfcc=13
)

print("Energy:", energy)
print("Average Pitch:", np.mean(pitch))
print("MFCC Shape:", mfcc.shape)
import csv

output_file = "ravdess_voice_features.csv"

with open(output_file, "w", newline="") as f:
    writer = csv.writer(f)

    writer.writerow([
        "filename",
        "energy",
        "pitch",
        "mfcc_1",
        "mfcc_2",
        "mfcc_3",
        "mfcc_4",
        "mfcc_5",
        "mfcc_6",
        "mfcc_7",
        "mfcc_8",
        "mfcc_9",
        "mfcc_10",
        "mfcc_11",
        "mfcc_12",
        "mfcc_13",
        "emotion"
    ])
    emotion_labels = {
        "01": "neutral",
        "02": "calm",
        "03": "happy",
        "04": "sad",
        "05": "angry",
        "06": "fearful",
        "07": "disgust",
        "08": "surprised"
    }
    for actor in os.listdir(dataset_path):

        actor_path = os.path.join(dataset_path, actor)

        if not os.path.isdir(actor_path):
            continue

        for filename in os.listdir(actor_path):

            if not filename.endswith(".wav"):
                continue

            parts = filename.split("-")
            emotion_code = parts[2]

            emotion = emotion_labels[emotion_code]
            audio_file = os.path.join(actor_path, filename)

            audio, sample_rate = librosa.load(audio_file, sr=None)

            energy = np.mean(audio ** 2)

            pitch = librosa.yin(
                audio,
                fmin=50,
                fmax=2000,
                sr=sample_rate
            )

            average_pitch = np.mean(pitch)

            mfcc = librosa.feature.mfcc(
                y=audio,
                sr=sample_rate,
                n_mfcc=13
            )

            mfcc_mean = np.mean(mfcc, axis=1)
            writer.writerow([
                filename,
                energy,
                average_pitch,
                mfcc_mean[0],
                mfcc_mean[1],
                mfcc_mean[2],
                mfcc_mean[3],
                mfcc_mean[4],
                mfcc_mean[5],
                mfcc_mean[6],
                mfcc_mean[7],
                mfcc_mean[8],
                mfcc_mean[9],
                mfcc_mean[10],
                mfcc_mean[11],
                mfcc_mean[12],
                emotion
            ])

            print(filename, "→", emotion)

print("CSV file created!")
import pandas as pd

df = pd.read_csv("ravdess_voice_features.csv")

print("Dataset shape:", df.shape)
print("\nColumns:")
print(df.columns.tolist())

print("\nFirst 5 rows:")
print(df.head())
X = df[
    [
        "energy",
        "pitch",
        "mfcc_1",
        "mfcc_2",
        "mfcc_3",
        "mfcc_4",
        "mfcc_5",
        "mfcc_6",
        "mfcc_7",
        "mfcc_8",
        "mfcc_9",
        "mfcc_10",
        "mfcc_11",
        "mfcc_12",
        "mfcc_13"
    ]
]

y = df["emotion"]

print("X shape:", X.shape)
print("Y shape:", y.shape)
from sklearn.model_selection import train_test_split

X_train, X_test, y_train, y_test = train_test_split(
    X,
    y,
    test_size=0.2,
    random_state=42
)

print("Training data:", X_train.shape)
print("Testing data:", X_test.shape)
from sklearn.ensemble import RandomForestClassifier

model = RandomForestClassifier(
    n_estimators=100,
    random_state=42
)

model.fit(X_train, y_train)

print("Model training completed!")
from sklearn.metrics import accuracy_score

y_pred = model.predict(X_test)

accuracy = accuracy_score(y_test, y_pred)

print("Voice Emotion Model Accuracy:", accuracy)
print("Accuracy Percentage:", round(accuracy * 100, 2), "%")
from sklearn.metrics import classification_report

print(classification_report(y_test, y_pred))
from sklearn.metrics import confusion_matrix, ConfusionMatrixDisplay
import matplotlib.pyplot as plt

cm = confusion_matrix(y_test, y_pred, labels=model.classes_)

disp = ConfusionMatrixDisplay(
    confusion_matrix=cm,
    display_labels=model.classes_
)

disp.plot(xticks_rotation=45)
plt.title("RAVDESS Voice Emotion Confusion Matrix")
plt.show(block=False)
plt.pause(3)
plt.close()

# ==============================
# VOICE STRESS PREDICTION
# ==============================

# Emotion to stress score mapping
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

# Take one prediction from test data
sample_emotion = y_pred[0]

# Convert emotion to stress score
voice_stress_score = stress_mapping[sample_emotion]

# Determine stress level
if voice_stress_score < 40:
    voice_stress_level = "Low"
elif voice_stress_score < 70:
    voice_stress_level = "Moderate"
else:
    voice_stress_level = "High"

print("\n===== VOICE STRESS RESULT =====")
print("Predicted Emotion:", sample_emotion)
print("Voice Stress Score:", voice_stress_score)
print("Voice Stress Level:", voice_stress_level)


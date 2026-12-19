
import pandas as pd
import joblib
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import accuracy_score

# Load existing dataset
df = pd.read_csv("ravdess_voice_features.csv")

feature_columns = [
    "energy", "pitch",
    "mfcc_1", "mfcc_2", "mfcc_3",
    "mfcc_4", "mfcc_5", "mfcc_6", "mfcc_7",
    "mfcc_8", "mfcc_9", "mfcc_10",
    "mfcc_11", "mfcc_12", "mfcc_13"
]

X = df[feature_columns]
y = df["emotion"]

X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.2, random_state=42
)

model = RandomForestClassifier(
    n_estimators=100,
    random_state=42,
    n_jobs=-1
)

print("Training model...")
model.fit(X_train, y_train)

predictions = model.predict(X_test)
accuracy = accuracy_score(y_test, predictions)

joblib.dump(
    {"model": model, "feature_columns": feature_columns},
    "voice_model.pkl"
)

print("Accuracy:", round(accuracy * 100, 2), "%")
print("Model saved successfully!")
print("\nEnergy statistics:")
print(df["energy"].describe())

print("\nPitch statistics:")
print(df["pitch"].describe())

print("\nMean energy by emotion:")
print(df.groupby("emotion")["energy"].mean().round(6))

print("\nMean pitch by emotion:")
print(df.groupby("emotion")["pitch"].mean().round(2))
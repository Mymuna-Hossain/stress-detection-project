from deepface import DeepFace

result = DeepFace.analyze(
    img_path="face.jpg",
    actions=["emotion"],
    enforce_detection=True
)

if isinstance(result, list):
    result = result[0]

print("Dominant Emotion:", result["dominant_emotion"])
print("Emotion Scores:")

for emotion, score in result["emotion"].items():
    print(emotion, ":", round(score, 2), "%")


# Emotion scores
emotions = result["emotion"]

# Calculate Face Stress Score
face_score = (
    emotions["fear"] * 1.0 +
    emotions["sad"] * 0.8 +
    emotions["angry"] * 0.7 +
    emotions["disgust"] * 0.5 +
    emotions["surprise"] * 0.2
)

print("Face Stress Score:", round(face_score, 2))
# Determine Face Stress Level
if face_score <= 20:
    face_stress_level = "Low"
elif face_score <= 50:
    face_stress_level = "Moderate"
else:
    face_stress_level = "High"

print("Face Stress Level:", face_stress_level)

import os
import math
import tempfile
import logging

from pathlib import Path
from functools import lru_cache

from rest_framework import generics, status
from rest_framework.decorators import (
    api_view,
    parser_classes,
    permission_classes
)
from rest_framework.parsers import MultiPartParser, FormParser
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework.permissions import AllowAny, IsAuthenticated

from .models import StressReport
from .serializers import StressReportSerializer, RegisterSerializer


logger = logging.getLogger(__name__)


# =====================================================
# MODEL FILE PATHS
# =====================================================

BASE_DIR = Path(__file__).resolve().parents[1]

VOICE_MODEL_PATH = BASE_DIR / "ml_models" / "voice_model.pkl"
TYPING_MODEL_PATH = BASE_DIR / "ml_models" / "stress_model.pkl"


# =====================================================
# LOAD VOICE MODEL
# =====================================================

def _train_and_save_voice_model():
    import joblib
    import pandas as pd
    from sklearn.ensemble import RandomForestClassifier

    csv_path = BASE_DIR / "ml_training" / "voice" / "ravdess_voice_features.csv"
    df = pd.read_csv(csv_path)
    columns = [
        "energy",
        "pitch",
        *[f"mfcc_{i}" for i in range(1, 14)],
    ]
    model = RandomForestClassifier(n_estimators=100, random_state=42, n_jobs=-1)
    model.fit(df[columns], df["emotion"])
    joblib.dump({"model": model, "feature_columns": columns}, VOICE_MODEL_PATH)
    return model, columns


@lru_cache(maxsize=1)
def load_voice_model():
    import joblib

    try:
        if not VOICE_MODEL_PATH.exists():
            raise FileNotFoundError(
                f"Voice model not found: {VOICE_MODEL_PATH}"
            )

        loaded_data = joblib.load(VOICE_MODEL_PATH)

        if isinstance(loaded_data, dict):
            if "model" not in loaded_data:
                raise ValueError(
                    "voice_model.pkl does not contain a 'model' key."
                )
            model = loaded_data["model"]
            columns = loaded_data.get(
                "feature_columns",
                [
                    "energy",
                    "pitch",
                    *[f"mfcc_{i}" for i in range(1, 14)],
                ],
            )
        else:
            model = loaded_data
            columns = [
                "energy",
                "pitch",
                *[f"mfcc_{i}" for i in range(1, 14)],
            ]

        # Smoke-test predict to catch sklearn Cython version mismatches immediately
        import numpy as np
        model.predict(np.zeros((1, len(columns)), dtype=np.float32))
        return model, list(columns)
    except Exception as exc:
        logger.warning(
            "Voice model load failed (%s); retraining compatible model from CSV.",
            exc,
        )
        return _train_and_save_voice_model()


# =====================================================
# LOAD TYPING MODEL
# =====================================================

def _train_and_save_typing_model():
    import joblib
    import pandas as pd
    from sklearn.ensemble import RandomForestClassifier

    csv_path = (
        BASE_DIR
        / "ml_training"
        / "typing"
        / "keystrokesense-main"
        / "data"
        / "sessions_with_features.csv"
    )
    df = pd.read_csv(csv_path)
    X = df[TYPING_FEATURES].fillna(0)
    y = df["self_stress_level"]
    model = RandomForestClassifier(n_estimators=200, random_state=42)
    model.fit(X, y)
    joblib.dump(model, TYPING_MODEL_PATH)
    return model


@lru_cache(maxsize=1)
def load_typing_model():
    import joblib

    try:
        if not TYPING_MODEL_PATH.exists():
            raise FileNotFoundError(
                f"Typing model not found: {TYPING_MODEL_PATH}"
            )

        model = joblib.load(TYPING_MODEL_PATH)
        # Smoke-test predict to catch sklearn Cython version mismatches immediately
        import numpy as np
        model.predict(np.zeros((1, len(TYPING_FEATURES)), dtype=float))
        return model
    except Exception as exc:
        logger.warning(
            "Typing model load failed (%s); retraining compatible model from CSV.",
            exc,
        )
        return _train_and_save_typing_model()


TYPING_FEATURES = [
    "chars_per_sec",
    "mistakes_per_char",
    "difficulty_score",
    "word_mistake_rate",
    "accuracy_percent",
    "sleep_hours",
]


# =====================================================
# STRESS REPORT APIs
# =====================================================

class StressReportListCreateView(generics.ListCreateAPIView):

    serializer_class = StressReportSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return StressReport.objects.filter(
            user=self.request.user
        ).order_by("-created_at")

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class StressReportDetailView(generics.RetrieveUpdateDestroyAPIView):

    serializer_class = StressReportSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return StressReport.objects.filter(
            user=self.request.user
        )


# =====================================================
# FACE STRESS ANALYSIS API
# =====================================================

@api_view(["POST"])
@parser_classes([MultiPartParser, FormParser])
def face_stress_analysis(request):

    uploaded_image = request.FILES.get("image")

    if uploaded_image is None:
        return Response(
            {"error": "Upload an image using the 'image' field."},
            status=status.HTTP_400_BAD_REQUEST
        )

    temp_path = None

    try:
        import cv2
        import numpy as np

        suffix = os.path.splitext(uploaded_image.name)[1] or ".jpg"

        with tempfile.NamedTemporaryFile(
            suffix=suffix,
            delete=False
        ) as temp_file:

            for chunk in uploaded_image.chunks():
                temp_file.write(chunk)

            temp_path = temp_file.name

        # Reduce large image dimensions before analysis
        image = cv2.imread(temp_path)

        if image is None:
            return Response(
                {"error": "Invalid image file."},
                status=status.HTTP_400_BAD_REQUEST
            )

        height, width = image.shape[:2]
        max_dimension = 480

        if max(height, width) > max_dimension:

            scale = max_dimension / max(height, width)

            new_width = int(width * scale)
            new_height = int(height * scale)

            image = cv2.resize(
                image,
                (new_width, new_height),
                interpolation=cv2.INTER_AREA
            )

            cv2.imwrite(temp_path, image)

        del image

        from deepface import DeepFace

        result = DeepFace.analyze(
            img_path=temp_path,
            actions=["emotion"],
            enforce_detection=True
        )

        if isinstance(result, list):

            if not result:
                return Response(
                    {"error": "No face detected in the image."},
                    status=status.HTTP_400_BAD_REQUEST
                )

            result = result[0]

        emotions = result.get("emotion", {})

        face_score = (
            float(emotions.get("fear", 0)) * 1.0
            + float(emotions.get("sad", 0)) * 0.8
            + float(emotions.get("angry", 0)) * 0.7
            + float(emotions.get("disgust", 0)) * 0.5
            + float(emotions.get("surprise", 0)) * 0.2
        )

        face_score = float(np.clip(face_score, 0, 100))

        if face_score <= 20:
            level = "Low"
        elif face_score <= 50:
            level = "Moderate"
        else:
            level = "High"

        return Response({
            "dominant_emotion": result.get("dominant_emotion"),
            "emotion_scores": emotions,
            "face_stress_score": round(face_score, 2),
            "face_stress_level": level,
            "message": (
                "Experimental facial-emotion estimate; "
                "not a validated medical stress assessment."
            )
        })

    except ValueError as exc:
        msg = str(exc).lower()
        if "face could not be detected" in msg or "no face" in msg:
            return Response(
                {
                    "error": (
                        "No face detected. Please position your face clearly "
                        "in front of the camera with good lighting."
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )
        logger.exception("FACE ANALYSIS VALUE ERROR")
        return Response(
            {"error": "Face analysis failed. Please try another photo."},
            status=status.HTTP_400_BAD_REQUEST,
        )

    except Exception:
        logger.exception("FACE ANALYSIS FAILED")
        return Response(
            {"error": "Unable to analyze the photo right now. Please try again."},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

    finally:

        if temp_path and os.path.exists(temp_path):
            try:
                os.remove(temp_path)
            except OSError:
                logger.exception("FACE TEMP FILE CLEANUP FAILED")


# =====================================================
# VOICE STRESS ANALYSIS API
# =====================================================


class VoiceAnalysisView(APIView):

    parser_classes = [MultiPartParser, FormParser]

    def post(self, request):

        audio_file = request.FILES.get("audio")

        if audio_file is None:
            return Response(
                {"error": "Upload an audio file using the 'audio' field."},
                status=status.HTTP_400_BAD_REQUEST
            )

        # Maximum audio upload size: 10 MB
        if audio_file.size > 10 * 1024 * 1024:
            return Response(
                {"error": "Audio file is too large. Maximum size is 10 MB."},
                status=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE
            )

        temp_path = None

        try:
            import librosa
            import numpy as np

            voice_model, feature_columns = load_voice_model()

            suffix = os.path.splitext(audio_file.name)[1] or ".wav"

            with tempfile.NamedTemporaryFile(
                suffix=suffix,
                delete=False
            ) as temp_file:

                for chunk in audio_file.chunks():
                    temp_file.write(chunk)

                temp_path = temp_file.name

            # Process maximum 15 seconds
            y, sr = librosa.load(
                temp_path,
                sr=None,
                mono=True,
                duration=15,
                dtype=np.float32
            )

            if len(y) == 0:
                return Response(
                    {"error": "The uploaded audio is empty."},
                    status=status.HTTP_400_BAD_REQUEST
                )

            if sr < 102:
                return Response(
                    {"error": "Audio sample rate is too low."},
                    status=status.HTTP_400_BAD_REQUEST
                )

            # Energy
            energy = float(np.mean(y ** 2))

            # Pitch - same method as training
            pitches = librosa.yin(
                y,
                fmin=50,
                fmax=min(2000, sr / 2 - 1),
                sr=sr
            )

            pitches = pitches[np.isfinite(pitches)]

            pitch = (
                float(np.mean(pitches))
                if len(pitches) else 0.0
            )

            del pitches

            # MFCC
            mfcc = librosa.feature.mfcc(
                y=y,
                sr=sr,
                n_mfcc=13
            )

            mfcc_features = np.mean(mfcc, axis=1)

            del mfcc
            del y

            feature_values = {
                "energy": energy,
                "pitch": pitch
            }

            for i, value in enumerate(mfcc_features, start=1):
                feature_values[f"mfcc_{i}"] = float(value)

            del mfcc_features

            missing = [
                col for col in feature_columns
                if col not in feature_values
            ]

            if missing:
                return Response(
                    {
                        "error": "Missing model features",
                        "missing": missing
                    },
                    status=status.HTTP_500_INTERNAL_SERVER_ERROR
                )

            features = np.array([[
                feature_values[col]
                for col in feature_columns
            ]], dtype=np.float32)

            emotion = str(
                voice_model.predict(features)[0]
            ).strip().lower()

            probabilities = None
            confidence = None
            emotion_warning = None

            if hasattr(voice_model, "predict_proba"):

                probs = voice_model.predict_proba(features)[0]

                probabilities = {
                    str(label): round(float(prob), 4)
                    for label, prob in zip(
                        voice_model.classes_,
                        probs
                    )
                }

                confidence = float(np.max(probs))

                if confidence < 0.40:
                    emotion_warning = (
                        "Emotion prediction is uncertain. "
                        "Speaking loudly does not necessarily mean anger."
                    )

            emotion_base = {
                "calm": 10,
                "happy": 20,
                "neutral": 25,
                "surprised": 40,
                "sad": 50,
                "disgust": 60,
                "angry": 75,
                "fearful": 85
            }.get(emotion, 40)

            energy_adjustment = np.clip(
                (np.log10(max(energy, 1e-8)) + 2.5) * 4,
                -8,
                8
            )

            pitch_adjustment = np.clip(
                (pitch - 180) / 25,
                -6,
                6
            )

            score = int(round(np.clip(
                emotion_base + energy_adjustment + pitch_adjustment,
                0,
                100
            )))

            if score < 40:
                level = "Low"
            elif score < 85:
                level = "Moderate"
            else:
                level = "High"

            return Response({
                "predicted_emotion": emotion.title(),
                "voice_stress_score": score,
                "stress_level": level,
                "emotion_confidence": (
                    round(confidence, 4)
                    if confidence is not None else None
                ),
                "emotion_warning": emotion_warning,
                "emotion_probabilities": probabilities,
                "voice_energy": round(energy, 6),
                "voice_pitch": round(pitch, 2),
                "message": (
                    "Experimental demo score based on emotion, energy "
                    "and pitch. Not a validated stress measurement."
                )
            })

        except Exception:
            logger.exception("VOICE ANALYSIS FAILED")
            return Response(
                {
                    "error": "Unable to analyze your voice right now. Please try again."
                },
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

        finally:
            if temp_path and os.path.exists(temp_path):
                try:
                    os.remove(temp_path)
                except OSError:
                    logger.exception("VOICE TEMP FILE CLEANUP FAILED")

# =====================================================
# TYPING STRESS ANALYSIS API
# =====================================================

@api_view(["POST"])
def typing_stress_analysis(request):

    missing = [
        name for name in TYPING_FEATURES
        if name not in request.data
    ]

    if missing:
        return Response(
            {
                "error": "Missing required features",
                "missing": missing
            },
            status=status.HTTP_400_BAD_REQUEST
        )

    try:
        import numpy as np

        values = [
            float(request.data[name])
            for name in TYPING_FEATURES
        ]

        if not np.all(np.isfinite(values)):
            return Response(
                {"error": "Feature values must be finite."},
                status=status.HTTP_400_BAD_REQUEST
            )

        if not 0 <= values[4] <= 100:
            return Response(
                {"error": "accuracy_percent must be between 0 and 100."},
                status=status.HTTP_400_BAD_REQUEST
            )

        if values[5] < 0:
            return Response(
                {"error": "sleep_hours cannot be negative."},
                status=status.HTTP_400_BAD_REQUEST
            )

        typing_model = load_typing_model()

        features = np.array([values], dtype=float)

        prediction = int(typing_model.predict(features)[0])

        result_mapping = {
            0: {
                "predicted_label": "Calm",
                "typing_stress_score": 15,
                "stress_level": "Low",
            },
            1: {
                "predicted_label": "Normal",
                "typing_stress_score": 50,
                "stress_level": "Moderate",
            },
            2: {
                "predicted_label": "Stressed",
                "typing_stress_score": 85,
                "stress_level": "High",
            },
        }

        if prediction not in result_mapping:
            raise ValueError(
                f"Unexpected model prediction: {prediction}"
            )

        result = result_mapping[prediction]

        return Response(
            {
                "predicted_class": prediction,
                **result,
                "message": (
                    "Experimental typing-based stress prediction; "
                    "not a validated medical assessment."
                )
            },
            status=status.HTTP_200_OK
        )

    except (TypeError, ValueError):

        logger.exception("TYPING INPUT OR PREDICTION ERROR")

        return Response(
            {"error": "Invalid typing input. Please try again."},
            status=status.HTTP_400_BAD_REQUEST
        )

    except Exception:

        logger.exception("TYPING ANALYSIS FAILED")

        return Response(
            {"error": "Unable to analyze typing data right now. Please try again."},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


# =====================================================
# COMBINED STRESS ANALYSIS API
# =====================================================

@api_view(["POST"])
@permission_classes([IsAuthenticated])
def combined_stress_analysis(request):

    try:

        face_score = float(request.data["face_score"])
        voice_score = float(request.data["voice_score"])
        typing_score = float(request.data["typing_score"])

        scores = [
            face_score,
            voice_score,
            typing_score
        ]

        if any(
            not math.isfinite(score) or score < 0 or score > 100
            for score in scores
        ):
            return Response(
                {"error": "Scores must be between 0 and 100"},
                status=status.HTTP_400_BAD_REQUEST
            )

        combined_score = round(sum(scores) / 3)

        if combined_score < 40:

            stress_level = "Low"

            recommendation = (
                "Your stress level is low. Maintain a healthy routine, "
                "get enough sleep and continue relaxing activities."
            )

        elif combined_score < 70:

            stress_level = "Moderate"

            recommendation = (
                "Your stress level is moderate. Try deep breathing, "
                "meditation and taking short breaks."
            )

        else:

            stress_level = "High"

            recommendation = (
                "Your stress level is high. Try grounding exercises, "
                "relaxation activities and consider seeking support "
                "if you continue feeling stressed."
            )

        report = StressReport.objects.create(
            user=request.user,
            face_score=face_score,
            voice_score=voice_score,
            typing_score=typing_score,
            final_score=combined_score,
            stress_level=stress_level,
            recommendation=recommendation
        )

        return Response(
            {
                "report_id": report.id,
                "user_id": report.user.id,
                "username": report.user.username,
                "face_score": report.face_score,
                "voice_score": report.voice_score,
                "typing_score": report.typing_score,
                "combined_stress_score": report.final_score,
                "stress_level": report.stress_level,
                "recommendation": report.recommendation,
                "created_at": report.created_at,
                "message": (
                    "Result saved successfully. "
                    "Experimental result, not a medical diagnosis."
                )
            },
            status=status.HTTP_201_CREATED
        )

    except (KeyError, ValueError, TypeError):

        return Response(
            {"error": "Please provide all three valid scores."},
            status=status.HTTP_400_BAD_REQUEST
        )


# =====================================================
# USER REGISTRATION API
# =====================================================

class RegisterView(generics.CreateAPIView):

    serializer_class = RegisterSerializer
    permission_classes = [AllowAny]


# =====================================================
# HEALTH CHECK API (lightweight warm-up endpoint)
# =====================================================

@api_view(["GET"])
@permission_classes([AllowAny])
def health_check(request):
    return Response({"status": "ok"}, status=status.HTTP_200_OK)

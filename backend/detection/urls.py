from django.urls import path
from .views import (
    StressReportListCreateView,
    StressReportDetailView,
    face_stress_analysis,
    VoiceAnalysisView,
    typing_stress_analysis,
    combined_stress_analysis,
    RegisterView,
    health_check,

)
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView


urlpatterns = [
    path('health/', health_check, name='health-check'),
    path('stress/', StressReportListCreateView.as_view()),
    path('stress/<int:pk>/', StressReportDetailView.as_view()),
    path('face-analysis/', face_stress_analysis, name='face-analysis'),
    path('voice-analysis/', VoiceAnalysisView.as_view(), name='voice-analysis'),
    path('typing-analysis/', typing_stress_analysis, name='typing-analysis'),
    path('combined-analysis/', combined_stress_analysis, name='combined-analysis'),
    path('register/', RegisterView.as_view(), name='register'),
    path('login/', TokenObtainPairView.as_view(), name='login'),
    path('token/refresh/', TokenRefreshView.as_view(), name='token-refresh'),
]
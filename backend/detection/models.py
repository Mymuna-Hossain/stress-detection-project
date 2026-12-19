
from django.db import models
from django.contrib.auth.models import User


class StressReport(models.Model):
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='stress_reports',
        null=True,
        blank=True
    )

    face_score = models.FloatField()
    voice_score = models.FloatField()
    typing_score = models.FloatField()
    final_score = models.FloatField()
    stress_level = models.CharField(max_length=20)
    recommendation = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.stress_level} - {self.final_score}"

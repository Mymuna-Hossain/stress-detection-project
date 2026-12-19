from rest_framework import serializers
from .models import StressReport


class StressReportSerializer(serializers.ModelSerializer):
    class Meta:
        model = StressReport
        fields = '__all__'
        read_only_fields = ['user', 'created_at']

from django.contrib.auth.models import User
from rest_framework import serializers


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(
        write_only=True,
        min_length=8
    )

    class Meta:
        model = User
        fields = ['id', 'username', 'email', 'password']

    def create(self, validated_data):
        user = User.objects.create_user(
            username=validated_data['username'],
            email=validated_data['email'],
            password=validated_data['password']
        )
        return user
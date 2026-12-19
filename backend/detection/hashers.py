from django.contrib.auth.hashers import PBKDF2PasswordHasher


class FastPBKDF2PasswordHasher(PBKDF2PasswordHasher):
    """Tuned PBKDF2-SHA256 hasher for low-CPU hosts (~10x faster than Django 6 default while staying secure)."""
    iterations = 100_000

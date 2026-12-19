
import time


class TypingFeatureExtractor:
    def __init__(self):
        self.key_press_times = []
        self.key_durations = []
        self.intervals = []

    def key_press(self):
        current_time = time.time()

        if self.key_press_times:
            interval = current_time - self.key_press_times[-1]
            self.intervals.append(interval)

        self.key_press_times.append(current_time)

    def key_release(self, press_time, release_time):
        duration = release_time - press_time
        self.key_durations.append(duration)

    def get_features(self):
        avg_duration = (
            sum(self.key_durations) / len(self.key_durations)
            if self.key_durations else 0
        )

        avg_interval = (
            sum(self.intervals) / len(self.intervals)
            if self.intervals else 0
        )

        total_time = (
            self.key_press_times[-1] - self.key_press_times[0]
            if len(self.key_press_times) > 1 else 0
        )

        typing_speed = (
            len(self.key_press_times) / total_time * 60
            if total_time > 0 else 0
        )

        return {
            "avg_key_duration": round(avg_duration, 4),
            "avg_inter_key_interval": round(avg_interval, 4),
            "typing_speed": round(typing_speed, 2)
        }

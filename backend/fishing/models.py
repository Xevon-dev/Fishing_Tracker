from django.conf import settings
from django.db import models


class WaterBody(models.Model):
    external_id = models.CharField(max_length=255, unique=True)
    name = models.CharField(max_length=255, blank=True)
    geometry = models.JSONField(default=dict)
    properties = models.JSONField(default=dict, blank=True)
    source = models.CharField(max_length=50, default='openstreetmap')
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ('name', 'external_id')


class TackleSet(models.Model):
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='tackle_sets')
    name = models.CharField(max_length=255)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ('name',)


class TackleParameter(models.Model):
    tackle_set = models.ForeignKey(TackleSet, on_delete=models.CASCADE, related_name='parameters')
    name = models.CharField(max_length=255)
    value = models.TextField()
    position = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ('position', 'id')


class FishingSession(models.Model):
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='fishing_sessions')
    water_name = models.CharField(max_length=255)
    latitude = models.DecimalField(max_digits=9, decimal_places=6)
    longitude = models.DecimalField(max_digits=9, decimal_places=6)
    started_at = models.DateTimeField()
    ended_at = models.DateTimeField(null=True, blank=True)
    water_polygon = models.JSONField(default=list, blank=True)
    map_zoom = models.FloatField(default=15)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ('-started_at',)


class SessionTackle(models.Model):
    session = models.ForeignKey(FishingSession, on_delete=models.CASCADE, related_name='session_tackles')
    tackle_set = models.ForeignKey(TackleSet, on_delete=models.PROTECT, related_name='session_usages')

    class Meta:
        constraints = [
            models.UniqueConstraint(fields=('session', 'tackle_set'), name='unique_tackle_per_session'),
        ]


class TackleCast(models.Model):
    session_tackle = models.ForeignKey(SessionTackle, on_delete=models.CASCADE, related_name='casts')
    direction_hour = models.PositiveSmallIntegerField()
    latitude = models.DecimalField(max_digits=9, decimal_places=6)
    longitude = models.DecimalField(max_digits=9, decimal_places=6)
    cast_at = models.DateTimeField()
    parameter_snapshot = models.JSONField(default=list)

    class Meta:
        ordering = ('cast_at',)


class CatchRecord(models.Model):
    session_tackle = models.ForeignKey(SessionTackle, on_delete=models.CASCADE, related_name='catches')
    tackle_cast = models.ForeignKey(TackleCast, on_delete=models.SET_NULL, null=True, blank=True, related_name='catches')
    caught_at = models.DateTimeField()
    fish_name = models.CharField(max_length=255, null=True, blank=True)
    weight_kg = models.DecimalField(max_digits=8, decimal_places=3, null=True, blank=True)
    note = models.TextField(blank=True)
    fish_escaped = models.BooleanField(default=False)

    class Meta:
        ordering = ('-caught_at',)


class NeighborNote(models.Model):
    session = models.ForeignKey(FishingSession, on_delete=models.CASCADE, related_name='neighbor_notes')
    neighbor_name = models.CharField(max_length=255)
    note = models.TextField(blank=True)
    latitude = models.DecimalField(max_digits=9, decimal_places=6)
    longitude = models.DecimalField(max_digits=9, decimal_places=6)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ('created_at',)

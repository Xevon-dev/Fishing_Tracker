from rest_framework import serializers

from .models import CatchRecord, FishingSession, NeighborNote, SessionTackle, TackleCast, TackleParameter, TackleSet


class TackleParameterSerializer(serializers.ModelSerializer):
    class Meta:
        model = TackleParameter
        fields = ('id', 'name', 'value', 'position')


class TackleSetSerializer(serializers.ModelSerializer):
    parameters = TackleParameterSerializer(many=True, required=False)

    class Meta:
        model = TackleSet
        fields = ('id', 'name', 'created_at', 'updated_at', 'parameters')
        read_only_fields = ('id', 'created_at', 'updated_at')

    def create(self, validated_data):
        parameters = validated_data.pop('parameters', [])
        tackle_set = TackleSet.objects.create(user=self.context['request'].user, **validated_data)
        TackleParameter.objects.bulk_create(
            [TackleParameter(tackle_set=tackle_set, **item) for item in parameters],
        )
        return tackle_set

    def update(self, instance, validated_data):
        parameters = validated_data.pop('parameters', None)
        instance.name = validated_data.get('name', instance.name)
        instance.save()
        if parameters is not None:
            instance.parameters.all().delete()
            TackleParameter.objects.bulk_create(
                [TackleParameter(tackle_set=instance, **item) for item in parameters],
            )
        return instance


class FishingSessionSerializer(serializers.ModelSerializer):
    class Meta:
        model = FishingSession
        fields = ('id', 'water_name', 'latitude', 'longitude', 'started_at', 'ended_at', 'created_at')
        read_only_fields = ('id', 'created_at')


class SessionTackleSerializer(serializers.ModelSerializer):
    class Meta:
        model = SessionTackle
        fields = ('id', 'session', 'tackle_set')


class TackleCastSerializer(serializers.ModelSerializer):
    class Meta:
        model = TackleCast
        fields = ('id', 'session_tackle', 'direction_hour', 'latitude', 'longitude', 'cast_at', 'parameter_snapshot')


class CatchRecordSerializer(serializers.ModelSerializer):
    class Meta:
        model = CatchRecord
        fields = ('id', 'session_tackle', 'tackle_cast', 'caught_at', 'fish_name', 'weight_kg', 'note', 'fish_escaped')


class NeighborNoteSerializer(serializers.ModelSerializer):
    class Meta:
        model = NeighborNote
        fields = ('id', 'session', 'neighbor_name', 'note', 'latitude', 'longitude', 'created_at', 'updated_at')
        read_only_fields = ('id', 'created_at', 'updated_at')

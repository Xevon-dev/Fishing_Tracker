import decimal

from rest_framework import serializers

from .models import (
    CatchRecord,
    FishingSession,
    NeighborNote,
    SessionTackle,
    TackleCast,
    TackleParameter,
    TackleSet,
)


class RoundingDecimalField(serializers.DecimalField):
    def __init__(self, **kwargs):
        kwargs.setdefault('max_digits', 9)
        kwargs.setdefault('decimal_places', 6)
        super().__init__(**kwargs)

    def to_internal_value(self, data):
        try:
            value = decimal.Decimal(str(data))
        except (decimal.InvalidOperation, TypeError, ValueError):
            self.fail('invalid')
        if value.is_finite():
            value = value.quantize(
                decimal.Decimal(f'1e-{self.decimal_places}'),
                rounding=decimal.ROUND_HALF_UP,
            )
        return super().to_internal_value(value)


class TackleParameterSerializer(serializers.ModelSerializer):
    class Meta:
        model = TackleParameter
        fields = ('id', 'name', 'value', 'position')
        read_only_fields = ('id', 'position')


class TackleSetSerializer(serializers.ModelSerializer):
    parameters = TackleParameterSerializer(many=True, required=False)

    class Meta:
        model = TackleSet
        fields = ('id', 'name', 'created_at', 'updated_at', 'parameters')
        read_only_fields = ('id', 'created_at', 'updated_at')

    def create(self, validated_data):
        parameters = validated_data.pop('parameters', [])
        tackle_set = TackleSet.objects.create(
            user=self.context['request'].user,
            **validated_data,
        )
        TackleParameter.objects.bulk_create(
            [
                TackleParameter(tackle_set=tackle_set, position=index, **item)
                for index, item in enumerate(parameters)
            ],
        )
        return tackle_set

    def update(self, instance, validated_data):
        parameters = validated_data.pop('parameters', None)
        instance.name = validated_data.get('name', instance.name)
        instance.save()
        if parameters is not None:
            instance.parameters.all().delete()
            TackleParameter.objects.bulk_create(
                [
                    TackleParameter(tackle_set=instance, position=index, **item)
                    for index, item in enumerate(parameters)
                ],
            )
        return instance


class SessionTackleSerializer(serializers.ModelSerializer):
    tackle_set_details = TackleSetSerializer(source='tackle_set', read_only=True)

    class Meta:
        model = SessionTackle
        fields = ('id', 'session', 'tackle_set', 'tackle_set_details')

    def validate(self, attrs):
        user = self.context['request'].user
        if attrs['session'].user_id != user.id:
            raise serializers.ValidationError('Сесія належить іншому користувачу')
        if attrs['tackle_set'].user_id != user.id:
            raise serializers.ValidationError('Комплект належить іншому користувачу')
        return attrs


class TackleCastSerializer(serializers.ModelSerializer):
    tackle_set_id = serializers.IntegerField(
        source='session_tackle.tackle_set_id',
        read_only=True,
    )
    latitude = RoundingDecimalField()
    longitude = RoundingDecimalField()

    class Meta:
        model = TackleCast
        fields = (
            'id',
            'session_tackle',
            'tackle_set_id',
            'direction_hour',
            'latitude',
            'longitude',
            'cast_at',
            'parameter_snapshot',
        )

    def validate_session_tackle(self, value):
        if value.session.user_id != self.context['request'].user.id:
            raise serializers.ValidationError('Сесія належить іншому користувачу')
        return value


class CatchRecordSerializer(serializers.ModelSerializer):
    tackle_set_id = serializers.IntegerField(
        source='session_tackle.tackle_set_id',
        read_only=True,
    )
    weight_kg = RoundingDecimalField(
        max_digits=8,
        decimal_places=3,
        required=False,
        allow_null=True,
    )

    class Meta:
        model = CatchRecord
        fields = (
            'id',
            'session_tackle',
            'tackle_cast',
            'tackle_set_id',
            'caught_at',
            'fish_name',
            'weight_kg',
            'note',
            'fish_escaped',
        )

    def validate(self, attrs):
        if attrs['session_tackle'].session.user_id != self.context['request'].user.id:
            raise serializers.ValidationError('Сесія належить іншому користувачу')
        tackle_cast = attrs.get('tackle_cast')
        if tackle_cast is not None and tackle_cast.session_tackle_id != attrs['session_tackle'].id:
            raise serializers.ValidationError('Закид належить іншому комплекту')
        return attrs


class NeighborNoteSerializer(serializers.ModelSerializer):
    latitude = RoundingDecimalField()
    longitude = RoundingDecimalField()

    class Meta:
        model = NeighborNote
        fields = (
            'id',
            'session',
            'neighbor_name',
            'note',
            'latitude',
            'longitude',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'created_at', 'updated_at')

    def validate_session(self, value):
        if value.user_id != self.context['request'].user.id:
            raise serializers.ValidationError('Сесія належить іншому користувачу')
        return value


class FishingSessionSerializer(serializers.ModelSerializer):
    session_tackles = SessionTackleSerializer(many=True, read_only=True)
    casts = serializers.SerializerMethodField()
    catches = serializers.SerializerMethodField()
    neighbor_notes = NeighborNoteSerializer(many=True, read_only=True)
    latitude = RoundingDecimalField()
    longitude = RoundingDecimalField()

    class Meta:
        model = FishingSession
        fields = (
            'id',
            'water_name',
            'latitude',
            'longitude',
            'started_at',
            'ended_at',
            'water_polygon',
            'map_zoom',
            'created_at',
            'session_tackles',
            'casts',
            'catches',
            'neighbor_notes',
        )
        read_only_fields = ('id', 'created_at')

    def get_casts(self, obj):
        casts = TackleCast.objects.filter(
            session_tackle__session=obj,
        ).select_related('session_tackle')
        return TackleCastSerializer(casts, many=True, context=self.context).data

    def get_catches(self, obj):
        catches = CatchRecord.objects.filter(
            session_tackle__session=obj,
        ).select_related('session_tackle')
        return CatchRecordSerializer(catches, many=True, context=self.context).data

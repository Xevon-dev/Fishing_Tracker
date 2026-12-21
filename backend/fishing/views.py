from rest_framework import permissions, viewsets

from .models import (
    CatchRecord,
    FishingSession,
    NeighborNote,
    SessionTackle,
    TackleCast,
    TackleSet,
)
from .serializers import (
    CatchRecordSerializer,
    FishingSessionSerializer,
    NeighborNoteSerializer,
    SessionTackleSerializer,
    TackleCastSerializer,
    TackleSetSerializer,
)


class UserOwnedViewSet(viewsets.ModelViewSet):
    permission_classes = (permissions.IsAuthenticated,)


class TackleSetViewSet(UserOwnedViewSet):
    serializer_class = TackleSetSerializer

    def get_queryset(self):
        return TackleSet.objects.filter(
            user=self.request.user,
        ).prefetch_related('parameters')


class FishingSessionViewSet(UserOwnedViewSet):
    serializer_class = FishingSessionSerializer

    def get_queryset(self):
        return FishingSession.objects.filter(
            user=self.request.user,
        ).prefetch_related(
            'session_tackles__tackle_set__parameters',
            'neighbor_notes',
        )

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class SessionTackleViewSet(UserOwnedViewSet):
    serializer_class = SessionTackleSerializer

    def get_queryset(self):
        return SessionTackle.objects.filter(
            session__user=self.request.user,
        ).select_related('tackle_set')


class TackleCastViewSet(UserOwnedViewSet):
    serializer_class = TackleCastSerializer

    def get_queryset(self):
        return TackleCast.objects.filter(
            session_tackle__session__user=self.request.user,
        ).select_related('session_tackle')


class CatchRecordViewSet(UserOwnedViewSet):
    serializer_class = CatchRecordSerializer

    def get_queryset(self):
        return CatchRecord.objects.filter(
            session_tackle__session__user=self.request.user,
        ).select_related('session_tackle')


class NeighborNoteViewSet(UserOwnedViewSet):
    serializer_class = NeighborNoteSerializer

    def get_queryset(self):
        return NeighborNote.objects.filter(session__user=self.request.user)

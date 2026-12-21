from rest_framework.routers import DefaultRouter

from .views import CatchRecordViewSet, FishingSessionViewSet, NeighborNoteViewSet, SessionTackleViewSet, TackleCastViewSet, TackleSetViewSet

router = DefaultRouter()
router.register('tackle-sets', TackleSetViewSet, basename='tackle-set')
router.register('sessions', FishingSessionViewSet, basename='session')
router.register('session-tackles', SessionTackleViewSet, basename='session-tackle')
router.register('casts', TackleCastViewSet, basename='cast')
router.register('catches', CatchRecordViewSet, basename='catch')
router.register('neighbor-notes', NeighborNoteViewSet, basename='neighbor-note')

urlpatterns = router.urls

import json
from pathlib import Path

from django.core.management.base import BaseCommand, CommandError

from fishing.models import WaterBody


class Command(BaseCommand):
    help = 'Import water bodies from the Львів GeoJSON FeatureCollection.'

    def add_arguments(self, parser):
        parser.add_argument(
            '--file',
            type=Path,
            default=Path(__file__).resolve().parents[2] / 'data' / 'water_bodies_lviv.geojson',
            help='Path to a GeoJSON FeatureCollection.',
        )
        parser.add_argument(
            '--replace',
            action='store_true',
            help='Delete existing imported water bodies before importing.',
        )
        parser.add_argument(
            '--skip-if-populated',
            action='store_true',
            help='Skip the import when all source features already exist.',
        )

    def handle(self, *args, **options):
        source_path = options['file']
        if not source_path.exists():
            raise CommandError(f'GeoJSON file not found: {source_path}')

        try:
            payload = json.loads(source_path.read_text(encoding='utf-8'))
        except (OSError, json.JSONDecodeError) as error:
            raise CommandError(f'Unable to read GeoJSON: {error}') from error

        features = payload.get('features')
        if not isinstance(features, list):
            raise CommandError('GeoJSON must contain a features array.')

        if (
            options['skip_if_populated']
            and not options['replace']
            and WaterBody.objects.filter(source='openstreetmap').count() >= len(features)
        ):
            self.stdout.write(
                self.style.SUCCESS(
                    f'Water bodies already imported: {WaterBody.objects.count()}. '
                    'Skipping import.'
                )
            )
            return

        if options['replace']:
            WaterBody.objects.all().delete()

        imported = 0
        skipped = 0
        for feature in features:
            if not isinstance(feature, dict):
                skipped += 1
                continue

            properties = feature.get('properties') or {}
            geometry = feature.get('geometry') or {}
            external_id = str(properties.get('@id') or feature.get('id') or '')
            if not external_id:
                skipped += 1
                continue

            name = (
                properties.get('name:uk')
                or properties.get('name')
                or properties.get('name:ru')
                or ''
            )
            WaterBody.objects.update_or_create(
                external_id=external_id,
                defaults={
                    'name': str(name),
                    'geometry': geometry,
                    'properties': properties,
                    'source': 'openstreetmap',
                },
            )
            imported += 1

        self.stdout.write(
            self.style.SUCCESS(
                f'Imported {imported} water bodies; skipped {skipped}. '
                f'Total in database: {WaterBody.objects.count()}.'
            )
        )

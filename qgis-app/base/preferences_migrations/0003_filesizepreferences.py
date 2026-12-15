import django.db.models.deletion
import django.db.models.manager
from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ("preferences", "0002_auto_20181220_0803"),
    ]

    operations = [
        migrations.CreateModel(
            name="FilesizePreferences",
            fields=[
                (
                    "preferences_ptr",
                    models.OneToOneField(
                        auto_created=True,
                        on_delete=django.db.models.deletion.CASCADE,
                        parent_link=True,
                        primary_key=True,
                        serialize=False,
                        to="preferences.preferences",
                    ),
                ),
                (
                    "wavefront_filesize_limit",
                    models.FloatField(default=10, help_text="filesize in mb"),
                ),
            ],
            bases=("preferences.preferences",),
            managers=[
                ("singleton", django.db.models.manager.Manager()),
            ],
        ),
    ]

from django.db import migrations


class Migration(migrations.Migration):
    """Drop the Hub's FilesizePreferences from the migration state only.

    The model left this codebase, but production still has its table with a
    row in it. A plain DeleteModel would drop that table, so the database stays
    as it is. Dropping the table can be its own change.
    """

    dependencies = [
        ("preferences", "0004_sitepreference"),
    ]

    operations = [
        migrations.SeparateDatabaseAndState(
            state_operations=[
                migrations.DeleteModel(name="FilesizePreferences"),
            ],
        ),
    ]

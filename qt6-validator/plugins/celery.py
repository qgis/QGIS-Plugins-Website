from __future__ import absolute_import

import logging
import os

from celery import Celery

logger = logging.getLogger("plugins")

app = Celery("plugins")

app.conf.update(
    broker_url=os.environ.get("CELERY_BROKER_URL", "amqp://rabbitmq:5672"),
    result_backend=os.environ.get("CELERY_RESULT_BACKEND", "rpc://"),
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",
)

# The Nix dev stack shares a broker folder with the site instead of RabbitMQ.
_broker_folder = os.environ.get("CELERY_BROKER_FOLDER")
if _broker_folder:
    app.conf.update(
        broker_url="filesystem://",
        broker_transport_options={
            "data_folder_in": _broker_folder,
            "data_folder_out": _broker_folder,
            "control_folder": os.path.join(_broker_folder, "control"),
        },
        result_backend=None,
    )

app.autodiscover_tasks(["plugins.tasks"])

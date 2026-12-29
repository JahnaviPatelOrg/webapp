"""Settings for the pull request checks.

Same as the normal settings, except that logs stay on the console. The normal
settings send logs to CloudWatch as soon as the app starts, which needs AWS access.
"""
from .settings import *  # noqa: F401,F403

LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "handlers": {"console": {"class": "logging.StreamHandler"}},
    "root": {"handlers": ["console"], "level": "WARNING"},
}

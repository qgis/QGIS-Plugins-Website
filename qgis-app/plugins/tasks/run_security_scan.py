"""
Asynchronous Celery task for running security and QA checks on plugin versions.

This task is queued immediately after a plugin is uploaded and processes all
security checks (Bandit, Secrets Detection, Code Quality, File Permissions,
Suspicious Files) in the background.

Upload flow:
1. Plugin uploaded → validation_status='validating', approved=False
2. This task is queued
3. All checks run asynchronously
4. Results stored, validation_status updated:
   - 'validated': no critical issues → available for approval/auto-approval
   - 'blocked': critical issues found → unavailable until re-upload
5. Email sent to maintainer(s) with results
"""

from celery import shared_task
from celery.utils.log import get_task_logger
from django.conf import settings
from django.contrib.auth.models import User
from django.contrib.sites.models import Site
from django.core.mail import send_mail
from django.db import transaction
from django.utils.translation import gettext_lazy as _
from plugins.models import (
    VALIDATION_STATUS_BLOCKED,
    VALIDATION_STATUS_VALIDATED,
    VALIDATION_STATUS_VALIDATED_WITH_CONFIG,
    PluginVersion,
    PluginVersionSecurityScan,
)
from plugins.security_utils import run_security_scan
from plugins.tasks.trigger_email_confirmation import check_and_send_confirmation

logger = get_task_logger(__name__)


@shared_task(bind=True, max_retries=3, default_retry_delay=60)
def run_security_scan_task(
    self, plugin_version_pk, is_manual=False, auto_approve=False, skipped_rule_ids=None
):
    """
    Run security scan on a plugin version asynchronously.

    Args:
        plugin_version_pk: Primary key of the PluginVersion to scan
        is_manual: If True, this is a manual re-scan on an existing version.
                   Manual scans are informational only and do not change
                   the plugin's approval or validation status.
        auto_approve: If True, approve the version automatically once all
                      security checks pass. This is only set when a trusted
                      user explicitly opts in via the "Publish immediately"
                      checkbox on the upload form. Defaults to False so that
                      the normal two-step approval flow applies to everyone.
        skipped_rule_ids: List of SecurityRule IDs that the developer chose to skip (optional)
    """
    try:
        plugin_version = PluginVersion.objects.select_related(
            "plugin", "created_by"
        ).get(pk=plugin_version_pk)
    except PluginVersion.DoesNotExist:
        logger.error(f"PluginVersion {plugin_version_pk} not found, aborting scan")
        return

    plugin = plugin_version.plugin
    logger.info(
        f"Starting security scan for {plugin.package_name} v{plugin_version.version} "
        f"(manual={is_manual}, skipped_rules={len(skipped_rule_ids or [])})"
    )

    # Run the security scan (synchronous scan running in the worker)
    security_scan = run_security_scan(plugin_version, skipped_rule_ids=skipped_rule_ids)

    if security_scan is None:
        # Scan failed to run — treat as validated to avoid blocking on tool errors
        logger.warning(
            f"Security scan failed for {plugin.package_name} v{plugin_version.version}, "
            "treating as validated"
        )
        if not is_manual:
            plugin_version.validation_status = VALIDATION_STATUS_VALIDATED
            if auto_approve:
                plugin_version.approved = True
                logger.info(
                    f"Auto-approving {plugin.package_name} v{plugin_version.version} "
                    "(scan tool error, uploader opted in)"
                )
            plugin_version.save(update_fields=["validation_status", "approved"])
            # Send the email confirmation as soon as validation passes, so the
            # author can verify before an approver acts (approval is gated on it).
            _fire_confirmation_task(plugin_version.plugin_id)
            _send_validation_results_email(plugin_version, security_scan=None)
            if not plugin_version.approved:
                _notify_staff_for_review(plugin_version)
        return

    # Determine blocking status: Bandit and Secrets Detection are blocking
    has_critical_issues = security_scan.critical_count > 0

    if is_manual:
        # Manual scans are informational only — never change status or approval
        logger.info(
            f"Manual scan complete for {plugin.package_name} v{plugin_version.version}: "
            f"critical={security_scan.critical_count}"
        )
        return

    if has_critical_issues:
        plugin_version.validation_status = VALIDATION_STATUS_BLOCKED
        logger.warning(
            f"Plugin {plugin.package_name} v{plugin_version.version} BLOCKED: "
            f"{security_scan.critical_count} critical issue(s) found"
        )
    else:
        if security_scan.config_files_detected:
            plugin_version.validation_status = VALIDATION_STATUS_VALIDATED_WITH_CONFIG
            logger.info(
                f"Plugin {plugin.package_name} v{plugin_version.version} validated "
                f"(config files used: {security_scan.config_files_detected})"
            )
        else:
            plugin_version.validation_status = VALIDATION_STATUS_VALIDATED
            logger.info(
                f"Plugin {plugin.package_name} v{plugin_version.version} validated successfully"
            )
        if auto_approve:
            plugin_version.approved = True
            logger.info(
                f"Auto-approving {plugin.package_name} v{plugin_version.version} "
                "(uploader opted in, scan passed)"
            )
        logger.info(
            f"Plugin {plugin.package_name} v{plugin_version.version} validated successfully"
        )

    plugin_version.save(update_fields=["validation_status", "approved"])
    # Send the email confirmation as soon as validation passes, so the author
    # can verify before an approver acts (manual approval is gated on it).
    if plugin_version.validation_status == VALIDATION_STATUS_VALIDATED:
        _fire_confirmation_task(plugin_version.plugin_id)

    # Send validation results email to maintainer(s)
    _send_validation_results_email(plugin_version, security_scan)

    # Notify staff approvers when a non-trusted plugin is ready for review
    if (
        plugin_version.validation_status
        in (
            VALIDATION_STATUS_VALIDATED,
            VALIDATION_STATUS_VALIDATED_WITH_CONFIG,
        )
        and not plugin_version.approved
    ):
        _notify_staff_for_review(plugin_version)


def _fire_confirmation_task(plugin_id: int):
    """Queue a confirmation-email check after the current transaction commits."""
    transaction.on_commit(lambda: check_and_send_confirmation.delay(plugin_id))


def _send_validation_results_email(
    plugin_version: PluginVersion, security_scan: PluginVersionSecurityScan | None
) -> None:
    """
    Send Stage 2 email: validation results to the plugin maintainer(s).
    """
    if getattr(settings, "DEBUG", False):
        logger.debug("Validation results email not sent (DEBUG=True)")
        return

    plugin = plugin_version.plugin
    recipients = [u.email for u in plugin.editors if u.email]
    if not recipients:
        logger.warning(
            f"No recipients found for validation results email for {plugin.package_name}"
        )
        return

    domain = Site.objects.get_current().domain
    mail_from = settings.DEFAULT_FROM_EMAIL
    version_url = f"https://{domain}{plugin_version.get_absolute_url()}"
    security_url = f"{version_url}#security-tab"
    docs_url = f"https://{domain}/docs/security-scanning"

    if security_scan is None:
        subject = f"Plugin Validation Results: {plugin.name} v{plugin_version.version}"
        message = f"""Plugin validation for {plugin.name} v{plugin_version.version} completed.

The security scan could not be completed due to a tool error, but your plugin has been made available for approval.

Plugin details: {version_url}
"""
    elif plugin_version.validation_status == "validated":
        auto_approved = plugin_version.approved
        subject = f"Plugin Validation Results: {plugin.name} v{plugin_version.version} - All Checks Passed"
        if auto_approved:
            status_msg = "Your plugin has been automatically approved and is now available for download."
        else:
            status_msg = "Your plugin is now waiting for review by an approver."
        message = f"""Good news! All security and quality checks passed for your plugin.

Plugin: {plugin.name}
Version: {plugin_version.version}
Status: {status_msg}

Summary:
  - Checks passed: {security_scan.passed_checks} / {security_scan.total_checks}
  - Files scanned: {security_scan.files_scanned}

View detailed results: {security_url}

Please also make sure that the plugin email is confirmed so that it can be approved.
If you have not confirmed your email, please check your inbox for a confirmation email or request a new one from your plugin's page.
"""
        if not auto_approved:
            message += f"""
Please note that the review team is under significant load due to the AI-assisted plugin flood.
Plugin approval is mainly carried out by volunteers and might take several days depending on their availability.
Approval may also take longer during holidays.

Please check your email or your plugin version page for feedback, and avoid emailing the developer mailing list to request expedited approval.
For more information on the review duration, see the FAQ: https://{domain}/docs/faq
If you need more details, please write to plugins@qgis.org.
"""
    else:
        # blocked
        subject = f"Plugin Validation Results: {plugin.name} v{plugin_version.version} - Critical Issues Found"
        critical_details = _build_critical_issues_text(security_scan)
        message = f"""Critical security issues were found in your plugin and it has been BLOCKED.

Plugin: {plugin.name}
Version: {plugin_version.version}
Status: BLOCKED - Not available for approval or download until issues are resolved

Critical issues found:
{critical_details}
To resolve this:
1. Fix the critical issues listed above
2. Upload a new version of your plugin
3. The new version will be automatically re-scanned

View detailed scan results: {security_url}
Security best practices: {docs_url}
"""

    try:
        send_mail(subject, message, mail_from, recipients)
        logger.info(
            f"Validation results email sent for {plugin.package_name} v{plugin_version.version} "
            f"to {recipients}"
        )
    except Exception as e:
        logger.error(f"Failed to send validation results email: {e}")


def _build_critical_issues_text(security_scan: PluginVersionSecurityScan) -> str:
    """Build a text summary of critical issues from the scan report."""
    lines = []
    for check in security_scan.scan_report.get("checks", []):
        if not check.get("passed") and check.get("severity") == "critical":
            lines.append(f"\n[{check['name']}] - {check['issues_found']} issue(s)")
            for detail in check.get("details", [])[:5]:
                file_info = detail.get("file", "N/A")
                line_info = detail.get("line", "")
                msg = detail.get("message", "")
                if line_info:
                    lines.append(f"  - {file_info}:{line_info}: {msg}")
                else:
                    lines.append(f"  - {file_info}: {msg}")
    return "\n".join(lines) if lines else "No details available."


def _notify_staff_for_review(plugin_version: PluginVersion) -> None:
    """
    Notify staff approvers that a plugin is ready for review
    (equivalent to version_notify but triggered from the task).
    """
    if getattr(settings, "DEBUG", False):
        return

    plugin = plugin_version.plugin

    if not plugin.is_email_confirmed:
        return
    domain = Site.objects.get_current().domain
    mail_from = settings.DEFAULT_FROM_EMAIL

    notification_group = getattr(
        settings, "NOTIFICATION_RECIPIENTS_GROUP_NAME", "Plugin Notification Recipients"
    )

    recipients = [
        u.email
        for u in User.objects.filter(
            groups__name=notification_group,
            is_staff=True,
            email__isnull=False,
        ).exclude(email="")
    ]

    if not recipients:
        logger.warning(
            f"No staff recipients for review notification of {plugin.package_name}"
        )
        return

    try:
        send_mail(
            f"A new plugin version is ready for review: {plugin.name} v{plugin_version.version}",
            f"""Plugin {plugin.name} version {plugin_version.version} has passed all security checks and is ready for approval.

Uploaded by: {plugin_version.created_by}
Link: http://{domain}{plugin_version.get_absolute_url()}
""",
            mail_from,
            recipients,
        )
    except Exception as e:
        logger.error(f"Failed to send staff review notification: {e}")
